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

## True for fire lit by a flare (it spreads); false for fire it caught.
var spreads := false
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


func _physics_process(delta: float) -> void:
	super(delta)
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


## Flames: bright flecks rising off the body.
func _sparks() -> void:
	var s := zombie.data.body_scale
	var at := zombie.global_position + Vector3(randf_range(-0.22, 0.22) * s, randf_range(0.3, 1.5) * s, randf_range(-0.22, 0.22) * s)
	WeaponFx.burst(zombie.get_parent(), at, Vector3.UP, FLAMES, 4, 1.6, 0.42, 0.045, 35.0, Vector3(0, 2.5, 0))
