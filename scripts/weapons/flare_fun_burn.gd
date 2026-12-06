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
const BURN_DPS := 32.0
const BURN_TIME := 4.0
const SPREAD_RADIUS := 1.6
const SPREAD_TICK := 0.5
const SPREAD_SCALE := 0.6
const SPREAD_TIME := 2.5
const FLAMES := [Color(1.0, 0.92, 0.45), Color(1.0, 0.55, 0.12), Color(1.0, 0.25, 0.12), Color(1.0, 0.75, 0.3)]
const CATCH_SOUND := &"ff_ignite"
## Seconds between puffs of flame (FizzBurn's own rate is slower, for one stack).
const FLAME_EVERY := 0.12

## The flame drawn over a burning zombie: one additive billboard, sized to the body.
const FLAME_SIZE := Vector2(0.95, 1.75)
const FLAME_COLOR := Color(1.0, 0.45, 0.16)
## How far in front of the body's centre (toward the camera) the flame is drawn (m).
const FLAME_FRONT := 0.32

static var _flame_mesh: QuadMesh
static var _flame_mat: StandardMaterial3D

## True for fire lit by a flare (it spreads); false for fire it caught.
var spreads := false
var _flame: MeshInstance3D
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


## The body's flame: made on first use, shown while the zombie burns.
func _show_flame() -> void:
	if _flame_mesh == null:
		_flame_mesh = QuadMesh.new()
		_flame_mesh.size = Vector2.ONE
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.95, 0.7, 0.95))
		g.set_color(1, Color(1.0, 0.3, 0.1, 0.0))
		g.add_point(0.4, Color(1.0, 0.6, 0.2, 0.55))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		# An oval glow, hottest a little below its middle, gone before the quad's edges.
		tex.fill_from = Vector2(0.5, 0.56)
		tex.fill_to = Vector2(0.5, 0.1)
		tex.width = 32
		tex.height = 64
		_flame_mat = StandardMaterial3D.new()
		_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flame_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_flame_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		_flame_mat.billboard_keep_scale = true
		_flame_mat.no_depth_test = false
		_flame_mat.albedo_texture = tex
		_flame_mat.albedo_color = FLAME_COLOR
	if _flame == null:
		_flame = MeshInstance3D.new()
		_flame.mesh = _flame_mesh
		_flame.material_override = _flame_mat
		_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_flame)
	_flame.visible = true


func _physics_process(delta: float) -> void:
	super(delta)
	if stacks > 0:
		_spit = minf(_spit, FLAME_EVERY)
		_age += delta
		var s := zombie.data.body_scale
		var flick := 1.0 + 0.12 * sin(_age * 23.0) * sin(_age * 9.7)
		# Low fire (caught from a neighbour) burns smaller.
		var heat := clampf(_per_stack / BURN_DPS, 0.6, 1.0)
		_flame.scale = Vector3(FLAME_SIZE.x * (2.0 - flick), FLAME_SIZE.y * flick, 1.0) * s * heat * minf(1.0, _left * 2.0)
		# Drawn just in front of the body as the camera sees it, or the body hides it.
		var at := zombie.global_position + Vector3.UP * (FLAME_SIZE.y * 0.5 * heat * flick + 0.15) * s
		var cam := get_viewport().get_camera_3d()
		if cam:
			var to_cam := cam.global_position - at
			to_cam.y = 0.0
			if to_cam.length() > 0.01:
				at += to_cam.normalized() * FLAME_FRONT * s
		_flame.global_position = at
	if stacks <= 0 or not spreads:
		return
	_spread_clock -= delta
	if _spread_clock <= 0.0:
		_spread_clock += SPREAD_TICK
		_spread()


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
	if _flame:
		_flame.visible = false


## Flames: fat tongues licking up off the body and a few embers flying.
func _sparks() -> void:
	var s := zombie.data.body_scale
	var at := zombie.global_position + Vector3(randf_range(-0.22, 0.22) * s, randf_range(0.2, 1.4) * s, randf_range(-0.22, 0.22) * s)
	WeaponFx.burst(zombie.get_parent(), at, Vector3.UP, FLAMES, 4, 1.3, 0.4, 0.085 * s, 25.0, Vector3(0, 2.0, 0))
	WeaponFx.burst(zombie.get_parent(), at + Vector3.UP * 0.2 * s, Vector3.UP, FLAMES, 2, 2.6, 0.5, 0.03 * s, 50.0, Vector3(0, 1.0, 0))
