class_name ThrowBot
extends RefCounted
## The dev driver's throwables (--throws, scripts/dev/dev_driver.gd): now and
## then, with a charge left and its target at mid range, the bot holds THROW
## through the draw and wind-up, pitches its look so the full throw lands on
## the target (the same flight as ThrownItem) and lets go. The loadout station
## fills the charges back up in a break. With --throws=all it carries every
## throwable in turn, the next one as soon as the last charge is gone (the
## throwables check). It logs "[dev] throws=.." at the end.

## The target range (m) the bot throws at.
const RANGE_MIN := 7.0
const RANGE_MAX := 18.0
## Seconds between throws (plus up to GAP_JITTER).
const GAP := 5.0
const GAP_JITTER := 4.0
## How long THROW is held: past the draw and wind-up, a full-strength throw.
const HOLD := 0.62

var dev: Node
## Every throwable in turn (--throws=all).
var cycle := false
var _used: Array[String] = []
var _hold := 0.0
var _wait := 4.0
var _pitch := 0.0


func _init(driver: Node, every := false) -> void:
	dev = driver
	cycle = every


## One fight frame, after the driver aimed at `target` (null: nothing to throw at).
func fight(delta: float, player: Player, target: Zombie) -> void:
	var ctrl := player.get_node_or_null("ThrowController") as ThrowController
	if ctrl == null or ctrl.data == null:
		return
	if not String(ctrl.data.id) in _used:
		_used.append(String(ctrl.data.id))
	if cycle and _hold <= 0.0 and ctrl.charges <= 0 and not ctrl.busy():
		var all := ThrowableCatalog.all()
		ctrl.set_throwable(all[(all.find(ctrl.data) + 1) % all.size()])
	if _hold > 0.0:
		_hold -= delta
		player.set_look(player.rotation.y, _pitch)
		if _hold <= 0.0:
			dev._set_held(ThrowController.ACTION, false)
			_wait = GAP + randf() * GAP_JITTER
		return
	_wait -= delta
	if _wait > 0.0 or target == null or ctrl.charges <= 0 or ctrl.busy():
		return
	var to := target.global_position - player.camera.global_position
	var flat := Vector2(to.x, to.z).length()
	if flat < RANGE_MIN or flat > RANGE_MAX:
		return
	_pitch = _pitch_for(ctrl.data, flat, to.y) - deg_to_rad(ctrl.data.throw_lift)
	dev._set_held(ThrowController.ACTION, true)
	_hold = HOLD


func report(player: Player) -> String:
	var ctrl := player.get_node_or_null("ThrowController") as ThrowController
	if ctrl == null or ctrl.data == null:
		return "[dev] throws=0 throwable=none"
	return "[dev] throws=%d throwables=%s charges_left=%d" % [ctrl.throws, ",".join(_used), ctrl.charges]


## The lowest launch angle (radians) that carries a full throw `flat` metres
## out and `rise` metres up (negative: down); 35 degrees when none does.
static func _pitch_for(t: ThrowableData, flat: float, rise: float) -> float:
	for step in 60:
		var a := deg_to_rad(-15.0 + step)
		var vx := t.throw_speed * cos(a)
		var vy := t.throw_speed * sin(a)
		if vx <= 0.1:
			break
		var time := flat / vx
		var y := vy * time - 0.5 * t.throw_gravity * time * time
		if y >= rise:
			return a
	return deg_to_rad(35.0)
