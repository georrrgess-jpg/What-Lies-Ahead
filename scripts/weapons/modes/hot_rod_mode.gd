class_name HotRodMode
extends WeaponMode
## Hot Rod: a lever-action rifle loaded one round at a time through its side
## gate. WeaponData.reload_time is a reload from empty: rolling the rifle
## over (LOAD_OPEN), a round per LOAD_ROUND, rolling it back (LOAD_CLOSE).
## A partial reload only loads what is missing, so it is that much shorter:
## the controller's reload is cut by LOAD_ROUND for every round still in the
## tube (or every round the reserve cannot give). The lever is worked after
## every shot (WeaponData.fire_interval; the view throws it).

## Seconds of the reload: rolling the rifle over, each round, rolling it back.
const LOAD_OPEN := 0.42
const LOAD_ROUND := 0.32
const LOAD_CLOSE := 0.5

var _hooked := false


## Rounds a reload starting now puts in the tube (what is missing, as far as
## the reserve goes); the full magazine with no controller (contact sheets).
static func rounds_to_load(weapon: WeaponData, c: WeaponController) -> int:
	if c == null or c.current != weapon:
		return weapon.magazine_size
	return clampi(mini(weapon.magazine_size - c.magazine(), c.reserve()), 0, weapon.magazine_size)


## Seconds a reload of `rounds` rounds takes (the weapon's reload_time for a full one).
static func load_time(weapon: WeaponData, rounds: int) -> float:
	return maxf(LOAD_OPEN + LOAD_CLOSE, weapon.reload_time - float(weapon.magazine_size - rounds) * LOAD_ROUND)


func trigger(_spinning: bool, _delta: float) -> bool:
	_hook()
	return true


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


## Only the missing rounds are loaded: the rest of the reload is cut.
func _on_reload_started(weapon: WeaponData, duration: float) -> void:
	if weapon != data:
		return
	var cut := duration - load_time(data, rounds_to_load(data, controller))
	if cut > 0.01:
		controller.hurry_reload(data, cut)
