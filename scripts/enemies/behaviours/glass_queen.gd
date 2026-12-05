class_name GlassQueenBehaviour
extends AlphaBossBehaviour
## The Venus Queen (Night Conservatory's alpha): an alpha that puts down roots.
## She walks in until the player is within `plant_range` and in sight, then
## drives her roots into the floor: they burst out round her and she stays
## where she is, turning to follow the player, lashing with vines and spore
## volleys and biting anyone who comes close. If the player stays out of her
## sight for `reroot_after` seconds she pulls her roots and follows, to plant
## again. Reaching phase `uproot_phase` tears her free for good (a burst of
## soil, the roots withering) and from then on she hunts the player like any
## alpha. Everything else is AlphaBossBehaviour.

@export_group("Roots")
@export var plant_range := 20.0
## Seconds the player may stay out of sight (or out of range) before she
## pulls her roots and follows.
@export var reroot_after := 5.0
@export var uproot_phase := 1
@export var root_count := 9
@export var root_length := 3.2
@export var plant_callout := ""
@export var plant_sound: StringName = &"glass_queen_plant"
@export var uproot_sound: StringName = &"glass_queen_uproot"

var _planted := false
var _uprooted := false
var _blind := 0.0
var _told_plant := false
var _idle := false
var _roots: MultiMeshInstance3D
## Root growth, 0 (hidden) to 1 (fully out), and where it is heading.
var _grow := 0.0
var _grow_to := 0.0

static var _root_mesh: CylinderMesh


func on_physics(z: Zombie, delta: float) -> bool:
	var busy := super(z, delta)
	_tick_roots(z, delta)
	if _uprooted or not _entered or _entrance > 0.0:
		return busy
	if phase() >= uproot_phase:
		if _planted:
			_uproot(z)
		_uprooted = true
		return busy
	if not _planted:
		if busy or z.state != Zombie.State.CHASE:
			return busy
		if z.distance_to_target() <= plant_range and z.has_line_of_sight():
			_plant(z)
			return true
		return false
	if busy:
		_idle = false
		return true
	var seen := z.distance_to_target() <= plant_range + 6.0 and z.has_line_of_sight()
	_blind = 0.0 if seen else _blind + delta
	if _blind >= reroot_after:
		_pull_roots(z)
		return false
	# Windup and recovery of a bite run in the zombie's own state machine.
	if z.state != Zombie.State.CHASE or (z.target.alive and z.distance_to_target() <= z.data.attack_range):
		_idle = false
		return false
	z.move_with(Vector3.ZERO)
	z.face_toward(BossMove.flat_to_target(z), delta)
	if not _idle:
		_idle = true
		z.play_animation(&"Idle", 0.3)
	return true


func on_death(z: Zombie) -> void:
	super(z)
	_grow_to = 0.0


## Is she rooted to the spot right now?
func is_planted() -> bool:
	return _planted


func _plant(z: Zombie) -> void:
	_planted = true
	_idle = false
	_blind = 0.0
	_grow_to = 1.0
	_show_roots(z)
	Sfx.play_at(plant_sound, z.global_position + Vector3.UP, 3.0, 1.0, 24.0)
	Fx.impact(z.get_parent(), z.global_position + Vector3.UP * 0.3, Vector3.UP, Color(0.45, 0.32, 0.2))
	z.target.add_shake(0.3)
	if not _told_plant:
		_told_plant = true
		_say(plant_callout)


## The player slipped out of sight: she pulls her roots to follow (and will
## plant again).
func _pull_roots(z: Zombie) -> void:
	_planted = false
	_blind = 0.0
	_grow_to = 0.0
	Sfx.play_at(uproot_sound, z.global_position + Vector3.UP, 0.0, 1.1, 20.0)
	z.play_animation(z.data.move_animation, 0.25)


func _uproot(z: Zombie) -> void:
	_planted = false
	_uprooted = true
	_grow_to = 0.0
	Sfx.play_at(uproot_sound, z.global_position + Vector3.UP, 4.0, 1.0, 24.0)
	for i in 3:
		var a := TAU * i / 3.0
		Fx.impact(z.get_parent(), z.global_position + Vector3(cos(a), 0.3, sin(a)) * 1.6, Vector3.UP, Color(0.45, 0.32, 0.2))
	z.target.add_shake(0.6)


## The roots: tapered stems lying out from her feet, gripping the floor. They
## stay put in the world (top level) while she turns.
func _show_roots(z: Zombie) -> void:
	if _root_mesh == null:
		_root_mesh = CylinderMesh.new()
		_root_mesh.top_radius = 0.02
		_root_mesh.bottom_radius = 0.16
		_root_mesh.height = 1.0
		_root_mesh.radial_segments = 6
		_root_mesh.rings = 1
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.21, 0.15)
		m.roughness = 0.9
		_root_mesh.material = m
	if _roots == null:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _root_mesh
		mm.instance_count = root_count * 2
		var scale := z.data.body_scale
		for i in root_count:
			var a := TAU * (i + randf_range(-0.2, 0.2)) / root_count
			var out := Vector3(cos(a), 0.0, sin(a))
			for j in 2:
				# A thick root arching out of the soil and a thinner one beside it.
				var length := root_length * scale * (1.0 if j == 0 else 0.6) * randf_range(0.8, 1.15)
				var side := out.cross(Vector3.UP) * (0.0 if j == 0 else 0.25)
				var tilt := Basis(out.cross(Vector3.UP).normalized(), -PI * 0.5 - 0.1)
				var basis := tilt * Basis.from_scale(Vector3(1.0 + 0.4 * (1 - j), length, 1.0 + 0.4 * (1 - j)))
				var at := out * (0.5 * scale + length * 0.5) + side + Vector3.UP * 0.12
				mm.set_instance_transform(i * 2 + j, Transform3D(basis, at))
		_roots = MultiMeshInstance3D.new()
		_roots.multimesh = mm
		_roots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_roots.top_level = true
		z.add_child(_roots)
	_roots.global_position = z.global_position
	_roots.visible = true


func _tick_roots(_z: Zombie, delta: float) -> void:
	if _roots == null:
		return
	_grow = move_toward(_grow, _grow_to, delta * (4.0 if _grow_to > _grow else 0.8))
	var k := ease(_grow, 0.5)
	_roots.scale = Vector3(lerpf(0.3, 1.0, k), maxf(0.01, k), lerpf(0.3, 1.0, k))
	_roots.visible = _grow > 0.0
