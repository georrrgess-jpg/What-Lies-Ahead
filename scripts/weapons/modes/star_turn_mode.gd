class_name StarTurnMode
extends WeaponMode
## Star Turn: an orrery rifle whose magazine is six glass planets. Each pull
## flings the next planet (StarTurnPlanet) dead straight for the point under
## the crosshair. A planet that strikes a zombie stays as that zombie's moon
## (StarTurnMoon): it circles the host and knocks every other zombie it
## sweeps through. The moons belong to the level, not to this mode, so they
## stay out when the weapon is put away.
##
## WeaponData.reload_time is a reload from empty: LOAD_PLANET for each of the
## six planets. A partial reload only makes the planets that are missing, so
## the controller's reload is cut to LOAD_PLANET a planet (never under
## LOAD_MIN: the rings still have to open and shut).
##
## The rings, the planets and the sun are drawn by
## scripts/weapons/views/star_turn_view.gd, which reads `shots`.

## Seconds of the reload for each planet it makes, and the shortest reload.
const LOAD_PLANET := 0.4
const LOAD_MIN := 0.9
## The share of direct hits taken to land on the head (the Arsenal's figure;
## tools/balance_plugins/star_turn.py reads it).
const HEAD_SHARE := 0.3
## The dev bot (scripts/dev/dev_driver.gd): the heights it aims a planet at
## (times the zombie's body scale), the share of the target's movement it
## leads by, and how far (m) the nearest zombie must be for it to top up.
const BOT_CHEST := 1.0
const BOT_HEAD := 1.45
const BOT_LEAD := 0.8
const BOT_CLEAR := 8.0
## The six planets, in firing order: each has its own look (StarTurnBody.LOOKS)
## and its own celesta note (stt_note0 .. stt_note5), a six-note phrase across
## a magazine. A magazine made bigger (an Endless Mk II bench) fires its
## spare rounds first as the first planet, so its last six are the phrase.
const PLANETS := 6

## Planets flung since the weapon was taken up (the view steps its zodiac
## collar on it).
var shots := 0
var _hooked := false
## The bot's next planet goes for the head.
var _bot_head := false


## Planets a reload starting now makes (what is missing, as far as the
## reserve goes); the full magazine with no controller (contact sheets).
static func planets_to_load(weapon: WeaponData, c: WeaponController) -> int:
	if c == null or c.current != weapon:
		return weapon.magazine_size
	return clampi(mini(weapon.magazine_size - c.magazine(), c.reserve()), 0, weapon.magazine_size)


## Seconds a reload that makes `planets` planets takes (the weapon's
## reload_time for a full magazine).
static func load_time(weapon: WeaponData, planets: int) -> float:
	return clampf(LOAD_PLANET * planets, LOAD_MIN, weapon.reload_time)


func trigger(_spinning: bool, _delta: float) -> bool:
	_hook()
	return true


func launch(from: Vector3, dir: Vector3, _scale: float) -> bool:
	var player := controller.player
	var eye := player.aim_transform().origin
	# The magazine has already given this planet up: 0 is the first of a full six.
	var index := clampi(PLANETS - 1 - controller.magazine(), 0, PLANETS - 1)
	StarTurnPlanet.launch(player.get_parent(), from, _aim_dir(eye, from, dir), player.camera.global_position, index, data, controller)
	Sfx.play(StringName("stt_note%d" % index), -9.0)
	shots += 1
	_bot_head = randf() < HEAD_SHARE
	return true


## One planet at a time on one target: the direct hits only (HEAD_SHARE of
## them on the head). A moon never strikes its own host, so the orbits add
## nothing against a single zombie.
func arsenal_dps(base: float) -> float:
	return base * lerpf(1.0, data.headshot_multiplier, HEAD_SHARE)


## Where the dev bot aims a planet at `target` from `eye`: the chest, or the
## head for HEAD_SHARE of the planets, led for the planet's flight.
func bot_aim_point(target: Zombie, eye: Vector3) -> Vector3:
	var at := target.global_position + Vector3.UP * (BOT_HEAD if _bot_head else BOT_CHEST) * target.data.body_scale
	return at + target.velocity * (BOT_LEAD * eye.distance_to(at) / maxf(1.0, data.projectile_speed))


## True when the dev bot should top the magazine up: enough planets are gone
## that the reload costs no more a planet than a full one, and no zombie is
## within BOT_CLEAR.
func bot_top_up(nearest: float) -> bool:
	var missing := data.magazine_size - controller.magazine()
	return missing * LOAD_PLANET >= LOAD_MIN and controller.reserve() > 0 and nearest > BOT_CLEAR


func dispose() -> void:
	if _hooked and controller.reload_started.is_connected(_on_reload_started):
		controller.reload_started.disconnect(_on_reload_started)
	_hooked = false


## Connects the reload the first time the weapon is used.
func _hook() -> void:
	if _hooked:
		return
	_hooked = true
	controller.reload_started.connect(_on_reload_started)


## Only the missing planets are made: the rest of the reload is cut.
func _on_reload_started(weapon: WeaponData, duration: float) -> void:
	if weapon != data:
		return
	var cut := duration - load_time(data, planets_to_load(data, controller))
	if cut > 0.01:
		controller.hurry_reload(data, cut)


## From the muzzle toward the point under the crosshair (the eye's ray).
func _aim_dir(eye: Vector3, from: Vector3, dir: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(eye, eye + dir * data.max_range, WeaponController.MASK_WORLD | WeaponController.MASK_ENEMIES)
	q.exclude = [controller.player.get_rid()]
	var hit := controller.player.get_world_3d().direct_space_state.intersect_ray(q)
	var at: Vector3 = hit["position"] if not hit.is_empty() else eye + dir * data.max_range
	var to := at - from
	return to.normalized() if to.length() > 1.0 else dir
