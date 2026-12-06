class_name FlareFunFlare
extends Node3D
## One flare of the Flare Fun. It flies with a slight drop (the weapon's
## projectile_gravity), a blazing head and a glowing tail; the first zombie
## it touches takes the hit like a ray shot (WeaponController.strike:
## headshots, confirms) and catches fire (FlareFunBurn). Then the flare drops
## to the floor (under the zombie, or below the wall it hit) and burns there
## for GROUND_TIME: it spits sparks, lights the area round it and sets alight
## any zombie that comes within IGNITE_RADIUS.
##
## Each flare carries one OmniLight3D (no shadows) for its whole short life,
## and at most MAX_LIT flares burn at once (a new one snuffs the oldest), so
## the light stays cheap on the Compatibility renderer.

const MASK_WORLD := 1
const MASK_ENEMIES := 4
## Touching distance to a zombie's body (m), on top of the flare's size.
const REACH := 0.14
## A flare that hit a wall finds the floor within this drop (m).
const FLOOR_DROP := 6.0
const GROUND_TIME := 5.0
## Seconds over which a burnt-out flare dims and dies.
const FADE := 0.9
const IGNITE_RADIUS := 1.5
const TICK := 0.25
const MAX_LIT := 3
const LIGHT_COLOR := Color(1.0, 0.34, 0.24)
const LIGHT_RANGE := 8.0
const LIGHT_ENERGY := 3.6
## The light while it flies (a moving glow, smaller).
const FLIGHT_RANGE := 5.0
## The landed flare's flame quads (m): width and height.
const FLAME_SIZE := Vector2(0.26, 0.55)
const TRAIL := 7
const TRAIL_LENGTH := 1.1
const CORE := Color(1.0, 0.93, 0.85)
const HOT := Color(1.0, 0.3, 0.25)
const SPARKS := [Color(1.0, 0.95, 0.7), Color(1.0, 0.55, 0.2), Color(1.0, 0.3, 0.3), Color(1.0, 0.72, 0.85)]
const SMOKE := Color(1.0, 0.62, 0.6)
const LAND_SOUND := &"ff_land"
const HIT_SOUND := &"ff_hit"

static var _lit: Array[FlareFunFlare] = []
static var _ball_mesh: SphereMesh
static var _stick_mesh: CylinderMesh
static var _core_mat: StandardMaterial3D
static var _halo_mat: StandardMaterial3D
static var _trail_mat: StandardMaterial3D
static var _stick_mat: StandardMaterial3D
static var _pool_mesh: PlaneMesh
static var _pool_mat: StandardMaterial3D

var weapon: WeaponData
var controller: WeaponController
var velocity := Vector3.ZERO
var _scale := 1.0
var _fuse := 0.0
var _travelled := 0.0
var _age := 0.0
var _landed := false
var _ground_age := 0.0
var _tick := 0.0
var _spit := 0.0
var _puff := 0.0
var _head: Node3D
var _core: MeshInstance3D
var _halo: MeshInstance3D
var _stick: MeshInstance3D
## The glow on the floor round a landed flare: it marks where the fire catches.
var _pool: MeshInstance3D
## The flame sputtering off a landed flare's burning end: two crossed flame quads.
var _fire: Node3D
var _trail: MultiMeshInstance3D
var _light: OmniLight3D
var _last := Vector3.ZERO
var _exclude: Array[RID] = []


## Fires a flare of `w` from `from` along `dir` (damage scale `scale`).
static func launch(owner_controller: WeaponController, from: Vector3, dir: Vector3, w: WeaponData, scale: float) -> void:
	var level := owner_controller.player.get_parent()
	if level == null:
		return
	var f := FlareFunFlare.new()
	f.weapon = w
	f.controller = owner_controller
	f.velocity = dir * w.projectile_speed
	f._scale = scale
	f._exclude = [owner_controller.player.get_rid()]
	level.add_child(f)
	f.global_position = from
	f._last = from
	_lit.append(f)
	while _lit.size() > MAX_LIT:
		var old: FlareFunFlare = _lit.pop_front()
		if is_instance_valid(old):
			old.snuff()


func _ready() -> void:
	_fuse = weapon.projectile_fuse
	if _ball_mesh == null:
		_ball_mesh = SphereMesh.new()
		_ball_mesh.radius = 1.0
		_ball_mesh.height = 2.0
		_ball_mesh.radial_segments = 10
		_ball_mesh.rings = 5
		_stick_mesh = CylinderMesh.new()
		_stick_mesh.top_radius = 0.032
		_stick_mesh.bottom_radius = 0.032
		_stick_mesh.height = 0.14
		_stick_mesh.radial_segments = 10
		_stick_mesh.rings = 1
		_core_mat = StandardMaterial3D.new()
		_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_core_mat.albedo_color = CORE
		_halo_mat = StandardMaterial3D.new()
		_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_halo_mat.albedo_color = Color(HOT, 0.55)
		_trail_mat = StandardMaterial3D.new()
		_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_trail_mat.albedo_color = Color(1.0, 0.42, 0.32, 0.6)
		_stick_mat = StandardMaterial3D.new()
		_stick_mat.albedo_color = Color(0.86, 0.13, 0.2)
		_stick_mat.roughness = 0.5
		_pool_mesh = PlaneMesh.new()
		_pool_mesh.size = Vector2.ONE * IGNITE_RADIUS * 2.0
		var glow := Gradient.new()
		glow.set_color(0, Color(1, 1, 1, 0.75))
		glow.set_color(1, Color(1, 1, 1, 0.0))
		glow.add_point(0.55, Color(1, 1, 1, 0.22))
		var tex := GradientTexture2D.new()
		tex.gradient = glow
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 64
		tex.height = 64
		_pool_mat = StandardMaterial3D.new()
		_pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pool_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_pool_mat.albedo_texture = tex
		_pool_mat.albedo_color = Color(1.0, 0.42, 0.28)
	_head = Node3D.new()
	add_child(_head)
	_core = _mesh(_ball_mesh, _core_mat, _head)
	_core.scale = Vector3.ONE * weapon.projectile_size * 0.6
	_halo = _mesh(_ball_mesh, _halo_mat, _head)
	_halo.scale = Vector3.ONE * weapon.projectile_size * 1.8
	_trail = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _ball_mesh
	mm.instance_count = TRAIL
	_trail.multimesh = mm
	_trail.material_override = _trail_mat
	_trail.top_level = true
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)
	_light = OmniLight3D.new()
	_light.light_color = LIGHT_COLOR
	_light.omni_range = FLIGHT_RANGE
	_light.light_energy = LIGHT_ENERGY * 0.7
	_light.shadow_enabled = false
	_light.light_specular = 0.3
	_head.add_child(_light)
	# Shown from its first move on: before that it sits on the eye.
	_head.visible = false
	_trail.visible = false


func _mesh(m: Mesh, material: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Burns out early (a newer flare took its light).
func snuff() -> void:
	if not _landed:
		queue_free()
		return
	_ground_age = maxf(_ground_age, GROUND_TIME - FADE * 0.5)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(controller):
		queue_free()
		return
	_age += delta
	if _landed:
		_burn_on_ground(delta)
	else:
		_fly(delta)


func _fly(delta: float) -> void:
	_fuse -= delta
	if _fuse <= 0.0:
		_land(global_position, Vector3.ZERO)
		return
	velocity.y -= weapon.projectile_gravity * delta
	var from := global_position
	var to := from + velocity * delta
	var near := _zombie_near(to)
	if near:
		_hit_zombie(near, to)
		return
	var query := PhysicsRayQueryParameters3D.create(from, to, MASK_WORLD | MASK_ENEMIES)
	query.exclude = _exclude
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		_travelled += from.distance_to(to)
		global_position = to
		var flick := 1.0 + sin(_age * 60.0) * 0.12
		_halo.scale = Vector3.ONE * weapon.projectile_size * 1.8 * flick
		_head.visible = true
		_trail.visible = true
		_update_trail()
		_spit -= delta
		if _spit <= 0.0:
			_spit = 0.035
			WeaponFx.burst(get_parent(), global_position, -velocity.normalized(), SPARKS, 1, 1.5, 0.3, 0.025, 60.0, Vector3(0, -3.0, 0))
		return
	var at: Vector3 = hit["position"]
	_travelled += from.distance_to(at)
	var collider = hit["collider"]
	if collider is Zombie and not collider.is_dead():
		_hit_zombie(collider, at)
		return
	ImpactMarks.shot(get_parent(), hit, velocity.normalized(), weapon)
	WeaponFx.burst(get_parent(), at, hit["normal"], SPARKS, 8, 3.0, 0.35, 0.035, 70.0)
	_land(at, hit["normal"])


## Proximity: a flare that skims a zombie still hits it.
func _zombie_near(at: Vector3) -> Zombie:
	var reach := weapon.projectile_size + REACH
	for node in get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z.is_dead():
			continue
		var base := z.global_position
		if at.y < base.y or at.y > base.y + 1.85 * z.data.body_scale:
			continue
		if Vector2(at.x - base.x, at.z - base.z).length() <= (0.3 + reach) * z.data.body_scale:
			return z
	return null


func _hit_zombie(z: Zombie, at: Vector3) -> void:
	var dir := velocity.normalized()
	var feet := z.global_position
	controller.strike(weapon, z, at, dir, _travelled, _scale)
	FlareFunBurn.ignite(z, weapon)
	WeaponFx.burst(get_parent(), at, -dir, SPARKS, 12, 3.4, 0.4, 0.04, 75.0)
	WeaponFx.flash(get_parent(), at, HOT, 0.5, 0.14)
	Sfx.play_at(HIT_SOUND, at, -5.0, randf_range(0.92, 1.08))
	_land(feet + Vector3.UP * 0.5 - dir * 0.4, Vector3.ZERO)


## Drops to the floor under `at` (straight on it when `normal` is a floor's)
## and starts burning there; a flare with no floor below goes out.
func _land(at: Vector3, normal: Vector3) -> void:
	var ground := at
	if normal.y <= 0.6:
		var start := at + normal * 0.15 + Vector3.UP * 0.1
		var q := PhysicsRayQueryParameters3D.create(start, start + Vector3.DOWN * FLOOR_DROP, MASK_WORLD)
		var floor_hit := get_world_3d().direct_space_state.intersect_ray(q)
		if floor_hit.is_empty() or Vector3(floor_hit["normal"]).y < 0.5:
			queue_free()
			return
		ground = floor_hit["position"]
	_landed = true
	_trail.visible = false
	_head.visible = true
	global_position = ground + Vector3.UP * 0.035
	rotation = Vector3(0.0, randf() * TAU, 0.0)
	# The spent flare lies on its side, its burning end lifted a little.
	_stick = _mesh(_stick_mesh, _stick_mat, self)
	_stick.rotation = Vector3(0.0, 0.0, PI * 0.5 - 0.12)
	_head.position = Vector3(0.075, 0.012, 0.0)
	_pool = _mesh(_pool_mesh, _pool_mat, self)
	_pool.position = Vector3(0.0, 0.01, 0.0)
	_fire = Node3D.new()
	_fire.top_level = true
	add_child(_fire)
	for k in 2:
		var q := FlareFunBurn.flame_quad(k)
		q.rotation.y = k * PI * 0.5
		_fire.add_child(q)
	_light.omni_range = LIGHT_RANGE
	_light.position = Vector3(0.0, 0.5, 0.0)
	_tick = 0.0
	Sfx.play_at(LAND_SOUND, global_position, -6.0, randf_range(0.94, 1.06))


func _burn_on_ground(delta: float) -> void:
	_ground_age += delta
	if _ground_age >= GROUND_TIME:
		queue_free()
		return
	var fade := clampf((GROUND_TIME - _ground_age) / FADE, 0.0, 1.0)
	var flick := 0.86 + 0.1 * sin(_age * 31.0) * sin(_age * 17.3) + 0.04 * sin(_age * 73.0)
	_light.light_energy = LIGHT_ENERGY * flick * fade
	_halo.scale = Vector3.ONE * weapon.projectile_size * 2.4 * (0.9 + 0.2 * flick) * fade
	_core.scale = Vector3.ONE * weapon.projectile_size * 0.7 * maxf(0.2, fade)
	_pool.scale = Vector3.ONE * (0.92 + 0.08 * flick) * maxf(0.05, fade)
	# The flame sputters: it licks up, gutters and catches again.
	var gutter := 0.55 + 0.45 * absf(sin(_age * 5.3) * sin(_age * 2.9 + 1.0))
	var size := maxf(0.02, fade) * (0.75 + 0.25 * flick) * gutter
	_fire.global_transform = Transform3D(Basis(Vector3.UP, _age * 0.7).scaled(Vector3(FLAME_SIZE.x, FLAME_SIZE.y, FLAME_SIZE.x) * size), _head.global_position)
	var tip := _head.global_position
	_spit -= delta
	if _spit <= 0.0 and fade > 0.3:
		_spit = 0.06
		var up := Vector3(randf_range(-0.4, 0.4), 1.0, randf_range(-0.4, 0.4)).normalized()
		WeaponFx.burst(get_parent(), tip, up, SPARKS, 2, 2.4, 0.42, 0.03, 45.0, Vector3(0, -5.0, 0))
	_puff -= delta
	if _puff <= 0.0 and fade > 0.5:
		_puff = 0.45
		WeaponFx.smoke(get_parent(), tip + Vector3.UP * 0.15, SMOKE, 0.55, 1)
	_tick -= delta
	if _tick <= 0.0 and fade > 0.3:
		_tick += TICK
		_ignite_near()


## Sets alight every zombie standing in the flare's fire.
func _ignite_near() -> void:
	for node in get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z.is_dead():
			continue
		var d := z.global_position - global_position
		if absf(d.y) > 1.0 or Vector2(d.x, d.z).length() > IGNITE_RADIUS + z.data.capsule_radius * z.data.body_scale:
			continue
		FlareFunBurn.ignite(z, weapon)


## A tapering glowing tail over the last frame's flight.
func _update_trail() -> void:
	var tail := _last - global_position
	if tail.length() > TRAIL_LENGTH:
		tail = tail.normalized() * TRAIL_LENGTH
	_last = global_position
	var mm := _trail.multimesh
	for i in TRAIL:
		var k := float(i + 1) / TRAIL
		var s := weapon.projectile_size * (1.0 - k * 0.8) * 1.2
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), global_position + tail * k))


func _exit_tree() -> void:
	_lit.erase(self)
