class_name LightFantasticMode
extends WeaponMode
## The Light Fantastic: five show lasers and one rule, aiming closes the fan.
##
## From the hip the five heads fan their beams across FAN_DEGREES in the aim's
## own plane. Each beam stops at the first zombie it meets and ticks it for
## FAN_DAMAGE every fire interval with no headshot bonus; at most FAN_CAP
## beams count on one zombie, and the fan fades past FAN_FALLOFF_START. They
## are moving heads: a beam that would pass a zombie by less than FAN_LEAN
## leans onto it, so a crowd inside the fan's arc is lit zombie by zombie. Aim,
## and over the weapon's ads_time the heads swing in until (from CLOSED of the
## way) the five are one white beam along the aim: the data's damage a tick,
## its headshot bonus and falloff, through data.pierce zombies at
## pierce_falloff each. One tick spends one round whichever way it is used.
##
## The weapon is an automatic that is not a data beam: the controller calls
## launch() once per tick and this mode traces the beams, deals the damage
## (WeaponController.ring_hit: its own damage, headshots only when closed) and
## owns the light and the held chord (LightFantasticBeams). The beams are
## traced again every physics frame the trigger is held, so they follow the
## aim between ticks. `levels` is what the equaliser on the flank shows: each
## bar jumps with its beam's hits and falls back.
##
## The playtest bot fires from the hip at a crowd and aims at heavies, bosses,
## anything past the fan's full-damage reach and a target with no crowd round
## it (bot_aim).

## The Arsenal's fire tag and trait.
const FIRE_TAG := "5 BEAMS"
const TRAIT := "AIM CLOSES THE FAN"
const BEAMS := LightFantasticBeams.BEAMS
## The open fan: its whole angle, a beam's damage a tick, how many beams
## count on one zombie, and its falloff (full to START, MIN of it from END).
const FAN_DEGREES := 26.0
const FAN_DAMAGE := 8.0
const FAN_CAP := 2
const FAN_FALLOFF_START := 14.0
const FAN_FALLOFF_END := 26.0
const FAN_FALLOFF_MIN := 0.5
## How far a head leans out of its place in the open fan to keep its beam on
## a zombie it would pass (degrees; less than half the gap between two beams,
## so no two lean onto the same one), and where on a zombie it looks (m up,
## times its body scale).
const FAN_LEAN := 3.0
const LEAN_HEIGHT := 1.0
## The aim (0-1) from which the fan is closed.
const CLOSED := 0.97
## Seconds between hit-confirm sounds (a tick every 0.08 s would rattle) and
## between the mixed-colour sparks of two beams on one zombie.
const CONFIRM_PACE := 0.22
const SPARK_PACE := 0.16
## The equaliser: how far a hit lifts a bar and how fast the bars fall (1/s).
const LEVEL_HIT := 0.4
const LEVEL_FALL := 1.9
## Seconds the bot keeps aiming after its sights last crossed a target worth it,
## and how many zombies in the fan make a crowd it keeps the fan open for.
const BOT_AIM_HOLD := 0.7
const BOT_FAN_CROWD := 3

## The equaliser's five bars, 0-1.
var levels := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _beams: LightFantasticBeams
var _live := false
var _closed := false
## This physics frame's traces: per fan beam its end, the zombie it stops at
## (or null) and the distance; for the closed beam the zombies along it.
var _ends := PackedVector3Array()
var _targets: Array[Zombie] = []
var _reach := PackedFloat32Array()
var _line: Array[Dictionary] = []
var _line_end := Vector3.ZERO
var _line_lands := false
var _dir := Vector3.FORWARD
var _spark_cool := 0.0
var _bot_aim_left := 0.0


func _init() -> void:
	_ends.resize(BEAMS)
	_reach.resize(BEAMS)
	_targets.resize(BEAMS)


## True while the beams are on (the view lights the lenses and spins the ball by it).
func is_live() -> bool:
	return _live


## 0-1: how far the beams are on, eased (0 before the first shot).
func power() -> float:
	return _beams.power() if _beams and is_instance_valid(_beams) else 0.0


## Where fan beam `i` ends this frame (the heads look along their beams).
func beam_end(i: int) -> Vector3:
	return _ends[i]


## True while the fan is closed into the one white beam.
func is_closed() -> bool:
	return _closed


func spread_bonus() -> float:
	# The reticle's brackets frame the fan (the data's ads_spread_scale closes them with the aim).
	return FAN_DEGREES * 0.5


func trigger(spinning: bool, delta: float) -> bool:
	_spark_cool = maxf(0.0, _spark_cool - delta)
	_bot_aim_left = maxf(0.0, _bot_aim_left - delta)
	for i in BEAMS:
		levels[i] = maxf(0.0, levels[i] - LEVEL_FALL * delta)
	var on := spinning and controller.magazine() > 0
	if on:
		_sweep()
		_show()
	elif _live and _beams and is_instance_valid(_beams):
		_beams.stop()
	_live = on
	return true


func end_trigger() -> void:
	_live = false
	if _beams and is_instance_valid(_beams):
		_beams.stop()


func launch(_from: Vector3, _dir_in: Vector3, scale: float) -> bool:
	_sweep()
	if _closed:
		_tick_white(scale)
	else:
		_tick_fan(scale)
	# Paced like a data beam's ticks; the controller has no call for it.
	if controller._confirm_cool <= 0.0:
		controller._confirm_cool = CONFIRM_PACE
	return true


func dispose() -> void:
	_live = false
	if _beams and is_instance_valid(_beams):
		_beams.queue_free()
	_beams = null


# --- the beams --------------------------------------------------------------------

## Traces this frame's beams from the eye: the fan at its current angle, or
## the one closed beam with its pierce.
func _sweep() -> void:
	var player := controller.player
	var eye := player.aim_transform()
	var origin := eye.origin
	_dir = -eye.basis.z
	_closed = player.ads >= CLOSED
	var space := player.get_world_3d().direct_space_state
	if _closed:
		_sweep_line(space, origin, player)
		return
	var open := 1.0 - player.ads
	var step := deg_to_rad(FAN_DEGREES / (BEAMS - 1)) * open
	var crowd := _crowd(player, origin)
	var exclude: Array[RID] = [player.get_rid()]
	for i in BEAMS:
		var a := (i - (BEAMS - 1) * 0.5) * step
		var dir := eye.basis * Vector3(sin(a), 0.0, -cos(a))
		var hit := _ray(space, origin, dir, data.max_range, exclude)
		if not hit.has("zombie"):
			var lean := _lean(space, origin, dir, crowd, deg_to_rad(FAN_LEAN) * open, exclude)
			if not lean.is_empty():
				hit = lean
		_targets[i] = hit.get("zombie")
		_ends[i] = hit["end"]
		_reach[i] = origin.distance_to(hit["end"]) if hit["landed"] else -1.0


## Where the fan's heads may lean to: the direction from `origin` to each
## live zombie within the weapon's range.
func _crowd(player: Player, origin: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for node in player.get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z.is_dead():
			continue
		var to := z.global_position + Vector3.UP * LEAN_HEIGHT * z.data.body_scale - origin
		if to.length_squared() < data.max_range * data.max_range:
			out.append(to.normalized())
	return out


## A beam along `dir` that lit nothing leans onto the zombie it passes most
## closely, if that is within `within` (radians) and in plain sight: the hit
## (see _ray), or nothing.
func _lean(space: PhysicsDirectSpaceState3D, origin: Vector3, dir: Vector3, crowd: PackedVector3Array, within: float,
		exclude: Array[RID]) -> Dictionary:
	var best := Vector3.ZERO
	var nearest := cos(within)
	for to: Vector3 in crowd:
		var along := dir.dot(to)
		if along > nearest:
			nearest = along
			best = to
	if best == Vector3.ZERO:
		return {}
	var hit := _ray(space, origin, best, data.max_range, exclude)
	return hit if hit.has("zombie") else {}


func _sweep_line(space: PhysicsDirectSpaceState3D, origin: Vector3, player: Player) -> void:
	_line.clear()
	var exclude: Array[RID] = [player.get_rid()]
	_line_lands = false
	_line_end = origin + _dir * data.max_range
	for n in data.pierce + 1:
		var hit := _ray(space, origin, _dir, data.max_range, exclude)
		_line_end = hit["end"]
		_line_lands = hit["landed"]
		var z: Zombie = hit.get("zombie")
		if z == null:
			break
		_line.append({"zombie": z, "point": _line_end, "distance": origin.distance_to(_line_end)})
		exclude.append(z.get_rid())


## The first thing along a ray: {end, landed, zombie (when it is one)}. A
## zombie that is already down does not stop the light.
func _ray(space: PhysicsDirectSpaceState3D, origin: Vector3, dir: Vector3, reach: float, exclude: Array[RID]) -> Dictionary:
	var far := origin + dir * reach
	var skip: Array[RID] = []
	skip.assign(exclude)
	for n in 4:
		var query := PhysicsRayQueryParameters3D.create(origin, far, WeaponController.MASK_WORLD | WeaponController.MASK_ENEMIES)
		query.exclude = skip
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		var collider: Object = hit["collider"]
		if collider is Zombie:
			if (collider as Zombie).is_dead():
				skip.append((collider as Zombie).get_rid())
				continue
			return {"end": hit["position"], "landed": true, "zombie": collider}
		return {"end": hit["position"], "landed": true}
	return {"end": far, "landed": false}


## Hands this frame's beams to the light (made on the first shot).
func _show() -> void:
	var player := controller.player
	if _beams == null or not is_instance_valid(_beams):
		_beams = LightFantasticBeams.new()
		_beams.view = player.view
		player.get_parent().add_child(_beams)
	_beams.close = player.aim_blend
	_beams.closed = _closed
	for i in BEAMS:
		_beams.ends[i] = _ends[i]
		_beams.lands[i] = 1 if _reach[i] >= 0.0 else 0
	_beams.white_end = _line_end
	_beams.white_lands = _line_lands
	_beams.refresh()


## One tick of the open fan: the beams on the same zombie are one hit, at most
## FAN_CAP of them counting; two colours on one zombie throw mixed sparks.
func _tick_fan(scale: float) -> void:
	var done := {}
	for i in BEAMS:
		var z := _targets[i]
		if z == null or not is_instance_valid(z) or done.has(z):
			continue
		done[z] = true
		var count := 0
		var mate := -1
		for j in BEAMS:
			if _targets[j] == z:
				count += 1
				levels[j] = minf(1.0, levels[j] + LEVEL_HIT)
				if j != i and mate < 0:
					mate = j
		var dmg := FAN_DAMAGE * _fan_falloff(_reach[i]) * mini(count, FAN_CAP) * scale
		if mate >= 0 and _spark_cool <= 0.0:
			_spark_cool = SPARK_PACE
			var a := LightFantasticBeams.COLORS[i]
			var b := LightFantasticBeams.COLORS[mate]
			WeaponFx.burst(controller.player.get_parent(), _ends[i], -_dir, [a, b, a.lerp(b, 0.5)], 7, 2.4, 0.3, 0.035)
		_hit(z, _ends[i], dmg, false)


## One tick of the closed beam along the aim, through data.pierce zombies.
func _tick_white(scale: float) -> void:
	var share := 1.0
	for entry: Dictionary in _line:
		var z: Zombie = entry["zombie"]
		if not is_instance_valid(z):
			continue
		var head := z.is_head_hit(entry["point"])
		var dmg := data.damage * _falloff(float(entry["distance"])) * share * scale * (data.headshot_multiplier if head else 1.0)
		_hit(z, entry["point"], dmg, head)
		share *= data.pierce_falloff
	if not _line.is_empty():
		for i in BEAMS:
			levels[i] = minf(1.0, levels[i] + LEVEL_HIT * randf_range(0.7, 1.1))


## Deals one tick to a zombie; a kill rings a mirror tile.
func _hit(z: Zombie, point: Vector3, dmg: float, head: bool) -> void:
	if controller.ring_hit(data, z, point, _dir, dmg, head):
		Sfx.play(&"lf_tink", -8.0, randf_range(0.92, 1.14))


static func _fan_falloff(distance: float) -> float:
	var t := clampf((distance - FAN_FALLOFF_START) / (FAN_FALLOFF_END - FAN_FALLOFF_START), 0.0, 1.0)
	return lerpf(1.0, FAN_FALLOFF_MIN, t)


func _falloff(distance: float) -> float:
	var t := clampf((distance - data.falloff_start) / maxf(0.01, data.falloff_end - data.falloff_start), 0.0, 1.0)
	return lerpf(1.0, data.falloff_min_scale, t)


# --- the playtest bot -------------------------------------------------------------

## The bot plays the one rule: the fan for a crowd, the beam for the rest. It
## aims (closes the fan) at a heavy, a boss, a target past the fan's full
## reach, and whenever fewer than BOT_FAN_CROWD zombies stand in the fan.
func bot_aim() -> bool:
	var player := controller.player
	var eye := player.aim_transform()
	var hit := _ray(player.get_world_3d().direct_space_state, eye.origin, -eye.basis.z, data.max_range, [player.get_rid()])
	var z: Zombie = hit.get("zombie")
	if z != null and (z.data.heavy or z.rank == Zombie.RANK_BOSS or eye.origin.distance_to(hit["end"]) > FAN_FALLOFF_START
			or _in_fan(player, eye) < BOT_FAN_CROWD):
		_bot_aim_left = BOT_AIM_HOLD
	return _bot_aim_left > 0.0


## How many live zombies stand in the open fan's sweep, within its full reach.
func _in_fan(player: Player, eye: Transform3D) -> int:
	var count := 0
	var forward := -eye.basis.z
	var edge := cos(deg_to_rad(FAN_DEGREES * 0.5 + FAN_LEAN))
	for node in player.get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z.is_dead():
			continue
		var to := z.global_position + Vector3.UP * LEAN_HEIGHT * z.data.body_scale - eye.origin
		if to.length() < FAN_FALLOFF_START and forward.dot(to.normalized()) > edge:
			count += 1
	return count


func bot_fire(_nearest: float) -> bool:
	return true
