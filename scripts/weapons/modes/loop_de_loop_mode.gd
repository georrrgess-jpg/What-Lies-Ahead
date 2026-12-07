class_name LoopDeLoopMode
extends WeaponMode
## Loop-de-Loop "Lift Hill": a coaster SMG whose rate climbs while the
## trigger is held.
##
## Lift: holding the trigger (with rounds in the magazine) pulls the train up
## the lift hill: `lift` climbs 0 to 1 over LIFT_TIME and the rate with it,
## BASE_RATE to the data rate (1 / WeaponData.fire_interval, the fastest it
## fires), the chain clacking faster as it goes. Let go (or reload, or put it
## away) and the train rolls back down over DROP_TIME.
##
## Crest: at the top of the hill every LOOP_EVERY-th round is a Loop Round:
## it hits what it is aimed at like any round, then rides on out of it in a
## neon loop-the-loop and dives into the nearest other zombie within
## LOOP_RANGE of where it struck (with a clear line) for LOOP_SCALE times a
## round's damage (LoopDeLoopArc flies it). A Loop Round that hits nothing
## still loops on to a zombie within LOOP_RANGE of where it stopped.
##
## The loop's bulbs, the train and the chain move in
## scripts/weapons/views/loop_de_loop_view.gd (reads `lift`, `at_crest()`,
## `since_crest`, `since_loop`).

## Shots a second at the foot of the hill, and the seconds to climb to the crest.
const BASE_RATE := 11.0
const LIFT_TIME := 1.0
## Seconds to roll from the crest back to the foot once the trigger is let go.
const DROP_TIME := 0.35
## Every this many rounds at the crest is a Loop Round; its reach and damage.
const LOOP_EVERY := 6
const LOOP_RANGE := 12.0
const LOOP_SCALE := 1.5
const LOOP_COLOR := Color(1.0, 0.24, 0.72)
## The lift chain's clacks a second at the foot and near the crest.
const CLACK_RATE := Vector2(8.0, 20.0)
const CLACK_SOUND := &"ld_clack"
const CREST_SOUND := &"ld_crest"
const LOOP_SOUND := &"ld_loop"

## 0-1: how far up the lift hill the train is (1 = the crest).
var lift := 0.0
## Rounds fired since the crest was reached.
var crest_shots := 0
## Seconds since the crest was reached and since the last Loop Round.
var since_crest := 10.0
var since_loop := 10.0
var _since := 10.0
var _clack := 0.0
var _neon: WeaponData


## Shots a second right now.
func rate() -> float:
	return lerpf(BASE_RATE, 1.0 / data.fire_interval, lift)


## True at the top of the lift hill.
func at_crest() -> bool:
	return lift >= 1.0


## The Arsenal shows a magazine held down from the foot of the hill: the
## climb, the rest at the crest rate, then the reload (single target, so the
## Loop Rounds' second zombie is not counted).
func arsenal_dps(base: float) -> float:
	var mag := float(data.magazine_size)
	var crest := 1.0 / data.fire_interval
	var climb_shots := (BASE_RATE + crest) * 0.5 * LIFT_TIME
	var mag_time := LIFT_TIME + maxf(0.0, mag - climb_shots) / crest
	return base * (mag * data.fire_interval + data.reload_time) / (mag_time + data.reload_time)


func trigger(spinning: bool, delta: float) -> bool:
	_since += delta
	since_crest += delta
	since_loop += delta
	if spinning and controller.magazine() > 0:
		var was := lift
		lift = minf(1.0, lift + delta / LIFT_TIME)
		if lift >= 1.0 and was < 1.0:
			since_crest = 0.0
			Sfx.play(CREST_SOUND, -7.0)
		elif lift < 1.0:
			_clack += delta * lerpf(CLACK_RATE.x, CLACK_RATE.y, lift)
			if _clack >= 1.0:
				_clack -= 1.0
				Sfx.play(CLACK_SOUND, -13.0, lerpf(0.9, 1.3, lift))
	else:
		lift = maxf(0.0, lift - delta / DROP_TIME)
		_clack = 0.0
		if lift < 1.0:
			crest_shots = 0
	return _since >= 1.0 / rate() - 0.001


func end_trigger() -> void:
	_clack = 0.0


## The HUD's side gauge: the lift.
func gauge() -> float:
	return lift


## Every LOOP_EVERY-th round at the crest is flown here as a Loop Round.
func launch(from: Vector3, dir: Vector3, scale: float) -> bool:
	if not at_crest():
		return false
	crest_shots += 1
	if crest_shots % LOOP_EVERY != 0:
		return false
	since_loop = 0.0
	_fire_loop(from, dir, scale)
	return true


## Every shot: the next round waits for the hill's interval.
func shape_hits(_hits: Dictionary, _from: Vector3, _end: Vector3, _power: float) -> void:
	_since = clampf(_since - 1.0 / rate(), 0.0, 1.0 / 60.0)


## A Loop Round: a ray from the eye along `dir` that strikes the first zombie
## like any round, a neon streak from the muzzle to where it stops, then the
## loop on to the nearest other zombie.
func _fire_loop(from: Vector3, dir: Vector3, scale: float) -> void:
	var player := controller.player
	var origin := player.aim_transform().origin
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * data.max_range, WeaponController.MASK_WORLD | WeaponController.MASK_ENEMIES)
	query.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	var end := origin + dir * data.max_range
	var first: Zombie = null
	var level := player.get_parent()
	if not hit.is_empty():
		end = hit["position"]
		first = hit["collider"] as Zombie
		if first and not first.is_dead():
			controller.strike(data, first, end, dir, origin.distance_to(end), scale)
		elif first == null:
			WeaponFx.impact(level, end, hit["normal"], data)
	WeaponFx.shot(level, from, end, _neon_data())
	Sfx.play(LOOP_SOUND, -4.0, randf_range(0.96, 1.04))
	LoopDeLoopArc.launch(controller, data, end, dir, _nearest_other(end, first), scale * LOOP_SCALE)


## The live zombie nearest `at` within LOOP_RANGE (not `skip`), in clear view of it.
func _nearest_other(at: Vector3, skip: Zombie) -> Zombie:
	var space := controller.player.get_world_3d().direct_space_state
	var best: Zombie = null
	var best_d := LOOP_RANGE
	for node in controller.get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z == skip or z.is_dead():
			continue
		var chest := LoopDeLoopArc.chest(z)
		var d := chest.distance_to(at)
		if d >= best_d:
			continue
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, chest, WeaponController.MASK_WORLD)
		if space.intersect_ray(q).is_empty():
			best = z
			best_d = d
	return best


## A copy of the weapon's data with the Loop Round's hot-pink, wider streak.
func _neon_data() -> WeaponData:
	if _neon == null:
		_neon = data.duplicate()
		_neon.tracer_color = LOOP_COLOR
		_neon.tracer_width = data.tracer_width * 2.2
	return _neon
