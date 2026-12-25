class_name StringTheoryMode
extends MeleeMode
## String Theory (string_theory): the festoon whip, the one melee weapon
## fought at arm's length. Where a lash lands along the cord decides what it
## does:
##
##   the tip    a zombie in the crack band (the last CRACK_BAND metres of the
##              reach) takes TIP_SCALE of the damage, is staggered and thrown
##              back: the crack. One crack a lash, to the zombie in the band
##              nearest the aim.
##   the cord   everything nearer takes the plain damage,
##   a slap     and inside SLAP_RANGE only SLAP_SCALE of it: no room to swing.
##
## A lash that finds nothing in the band still cracks, in the air at the end
## of the reach. The heavy (AIM held: the whirl, then let go) is an overhead
## crack down a lane HEAVY_LANE_DEGREES either side of the facing: the zombie
## in the band nearest the aim takes melee_heavy_damage, every other zombie
## along the lane HEAVY_CORD, and the pop at the tip staggers everything but
## the tough within POP_RADIUS of it. Heavies, alphas and bosses take
## melee_heavy_target_scale of everything. The quick slash from a gun (the
## melee key) is a plain lash: the cord's damage anywhere in reach, no crack.
##
## Nothing is struck that the eye and the whip hand cannot both see (two rays:
## no cracks round a corner). The view (string_theory_view.gd) reads
## lash_point / lash_cracks (where the lash in progress is thrown), cracks,
## air_cracks and crack_point; the reticle pip (string_theory_pip.gd)
## crosshair_zone(); the bots bot_spacing() and bot_hold().

const TRAIT := "Tip crack"
## The crack band: this many metres back from the end of the reach.
const CRACK_BAND := 1.3
## A zombie nearer than this (its surface, metres) is only slapped.
const SLAP_RANGE := 1.5
## Share of the damage a tip crack deals, and a slap.
const TIP_SCALE := 1.75
const SLAP_SCALE := 0.6
## The heavy: damage along the cord (the tip deals melee_heavy_damage),
## degrees either side of the facing its lane covers, zombies it strikes at
## most, and the radius of the pop at its tip.
const HEAVY_CORD := 60.0
const HEAVY_LANE_DEGREES := 14.0
const HEAVY_TARGETS := 5
const POP_RADIUS := 2.2
## Extra push of a crack (m/s) on top of the weapon's knockback.
const CRACK_PUSH := 3.0
## The whip hand from the eye (metres right, up): the second line of sight.
const HAND := Vector2(0.3, -0.25)
## Bots: metres inside the band's edges they try to keep the target, and the
## degrees off the facing within which they lash.
const BOT_MARGIN := 0.3
const BOT_AIM_DEGREES := 12.0

enum Zone { SLAP, CORD, TIP }

## Counts the cracks that struck a zombie, and the cracks in the air.
var cracks := 0
var air_cracks := 0
## Where the last crack went off (world), and whether it was the heavy's.
var crack_point := Vector3.INF
var crack_heavy := false
## Where the lash in progress is thrown (world; INF at nothing: straight out
## along the aim), and whether its tip will crack on it.
var lash_point := Vector3.INF
var lash_cracks := false
var _zone := Zone.CORD
## True once the lash in progress has cracked (on a zombie or in the air).
var _cracked := false
## True for the quick slash from a gun: no bands, no crack.
var _plain := false
var _plain_queued := false
## Seconds the whip has been in hand.
var _held := 0.0
var _pip: StringTheoryPip


func swing_input(fire: bool, aim: bool, ready: bool, delta: float) -> bool:
	var queued := _queued
	var was := phase
	var index := swing_index
	var used := super.swing_input(fire, aim, ready, delta)
	_held += delta
	_hook()
	if swing_index != index:
		_cracked = false
		_plain = phase == Phase.LIGHT and queued and _plain_queued
		_plain_queued = false
	if phase == Phase.WINDUP and was != Phase.WINDUP:
		Sfx.play(&"st_windup", -5.0)
	if (phase == Phase.LIGHT or phase == Phase.HEAVY) and not _connected:
		_take_aim(phase == Phase.HEAVY)
	return used


## A swing asked for before the whip was ever in hand is the quick slash from a gun.
func queue_light() -> void:
	super.queue_light()
	_plain_queued = _held <= 0.0


func dispose() -> void:
	if is_instance_valid(_pip):
		_pip.get_parent().queue_free()
	_pip = null


## Adds the reticle pip to the HUD the first time the whip is in hand.
func _hook() -> void:
	if _pip != null or controller == null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 4
	_pip = StringTheoryPip.new()
	_pip.mode = self
	layer.add_child(_pip)
	controller.add_child(layer)


## The Arsenal's figure is the whip used as meant: tip cracks.
func arsenal_dps(base: float) -> float:
	return base * TIP_SCALE


## The heavy only reaches down its lane.
func _candidates(heavy: bool, extra_degrees: float, extra_reach: float) -> Array:
	var found := super._candidates(heavy, extra_degrees, extra_reach)
	if not heavy:
		return found
	var lane := HEAVY_LANE_DEGREES + extra_degrees
	return found.filter(func(e: Array) -> bool: return float(e[2]) <= lane or float(e[1]) <= TOUCHING)


## Seen from the eye and from the whip hand: a corner that hides a zombie
## from either one saves it.
func _aim_point(z: Zombie, eye: Vector3) -> Vector3:
	var height := z.data.capsule_height * z.data.body_scale
	var view := controller.player.aim_transform()
	var hand := view.origin + view.basis.x * HAND.x + view.basis.y * HAND.y
	for share: float in [0.55, 0.85, 0.3]:
		var p := z.global_position + Vector3.UP * height * share
		if _clear(eye, p) and _clear(hand, p):
			return p
	return Vector3.INF


func hit_scale(_z: Zombie, heavy: bool) -> float:
	if _plain:
		return 1.0
	if heavy:
		return 1.0 if _zone == Zone.TIP else HEAVY_CORD / maxf(1.0, data.melee_heavy_damage)
	match _zone:
		Zone.TIP:
			return TIP_SCALE
		Zone.SLAP:
			return SLAP_SCALE
	return 1.0


func struck_zombie(z: Zombie, point: Vector3, heavy: bool) -> void:
	if _zone != Zone.TIP:
		return
	cracks += 1
	_cracked = true
	var away := z.global_position - controller.player.global_position
	away.y = 0.0
	if not _tough(z):
		z.interrupt()
		z.knockback(away.normalized() * CRACK_PUSH)
	_crack(point, heavy, true)


## The contact moment: the sweep, then the crack in the air if the tip found
## nothing, and the heavy's pop round wherever it cracked.
func _strike(heavy: bool) -> void:
	_sweep(heavy)
	if _plain:
		return
	if not _cracked:
		_cracked = true
		air_cracks += 1
		_crack(_reach_end(heavy), heavy, false)
	if heavy:
		_pop(crack_point)


## Strikes every zombie in reach not yet struck this lash: the one the tip
## cracks first (the zombie in the band nearest the aim), then the nearest.
func _sweep(heavy: bool) -> void:
	var cap := HEAVY_TARGETS if heavy else data.melee_max_targets
	# Nothing lands before the contact moment: the tip is not there yet.
	if not _connected or _struck.size() >= cap:
		return
	var found := _reachable(heavy)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	var tip: Variant = null if _cracked or _plain else _tip_entry(found)
	if tip != null:
		found.erase(tip)
		found.push_front(tip)
	var player := controller.player
	var eye := player.aim_transform()
	var first := _struck.is_empty()
	var struck := 0
	var slapped := true
	if first:
		backstabbed = false
	for entry: Array in found:
		if _struck.size() >= cap:
			break
		var z: Zombie = entry[0]
		var target := _aim_point(z, eye.origin)
		if target == Vector3.INF:
			continue
		var dir := (target - eye.origin).normalized()
		var flat := Vector3(dir.x, 0.0, dir.z)
		var point := target - (flat.normalized() if flat.length() > 0.01 else Vector3.ZERO) * z.data.capsule_radius * z.data.body_scale
		_zone = Zone.TIP if tip != null and entry == tip else (Zone.SLAP if not heavy and float(entry[1]) < SLAP_RANGE else Zone.CORD)
		slapped = slapped and _zone == Zone.SLAP
		if struck == 0 and _connected and lash_point == Vector3.INF:
			# A zombie that stepped into the lash after it was thrown: the cord lands on it.
			lash_point = target
		_struck.append(z)
		_hit(z, point, dir, heavy)
		struck += 1
	if struck == 0:
		return
	if first:
		hits += 1
		player.add_shake(0.2 if heavy else 0.08)
		player.add_recoil(0.6 if heavy else 0.25, (0.3 if swing_index % 2 == 1 else -0.3) * (0.5 if heavy else 1.0))
	var at := player.global_position + _flat_forward() * 1.5
	if slapped and not _plain:
		Sfx.play_at(&"st_slap", at, -3.0, randf_range(0.94, 1.06))
	else:
		Sfx.play_at(data.melee_hit_sound, at, -4.0, randf_range(0.92, 1.08))


## Every zombie the lash reaches now, with those it locked on to at its start
## that have drifted a little out of it: [zombie, gap, degrees off].
func _reachable(heavy: bool) -> Array:
	var found := _candidates(heavy, 0.0, 0.0)
	if _locked.is_empty():
		return found
	for entry: Array in _candidates(heavy, LOCK_DEGREES, LOCK_REACH):
		var z: Zombie = entry[0]
		if _locked.has(z) and not found.any(func(e: Array) -> bool: return e[0] == z):
			found.append(entry)
	return found


## The entry of `found` the tip cracks on: in the band, nearest the aim (null with none there).
func _tip_entry(found: Array) -> Variant:
	var best: Variant = null
	for entry: Array in found:
		if in_band(float(entry[1])) and (best == null or float(entry[2]) < float(best[2])):
			best = entry
	return best


## True for a gap (metres to a zombie's surface) inside the crack band.
func in_band(gap: float) -> bool:
	return gap >= data.max_range - CRACK_BAND


## Where the lash in progress is thrown: at the zombie its tip will crack on,
## else at the one nearest the aim that both lines of sight reach.
func _take_aim(heavy: bool) -> void:
	var eye := controller.player.aim_transform().origin
	var found := _reachable(heavy)
	lash_point = Vector3.INF
	lash_cracks = false
	var tip: Variant = null if _plain else _tip_entry(found)
	if tip != null:
		lash_point = _aim_point(tip[0], eye)
		lash_cracks = lash_point != Vector3.INF
	if lash_point != Vector3.INF:
		return
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	for entry: Array in found:
		lash_point = _aim_point(entry[0], eye)
		if lash_point != Vector3.INF:
			return


## The end of the reach along the aim (short of any scenery in the way).
func _reach_end(heavy: bool) -> Vector3:
	var eye := controller.player.aim_transform()
	var to := eye.origin - eye.basis.z * (data.max_range + (HEAVY_REACH if heavy else 0.0))
	var q := PhysicsRayQueryParameters3D.create(eye.origin, to, WeaponController.MASK_WORLD)
	var hit := controller.player.get_world_3d().direct_space_state.intersect_ray(q)
	return to if hit.is_empty() else Vector3(hit["position"]) + eye.basis.z * 0.15


func _tough(z: Zombie) -> bool:
	return z.data.heavy or z.rank == Zombie.RANK_BOSS or z.data.mass >= ALPHA_MASS


## The crack at `at`: the sound and the burst, louder and brighter on a zombie.
func _crack(at: Vector3, heavy: bool, on_zombie: bool) -> void:
	crack_point = at
	crack_heavy = heavy
	var toward := (controller.player.aim_transform().origin - at).normalized()
	StringTheoryFx.crack(_level(), at, toward, heavy, on_zombie)
	Sfx.play_at(&"st_heavy_crack" if heavy else &"st_crack", at, (0.0 if heavy else -1.0) if on_zombie else -7.0, randf_range(0.95, 1.06), 14.0)
	if on_zombie:
		Sfx.play_at(&"st_bell", at, -5.0, randf_range(0.97, 1.05), 14.0)


## The heavy's pop: every zombie but the tough within POP_RADIUS of `at` is staggered and nudged away.
func _pop(at: Vector3) -> void:
	for node in controller.player.get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z.is_dead() or _tough(z):
			continue
		var away := z.global_position - at
		away.y = 0.0
		if away.length() > POP_RADIUS + z.data.capsule_radius * z.data.body_scale:
			continue
		z.interrupt()
		z.knockback(away.normalized() * CRACK_PUSH * 0.6)


# --- the reticle pip and the bots ------------------------------------------------------

## What the crosshair is on: 0 nothing the whip reaches, 1 a zombie the cord
## reaches, 2 a zombie in the crack band.
func crosshair_zone() -> int:
	var eye := controller.player.aim_transform()
	var look := -eye.basis.z
	var best := 0
	var nearest := INF
	for entry: Array in super._candidates(false, 0.0, 0.0):
		var z: Zombie = entry[0]
		var radius := z.data.capsule_radius * z.data.body_scale + 0.12
		var along := (z.global_position - eye.origin).dot(look)
		if along <= 0.0 or along >= nearest:
			continue
		var p := eye.origin + look * along
		var flat := Vector2(p.x - z.global_position.x, p.z - z.global_position.z).length()
		var height := p.y - z.global_position.y
		if flat > radius or height < -0.1 or height > z.data.capsule_height * z.data.body_scale + 0.15:
			continue
		if _aim_point(z, eye.origin) == Vector3.INF:
			continue
		nearest = along
		best = 2 if in_band(float(entry[1])) else 1
	return best


## Bots: 1 to close in on `target`, -1 to back off, 0 to hold: they keep it in the crack band.
func bot_spacing(target: Zombie) -> int:
	var gap := _gap(target)
	if gap > data.max_range - BOT_MARGIN:
		return 1
	if gap < data.max_range - CRACK_BAND + BOT_MARGIN:
		return -1
	return 0


## Bots never hold AIM with the whip (the heavy is the player's call).
func bot_aim() -> bool:
	return false


func bot_fire(_nearest: float) -> bool:
	return true


## Bots lash whatever is within reach and near the aim.
func bot_hold(target: Zombie) -> bool:
	if _gap(target) > data.max_range:
		return false
	var to := target.global_position - controller.player.global_position
	to.y = 0.0
	return to.length() < 0.05 or rad_to_deg(_flat_forward().angle_to(to.normalized())) <= BOT_AIM_DEGREES


## Metres from the player's centre to the surface of `z`, along the ground.
func _gap(z: Zombie) -> float:
	var to := z.global_position - controller.player.global_position
	return Vector2(to.x, to.z).length() - z.data.capsule_radius * z.data.body_scale
