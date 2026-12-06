class_name SpeedwayDerbyKartBehaviour
extends EnemyBehaviour
## The Derby King's kart. He arrives driving it and keeps it for his first
## phase: he circles the player at mid range (never parking on top of them),
## and his AlphaBossBehaviour rams from it (SpeedwayKartRam), the headlamps
## flaring through every wind-up. Driving into the player only bumps them
## aside. His slam and volley wait until he is on foot. When the first phase
## breaks, the kart blows apart into a burning wreck (scenery with no
## collider, so it never walls anyone in) and he fights on foot.
## List it before the alpha behaviour in EnemyData.behaviours.

@export var kart_scene: PackedScene
@export var kart_scale := 1.2
## The kart's position under the King's model (its seat under his hips).
@export var kart_offset := Vector3(0.0, 0.0, 0.5)
@export var drive_clip: StringName = &"Drive"
@export var drive_speed := 6.5
## Turn rate while driving (degrees per second): a kart cannot spin on the spot.
@export var turn_degrees := 150.0
## He circles the player between these distances.
@export var orbit_range := Vector2(8.0, 15.0)
@export var bump_damage := 8.0
@export var bump_shove := 8.0
@export var flare_color := Color(1.0, 0.93, 0.6)
@export var flare_energy := 9.0
@export var wreck_fire: PackedScene
@export var engine_sound: StringName = &"speedway_kart_engine"
@export var wreck_sound: StringName = &"speedway_kart_wreck"

const REPATH := 0.25
const BUMP_COOLDOWN := 1.2

var _alpha: AlphaBossBehaviour
var _anim: AnimationPlayer
var _kart: Node3D
var _lamp: SpotLight3D
var _riding := false
var _heading := Vector3.FORWARD
var _orbit_sign := 1.0
var _repath := 0.0
var _stuck := 0.0
var _bump_cool := 0.0
var _engine_cool := 0.0
var _slam_trigger := 0.0
var _volley_shots := 0

static var _debris_mesh: BoxMesh


func on_ready(z: Zombie) -> void:
	for b in z.behaviours:
		if b is AlphaBossBehaviour:
			_alpha = b
	_anim = z.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _alpha == null or kart_scene == null:
		return
	_kart = kart_scene.instantiate() as Node3D
	z.model_root.add_child(_kart)
	_kart.position = kart_offset
	_kart.scale = Vector3.ONE * kart_scale
	_lamp = SpotLight3D.new()
	_lamp.light_color = flare_color
	_lamp.light_energy = 0.0
	_lamp.spot_range = 22.0
	_lamp.spot_angle = 24.0
	_lamp.shadow_enabled = false
	_kart.add_child(_lamp)
	_lamp.position = Vector3(0.0, 0.6, 1.5)
	_lamp.rotation.y = PI
	_slam_trigger = _alpha.slam_trigger
	_volley_shots = _alpha.volley_shots
	_alpha.slam_trigger = 0.0
	_alpha.volley_shots = 0
	_orbit_sign = 1.0 if randf() < 0.5 else -1.0
	_heading = z.global_basis.z
	_riding = true


func on_physics(z: Zombie, delta: float) -> bool:
	if not _riding:
		return false
	if _alpha.phase() > 0:
		_wreck(z)
		return false
	_kart.visible = z.state != Zombie.State.EMERGE
	if z.state == Zombie.State.EMERGE:
		return false
	_keep_seated()
	var flare := false
	for m in _alpha.moves:
		if m is SpeedwayKartRam and m.is_winding_up():
			flare = true
	_lamp.light_energy = lerpf(_lamp.light_energy, flare_energy if flare else 0.0, minf(1.0, delta * 8.0))
	if _alpha.is_busy() or z.state != Zombie.State.CHASE:
		_heading = z.global_basis.z
		return false
	_drive(z, delta)
	return true


func on_death(_z: Zombie) -> void:
	if is_instance_valid(_kart):
		_kart.queue_free()
	_riding = false


## The legs stay in the seat whatever clip the alpha asks for.
func _keep_seated() -> void:
	if _anim and not String(_anim.current_animation).begins_with(String(drive_clip)):
		for n in [String(drive_clip) + "_Heavy", String(drive_clip)]:
			if _anim.has_animation(n):
				_anim.play(n, 0.15)
				_anim.speed_scale = 1.0
				return


func _drive(z: Zombie, delta: float) -> void:
	_repath -= delta
	_bump_cool -= delta
	_engine_cool -= delta
	var to := z.target.global_position - z.global_position
	to.y = 0.0
	var d := to.length()
	if _repath <= 0.0:
		_repath = REPATH
		# A point on the ring around the player, a little ahead of him round it.
		var out := -to.normalized() if d > 0.1 else -z.global_basis.z
		var r := clampf(d, orbit_range.x, orbit_range.y)
		z.nav.target_position = z.target.global_position + out.rotated(Vector3.UP, 0.7 * _orbit_sign) * r
	var want := _heading
	if not z.nav.is_navigation_finished():
		var next := z.nav.get_next_path_position() - z.global_position
		next.y = 0.0
		if next.length() > 0.2:
			want = next.normalized()
	var angle := _heading.signed_angle_to(want, Vector3.UP)
	var step := deg_to_rad(turn_degrees) * delta
	_heading = _heading.rotated(Vector3.UP, clampf(angle, -step, step)).normalized()
	var before := z.global_position
	z.face_toward(_heading, delta * 12.0)
	z.move_with(_heading * drive_speed * z.speed_multiplier)
	# Wedged against something: swing round the other way.
	if before.distance_to(z.global_position) < drive_speed * delta * 0.2:
		_stuck += delta
		if _stuck > 0.8:
			_stuck = 0.0
			_orbit_sign = -_orbit_sign
			_heading = _heading.rotated(Vector3.UP, PI * 0.6 * _orbit_sign)
	else:
		_stuck = 0.0
	if _engine_cool <= 0.0:
		_engine_cool = 1.1
		Sfx.play_at(engine_sound, z.global_position + Vector3.UP, -2.0, randf_range(0.95, 1.05), 18.0)
	_bump(z, to, d)


## Driving into the player bumps them aside (never along the kart's path).
func _bump(z: Zombie, to: Vector3, d: float) -> void:
	if _bump_cool > 0.0 or d > 2.4 or not z.target.alive:
		return
	_bump_cool = BUMP_COOLDOWN
	z.target.take_damage(bump_damage * z.damage_scale, z.global_position)
	var side := Vector3(-_heading.z, 0.0, _heading.x)
	var away := side * signf(to.dot(side) + 0.01)
	z.target.velocity += (away + to.normalized() * 0.5).normalized() * bump_shove + Vector3.UP * 2.5
	Sfx.play_at(&"speedway_kart_crunch", z.global_position + Vector3.UP, 0.0, 1.2, 12.0)


## The first phase broke: the kart blows apart and stays behind as a burning
## wreck; the King stands up and fights on foot.
func _wreck(z: Zombie) -> void:
	_riding = false
	_alpha.slam_trigger = _slam_trigger
	_alpha.volley_shots = _volley_shots
	if not is_instance_valid(_kart):
		return
	var level := z.get_parent()
	var at := _kart.global_transform
	_kart.get_parent().remove_child(_kart)
	level.add_child(_kart)
	_kart.global_transform = at
	_kart.visible = true
	_lamp.queue_free()
	var burnt := StandardMaterial3D.new()
	burnt.albedo_color = Color(0.1, 0.08, 0.07)
	burnt.roughness = 0.95
	for mi in _kart.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = burnt
	# Thrown a little off its wheels, nose down.
	_kart.rotate_object_local(Vector3.RIGHT, deg_to_rad(9.0))
	_kart.rotate_object_local(Vector3.FORWARD, deg_to_rad(randf_range(-14.0, 14.0)))
	if wreck_fire:
		var fire := wreck_fire.instantiate() as Node3D
		level.add_child(fire)
		fire.global_position = at.origin + Vector3.UP * 0.6
	Fx.kill_burst(level, at.origin + Vector3.UP * 1.0)
	FxBurst.spawn(level, at.origin + Vector3.UP * 1.2, Vector3.UP, [Color(1.0, 0.55, 0.15), Color(1.0, 0.85, 0.3),
		Color(0.25, 0.22, 0.2)], 46, 9.0, 1.1, 0.24, 70.0, Vector3(0, -12.0, 0), _debris())
	Sfx.play_at(wreck_sound, at.origin + Vector3.UP, 6.0, 1.0, 30.0)
	z.target.add_shake(0.6)
	_kart = null


## Chunky debris for the wreck's blast (coloured per particle).
static func _debris() -> BoxMesh:
	if _debris_mesh == null:
		_debris_mesh = BoxMesh.new()
		_debris_mesh.size = Vector3.ONE
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_debris_mesh.material = m
	return _debris_mesh
