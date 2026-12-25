class_name KitHover
extends RefCounted
## The kit's one hover: a control is "lifted" while the pointer is over it or
## it holds keyboard / pad focus, and it is not a disabled button. A lifted
## control grows a little and ticks; a control that must not grow (a card in
## a tight row animates its picture instead) passes amount 1 and an
## `on_change` to do its own thing. ItemCard and SignButton use it, so cards,
## tiles and buttons all answer the pointer and the pad the same way.
##
##   KitHover.attach(tile)                             # grows 4%, hover tick
##   KitHover.attach(card, 1.0, true, _on_lift)        # no growth: _on_lift(on) animates the picture
##   KitHover.force(card, true)                        # show it lifted (gallery, coach marks)

const _STATE := &"kit_hover"


## Makes `c` lift on hover and on focus. `amount` is the scale while lifted
## (1 = none), `sound` plays the hover tick, `on_change(lifted: bool)` runs
## whenever the state flips.
static func attach(c: Control, amount := UiFx.HOVER_SCALE, sound := true, on_change := Callable()) -> void:
	c.set_meta(_STATE, {"amount": amount, "sound": sound, "on_change": on_change, "lifted": false, "inside": false, "forced": false})
	c.mouse_entered.connect(_pointer.bind(c, true))
	c.mouse_exited.connect(_pointer.bind(c, false))
	c.focus_entered.connect(_update.bind(c, true))
	c.focus_exited.connect(_update.bind(c, false))


## Whether `c` is lifted now.
static func is_lifted(c: Control) -> bool:
	return c.has_meta(_STATE) and bool((c.get_meta(_STATE) as Dictionary)["lifted"])


## Whether the pointer is over `c` (true from inside its mouse_entered, where
## BaseButton.is_hovered() is not yet).
static func is_pointed(c: Control) -> bool:
	return c.has_meta(_STATE) and bool((c.get_meta(_STATE) as Dictionary)["inside"])


## Shows `c` lifted whatever the pointer does (the gallery's forced states, a
## coach mark pointing at it); false hands it back to the pointer and focus.
static func force(c: Control, on: bool) -> void:
	if not c.has_meta(_STATE):
		return
	(c.get_meta(_STATE) as Dictionary)["forced"] = on
	_update(c, false)


static func _pointer(c: Control, inside: bool) -> void:
	(c.get_meta(_STATE) as Dictionary)["inside"] = inside
	_update(c, inside)


static func _update(c: Control, entering: bool) -> void:
	var state: Dictionary = c.get_meta(_STATE)
	var button := c as BaseButton
	var want: bool = state["forced"] or ((state["inside"] or c.has_focus()) and not (button and button.disabled))
	if want == state["lifted"]:
		return
	state["lifted"] = want
	if not is_equal_approx(state["amount"], 1.0):
		UiFx.hover(c, want, state["amount"])
	if want and entering and state["sound"]:
		UiSound.hover()
	var on_change: Callable = state["on_change"]
	if on_change.is_valid():
		on_change.call(want)
