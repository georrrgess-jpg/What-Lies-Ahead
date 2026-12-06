class_name FlareFunBurn
extends FizzBurn
## Flare fire on a zombie (the Flare Fun): FizzBurn's quiet burn (health
## taken directly, only the finishing tick goes through Zombie.take_hit so the
## kill and its mastery are credited) at a steady BURN_DPS for BURN_TIME, with
## flames licking up off the zombie instead of firework sparks. Fire does not
## stack: another flare only keeps it burning.
##
## A zombie set alight by a flare (not by spreading fire) passes it on: every
## SPREAD_TICK it lights one zombie within SPREAD_RADIUS that is not burning
## yet, at SPREAD_SCALE of the burn and for SPREAD_TIME. Caught fire spreads
## no further, so a flare torches a small knot of zombies, not a whole wave.

const FLARE_NODE := "FlareFunBurn"
const BURN_DPS := 40.0
const BURN_TIME := 4.0
const SPREAD_RADIUS := 1.6
const SPREAD_TICK := 0.5
const SPREAD_SCALE := 0.6
const SPREAD_TIME := 2.5
const FLAMES := [Color(1.0, 0.92, 0.45), Color(1.0, 0.55, 0.12), Color(1.0, 0.25, 0.12), Color(1.0, 0.75, 0.3)]
const CATCH_SOUND := &"ff_ignite"
## Seconds between puffs of embers (FizzBurn's own rate is slower, for one stack).
const FLAME_EVERY := 0.15

## The fire on a burning zombie: tongues of flame (the campfire flame shader,
## animated on the GPU) on quads turned to the camera and drawn just in front
## of the body, which would hide them otherwise. Each is [across, base, width,
## height] in metres at body_scale 1: a big one from the hips up and two
## smaller ones licking up the chest and shoulders.
const FLAME_SHADER := preload("res://art/shaders/frost_fire.gdshader")
const TONGUES := [[0.0, 0.1, 0.8, 1.5], [-0.2, 0.7, 0.5, 0.9], [0.21, 0.55, 0.5, 1.0]]
## How far in front of the body's centre (toward the camera) the flames are drawn (m).
const FLAME_FRONT := 0.3
## How fast the tongues flare and die back.
const FLICKER := 13.0

## At most this many zombies show flames at once (the rest burn with embers only),
## which keeps the additive overdraw small when a whole crowd is alight.
const MAX_FLAMING := 8

static var _flaming := 0
static var _tongue_mesh: QuadMesh
static var _flame_mats: Array[ShaderMaterial] = []

## True for fire lit by a flare (it spreads); false for fire it caught.
var spreads := false
var _fire: Node3D
var _age := 0.0
var _weapon: WeaponData
var _spread_clock := SPREAD_TICK


## Sets `z` alight for `w` (or keeps it burning). `spreading` fire passes on to
## its neighbours; `dps` and `time` default to the flare's own burn.
static func ignite(z: Zombie, w: WeaponData, spreading := true, dps := BURN_DPS, time := BURN_TIME) -> void:
	if not is_instance_valid(z) or z.is_dead():
		return
	var burn := z.get_node_or_null(FLARE_NODE) as FlareFunBurn
	var fresh := burn == null or burn.stacks <= 0
	if burn == null:
		burn = FlareFunBurn.new()
		burn.name = FLARE_NODE
		burn.zombie = z
		z.add_child(burn)
	burn.kindle(w, dps, time, spreading)
	if fresh:
		Sfx.play_at(CATCH_SOUND, z.global_position + Vector3.UP, -8.0, randf_range(0.9, 1.1))


## True while `z` is on fire from a flare.
static func burning(z: Zombie) -> bool:
	var burn := z.get_node_or_null(FLARE_NODE) as FlareFunBurn
	return burn != null and burn.stacks > 0


## Lights (or refreshes) this fire: the hotter and longer burn wins.
func kindle(w: WeaponData, dps: float, time: float, spreading: bool) -> void:
	if zombie.is_dead():
		return
	_weapon = w
	_weapon_id = w.id
	_per_stack = maxf(_per_stack if stacks > 0 else 0.0, dps)
	_left = maxf(_left, time)
	spreads = spreading or (spreads and stacks > 0)
	if stacks <= 0:
		stacks = 1
		_tick = TICK
		_spit = 0.0
		_spread_clock = SPREAD_TICK
		set_physics_process(true)
	_show_flame()


## A flame quad standing on its base, in material `i` (each flickers out of step).
static func flame_quad(i: int) -> MeshInstance3D:
	if _tongue_mesh == null:
		_tongue_mesh = QuadMesh.new()
		_tongue_mesh.size = Vector2.ONE
		_tongue_mesh.center_offset = Vector3(0.0, 0.5, 0.0)
		for k in 3:
			var m := ShaderMaterial.new()
			m.shader = FLAME_SHADER
			m.set_shader_parameter(&"seed", 0.21 + float(k) * 0.37)
			m.set_shader_parameter(&"strength", 1.25)
			_flame_mats.append(m)
	var mi := MeshInstance3D.new()
	mi.mesh = _tongue_mesh
	mi.material_override = _flame_mats[i % _flame_mats.size()]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The body's flames: made on first use, shown while the zombie burns.
func _show_flame() -> void:
	if _fire and _fire.visible:
		return
	if _flaming >= MAX_FLAMING:
		return
	if _fire == null:
		_fire = Node3D.new()
		_fire.top_level = true
		add_child(_fire)
		for i in TONGUES.size():
			_fire.add_child(flame_quad(i))
	_fire.visible = true
	_flaming += 1


func _hide_flame() -> void:
	if _fire and _fire.visible:
		_fire.visible = false
		_flaming -= 1


func _exit_tree() -> void:
	_hide_flame()


func _physics_process(delta: float) -> void:
	super(delta)
	if stacks > 0:
		_spit = minf(_spit, FLAME_EVERY)
		_age += delta
		var s := zombie.data.body_scale
		# Low fire (caught from a neighbour) burns smaller; it dies down at the end.
		var heat := clampf(_per_stack / BURN_DPS, 0.6, 1.0) * clampf(_left * 2.0, 0.02, 1.0) * s
		var at := zombie.global_position
		var yaw := 0.0
		var cam := get_viewport().get_camera_3d()
		if cam:
			var to_cam := cam.global_position - at
			to_cam.y = 0.0
			if to_cam.length() > 0.01:
				at += to_cam.normalized() * FLAME_FRONT * s
				yaw = atan2(to_cam.x, to_cam.z)
		if _fire == null or not _fire.visible:
			_show_flame()
		if _fire and _fire.visible:
			_place_flames(at, yaw, heat)
	if stacks <= 0 or not spreads:
		return
	_spread_clock -= delta
	if _spread_clock <= 0.0:
		_spread_clock += SPREAD_TICK
		_spread()


## Turns the flames to the camera at `at` and lets each tongue lick up and die back.
func _place_flames(at: Vector3, yaw: float, heat: float) -> void:
	_fire.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	for i in TONGUES.size():
		var t: Array = TONGUES[i]
		var lick := 0.8 + 0.2 * sin(_age * FLICKER + i * 2.1) + 0.12 * sin(_age * FLICKER * 2.3 + i)
		var q := _fire.get_child(i) as Node3D
		q.position = Vector3(t[0], t[1], 0.0) * heat
		q.scale = Vector3(t[2] * (1.6 - lick * 0.6), t[3] * lick, 1.0) * heat


## Passes the fire on to the nearest zombie close by that is not alight yet.
func _spread() -> void:
	if _weapon == null:
		return
	var best: Zombie = null
	var best_d := SPREAD_RADIUS
	for node in get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z == zombie or z.is_dead() or FlareFunBurn.burning(z):
			continue
		var d := z.global_position.distance_to(zombie.global_position)
		if d < best_d:
			best = z
			best_d = d
	if best:
		var a := zombie.global_position + Vector3.UP * zombie.data.body_scale
		var b := best.global_position + Vector3.UP * best.data.body_scale
		WeaponFx.burst(zombie.get_parent(), a, (b - a).normalized(), FLAMES, 6, 3.2, 0.35, 0.04, 30.0, Vector3(0, 1.5, 0))
		FlareFunBurn.ignite(best, _weapon, false, _per_stack * SPREAD_SCALE, SPREAD_TIME)


func _stop() -> void:
	super()
	_hide_flame()


## Embers: a few bright flecks flying up off the flames.
func _sparks() -> void:
	var s := zombie.data.body_scale
	var at := zombie.global_position + Vector3(randf_range(-0.22, 0.22) * s, randf_range(0.6, 1.6) * s, randf_range(-0.22, 0.22) * s)
	WeaponFx.burst(zombie.get_parent(), at, Vector3.UP, FLAMES, 3, 2.6, 0.6, 0.028 * s, 45.0, Vector3(0, 1.2, 0))
