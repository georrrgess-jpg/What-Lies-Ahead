class_name ThrowController
extends Node
## The throwable slot: the fourth piece of kit, thrown with its own input
## (THROW: G, the pad's LB) whatever weapon is in hand. Added to the player
## at start-up (Player._ready); the throwable is the loadout's
## (ThrowableCatalog.equipped, or --throwable=<id> from the dev tools).
##
##   press    the gun dips, the hand comes up from the belt with the item
##            (ThrowView); a cookable fuse starts burning in the hand
##   hold     the arm winds up and the arc preview (ThrowArc) shows the path
##            and a landing ring the size of the effect
##   release  the arm whips through and the item flies (ThrownItem); a quick
##            tap throws at once, a little shorter. A cooked fuse that burns
##            down in the hand throws itself.
##
## Charges (ThrowableData.charges) last the run; the loadout station fills
## them back up when the player steps up to it in a break. Throwing is held
## back while the station's menu is open, while mantling and while dead.

signal charges_changed(charges: int, maximum: int)
signal thrown(data: ThrowableData)

const ACTION := &"throw"
const KEYS: Array[Key] = [KEY_G]
const PAD_BUTTON := JOY_BUTTON_LEFT_SHOULDER
## A press shorter than this is a tap: a quick throw.
const TAP_TIME := 0.18
## A cooked fuse throws itself this long before it would go off.
const COOK_MARGIN := 0.25
## A cooking fuse ticks this often (seconds), faster as it burns down.
const COOK_TICK := 0.4
## Where a throw leaves from, against the eye (metres: right, down, ahead).
const LAUNCH_OFFSET := Vector3(0.1, -0.06, -0.45)
## Share of the player's own velocity the item carries.
const INHERIT := 0.6

var data: ThrowableData
var charges := 0
var player: Player
var view: ThrowView
var arc: ThrowArc
## Throws made this run (the bot's log).
var throws := 0

var _held := 0.0
var _holding := false
var _cook := 0.0
var _quick := false
var _tick := 0.0
var _director: RunDirector


## Adds the THROW action (G, the pad's LB) unless the project defines it.
static func ensure_action() -> void:
	if not InputMap.has_action(ACTION):
		InputMap.add_action(ACTION, 0.2)
		for key in KEYS:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(ACTION, e)
	var pad := InputEventJoypadButton.new()
	pad.button_index = PAD_BUTTON
	if not InputMap.action_has_event(ACTION, pad):
		InputMap.action_add_event(ACTION, pad)


func _ready() -> void:
	ensure_action()
	player = get_parent() as Player
	var forced := StringName(_dev_arg("throwable"))
	set_throwable(ThrowableCatalog.find(forced) if forced != &"" else ThrowableCatalog.equipped())
	arc = ThrowArc.new()
	add_child(arc)


## Carries throwable `t` with full charges.
func set_throwable(t: ThrowableData) -> void:
	data = t
	charges = t.charges if t else 0
	if view:
		view.queue_free()
		view = null
	if t and player and player.view:
		view = ThrowView.new()
		view.name = "ThrowView"
		view.player = player
		view.view = player.view
		player.view.add_child(view)
		view.setup(t)
		view.released.connect(_on_released)
		view.finished.connect(_on_finished)
	charges_changed.emit(charges, max_charges())


func max_charges() -> int:
	return data.charges if data else 0


## True while a throw is on screen (the gun is dipped).
func busy() -> bool:
	return view != null and view.busy()


## Fills the charges back up (the loadout station). Returns how many it added.
func refill() -> int:
	var added := max_charges() - charges
	if added > 0:
		charges = max_charges()
		charges_changed.emit(charges, max_charges())
	return added


## The run director, once there is one.
func director() -> RunDirector:
	if _director == null or not is_instance_valid(_director):
		_director = get_tree().get_first_node_in_group("run_director") as RunDirector
	return _director


func _physics_process(delta: float) -> void:
	if data == null or view == null:
		return
	_station_refill()
	var can := player.alive and player.controls_enabled and not player.is_traversing() and not _at_station()
	if not player.alive and view.busy():
		_cancel()
		return
	if _holding:
		_held += delta
		_cook += delta
		var pressed := Input.is_action_pressed(ACTION)
		var fuse_out := data.cookable and data.fuse > 0.0 and _cook >= data.fuse - COOK_MARGIN
		if not pressed or fuse_out or not player.alive:
			_let_go()
		else:
			_show_arc(true)
			_cook_tick(delta)
		return
	arc.hide_path()
	if can and Input.is_action_just_pressed(ACTION) and not view.busy():
		if charges <= 0:
			Sfx.play(&"empty_click", -6.0)
			return
		_begin()


func _begin() -> void:
	_holding = true
	_held = 0.0
	_cook = 0.0
	_tick = COOK_TICK
	player.weapons.held_by_throw = true
	player.view.cancel_inspect()
	view.setup_gloves(player.weapons.current)
	view.draw()
	Sfx.play(data.draw_sound, -6.0, randf_range(0.95, 1.05))
	get_tree().create_timer(ThrowView.DRAW_TIME * 0.6, false).timeout.connect(func():
		if _holding:
			Sfx.play(data.windup_sound, -9.0, randf_range(0.95, 1.05)))


## The fuse burning in the hand: a tick that quickens as it runs down.
func _cook_tick(delta: float) -> void:
	if not data.cookable or data.fuse <= 0.0:
		return
	_tick -= delta
	if _tick <= 0.0:
		var left := clampf(1.0 - _cook / data.fuse, 0.0, 1.0)
		_tick = COOK_TICK * (0.35 + 0.65 * left)
		Sfx.play(&"ssx_click", -12.0, 1.5 + (1.0 - left) * 0.5)


func _let_go() -> void:
	_holding = false
	_quick = _held < TAP_TIME
	arc.hide_path()
	view.throw(_quick)


func _cancel() -> void:
	_holding = false
	arc.hide_path()
	view.cancel()
	player.weapons.held_by_throw = false


## The item leaves the hand: it flies from the launch point along the aim.
func _on_released() -> void:
	if not player.alive:
		return
	var launch := _launch()
	var level := player.get_parent()
	ThrownItem.launch(level, self, data, launch[0], launch[1], _cook if data.cookable else 0.0)
	charges = maxi(0, charges - 1)
	throws += 1
	charges_changed.emit(charges, max_charges())
	thrown.emit(data)
	Sfx.play(data.throw_sound, -3.0, randf_range(0.94, 1.06))


func _on_finished() -> void:
	player.weapons.held_by_throw = false


## [from, velocity] of a throw now (a tap throws softer than a full wind-up).
func _launch() -> Array:
	var cam := player.camera.global_transform
	var eye := cam.origin
	var from := cam * LAUNCH_OFFSET
	var space := player.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(eye, from, WeaponController.MASK_WORLD)
	q.exclude = [player.get_rid()]
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		from = Vector3(hit["position"]) + (eye - from).normalized() * 0.1
	var full := clampf((_held - TAP_TIME) / (ThrowView.DRAW_TIME + ThrowView.WIND_TIME - TAP_TIME), 0.0, 1.0)
	var speed := lerpf(data.tap_speed, data.throw_speed, full) if not _quick else data.tap_speed
	var aim := -cam.basis.z
	aim = aim.rotated(cam.basis.x.normalized(), deg_to_rad(data.throw_lift))
	var vel := aim * speed + player.velocity * INHERIT
	return [from, vel]


func _show_arc(on: bool) -> void:
	if not on or _held < ThrowView.DRAW_TIME * 0.7:
		arc.hide_path()
		return
	var launch := _launch()
	var strength := clampf((_held - ThrowView.DRAW_TIME * 0.7) / 0.15, 0.0, 1.0)
	arc.show_path(data, launch[0], launch[1], strength, [player.get_rid()])


## True while the player stands at the open loadout station in a break.
func _at_station() -> bool:
	var d := director()
	return d != null and d.kiosk_available()


func _station_refill() -> void:
	var d := director()
	if d != null and d.kiosk_available() and charges < max_charges():
		var added := refill()
		if added > 0:
			Sfx.play(&"ssx_click", -4.0, 1.1)
			d.notice.emit("%s refilled" % (data.display_name + "s"), &"good")


static func _dev_arg(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.split("=", true, 1)[1]
	return ""
