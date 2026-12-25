class_name SignButton
extends Button
## The kit's button: a painted fairground sign with a darker lip. It grows a
## little and sends a shine across its face on hover or keyboard focus,
## squashes when pressed, shows the focus ring while focused and plays the kit's
## sounds; the paint flashes when struck, a disabled sign goes grey and
## matt and does not react. Every face is candy enamel: a gloss band over
## the top half, a rim light and a darker lip (tools/gen_ui_textures.py).
## Make one through UiKit (sign_button, back_button, icon_button,
## toggle_button) or SignButton.make().
##
## A button whose action is not open yet is locked, not disabled:
##
##   deploy.set_locked("CLEAR NEON SKYLINE", "Finish world 2 to open this one.")
##   deploy.locked_pressed.connect(_explain)     # optional: pressed never fires while locked
##   deploy.set_locked("")                        # open again, as it was
##
## It then shows a padlock and what unlocks it on a dark face in an amber
## pin-stripe, still takes focus (so a pad player can read why), and answers
## a press with a rattle and a shake.

## The player pressed the button while it is locked (set_locked).
signal locked_pressed

enum Kind {
	## Pink: the one action a screen is about (PLAY, DEPLOY, EQUIP).
	PRIMARY,
	## Teal: everything else.
	SECONDARY,
	## Gold: spend Sparks, claim a reward.
	GOLD,
	## Purple: quiet actions and the off state of toggles.
	NEUTRAL,
	## Teal plate with pointed ends: BACK.
	BACK,
	## Small dark square holding an icon.
	ICON,
}

const _COLORS := {Kind.PRIMARY: &"pink", Kind.SECONDARY: &"teal", Kind.GOLD: &"gold", Kind.NEUTRAL: &"purple"}

var kind := Kind.PRIMARY
## 0-1 while the shine crosses the face, -1 otherwise.
var shine := -1.0:
	set(v):
		shine = v
		queue_redraw()
## What set_locked() replaced, to put back when the button opens.
var _unlocked := {}

static var _tab_boxes := {}
## Locked faces by state and padding (_locked_box).
static var _locked_boxes := {}
var _shine_points := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


static func make(text_value: String, button_kind := Kind.PRIMARY, font_size := 36) -> SignButton:
	var b := SignButton.new()
	b.text = text_value
	b.kind = button_kind
	b.add_theme_font_size_override("font_size", font_size)
	b._style()
	return b


static func make_icon(icon_name: StringName, tooltip := "") -> SignButton:
	var b := SignButton.new()
	b.kind = Kind.ICON
	b.icon = KitTex.tex(icon_name)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(64, 64)
	b.tooltip_text = tooltip
	b._style()
	return b


static func make_toggle(text_value: String, group: ButtonGroup = null, font_size := 26) -> SignButton:
	var b := make(text_value, Kind.NEUTRAL, font_size)
	b.toggle_mode = true
	b.button_group = group
	b.add_theme_stylebox_override("pressed", KitTex.button(&"btn", &"pink", &"normal"))
	b.add_theme_stylebox_override("hover_pressed", KitTex.button(&"btn", &"pink", &"hover"))
	b._fit_frames()
	return b


## A quiet toggle for tab rows that sit on dark bars: dark when off, pink when on.
static func make_tab(text_value: String, group: ButtonGroup = null, font_size := 28) -> SignButton:
	var b := make_toggle(text_value, group, font_size)
	if _tab_boxes.is_empty():
		for state in [&"normal", &"hover"]:
			_tab_boxes[state] = _narrow(KitTex.button(&"btn_icon", &"", state))
			_tab_boxes[StringName("on_" + state)] = _narrow(KitTex.button(&"btn", &"pink", state))
	b.add_theme_stylebox_override("normal", _tab_boxes[&"normal"])
	b.add_theme_stylebox_override("hover", _tab_boxes[&"hover"])
	b.add_theme_stylebox_override("pressed", _tab_boxes[&"on_normal"])
	b.add_theme_stylebox_override("hover_pressed", _tab_boxes[&"on_hover"])
	b._fit_frames()
	return b


## A copy of a button box with the side padding of a tab.
static func _narrow(box: StyleBoxTexture) -> StyleBoxTexture:
	var sb: StyleBoxTexture = box.duplicate()
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 10
	sb.content_margin_bottom = 16
	return sb


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	KitHover.attach(self, UiFx.HOVER_SCALE, true, _on_lift)
	for sig: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		sig.connect(_refresh_locked)
	button_down.connect(_on_down)
	pressed.connect(_on_pressed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit_frames()


## Keeps the frame from squeezing on compact buttons (KitTex.fit_frames).
func _fit_frames() -> void:
	KitTex.fit_frames(self)


## Applies the textures and text colours of `kind`.
func _style() -> void:
	var family: StringName = &"btn"
	var color: StringName = _COLORS.get(kind, &"")
	if kind == Kind.BACK:
		family = &"sign_back"
	elif kind == Kind.ICON:
		family = &"btn_icon"
	for state in [&"normal", &"hover", &"pressed"]:
		add_theme_stylebox_override(state, KitTex.button(family, color, state))
	add_theme_stylebox_override("hover_pressed", KitTex.button(family, color, &"pressed"))
	add_theme_stylebox_override("focus", KitTex.box(&"focus_ring"))
	add_theme_stylebox_override("disabled", KitTex.button(family, color, &"normal") if kind == Kind.ICON else KitTex.button(&"btn", &"grey", &"normal"))
	add_theme_font_override("font", UiKit.display_font())
	if kind == Kind.GOLD:
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			add_theme_color_override(c, Color("3a1a08"))
		add_theme_color_override("font_outline_color", Color(1.0, 0.95, 0.75, 0.5))
		add_theme_constant_override("outline_size", 4)
	if kind == Kind.ICON:
		add_theme_constant_override("icon_max_width", 36)
	_fit_frames()


## KitHover lifted or dropped the button: a lifted sign catches a band of light.
func _on_lift(lifted: bool) -> void:
	if not lifted or kind == Kind.ICON:
		return
	shine = 0.0
	var tw := create_tween()
	tw.tween_property(self, "shine", 1.0, 0.32)
	tw.tween_callback(func(): shine = -1.0)


# --- the locked state -------------------------------------------------------------------

## Locks the button behind `requirement` ("LEVEL 20", "CLEAR NEON SKYLINE"):
## padlock and requirement on the locked face; `hint` is the longer reason,
## shown as its tip. An icon button keeps to the padlock and puts both in the
## tip. "" opens the button again with the face it had.
func set_locked(requirement: String, hint := "") -> void:
	if requirement == "":
		if _unlocked.is_empty():
			return
		text = _unlocked["text"]
		icon = _unlocked["icon"]
		disabled = _unlocked["disabled"]
		tooltip_text = _unlocked["tooltip"]
		add_theme_stylebox_override("disabled", _unlocked["box"])
		for item in ["font_disabled_color", "icon_disabled_color"]:
			remove_theme_color_override(item)
		_unlocked = {}
		_fit_frames()
		queue_redraw()
		return
	if _unlocked.is_empty():
		var rest := get_theme_stylebox("normal")
		_unlocked = {"text": text, "icon": icon, "disabled": disabled, "tooltip": tooltip_text,
			"box": get_theme_stylebox("disabled"), "rest": rest.get_meta(&"kit_base", rest)}
	disabled = true
	shine = -1.0
	if kind == Kind.ICON:
		icon = KitTex.tex(&"icon_lock")
		tooltip_text = requirement if hint == "" else "%s. %s" % [requirement, hint]
	else:
		icon = null
		text = requirement
		tooltip_text = hint
	add_theme_color_override("font_disabled_color", UiKit.AMBER)
	add_theme_color_override("icon_disabled_color", Color.WHITE)
	_refresh_locked()
	queue_redraw()


## Whether set_locked() holds the button shut.
func is_locked() -> bool:
	return not _unlocked.is_empty()


## The locked face answers the pointer and focus with its lit pin-stripe.
func _refresh_locked() -> void:
	if _unlocked.is_empty():
		return
	add_theme_stylebox_override("disabled", _locked_box(&"hover" if KitHover.is_pointed(self) or has_focus() else &"normal"))
	_fit_frames()


## The locked face in `state`, padded as this button is (a tab stays a tab,
## an icon button stays square) plus the room the padlock takes before the text.
func _locked_box(state: StringName) -> StyleBoxTexture:
	var rest: StyleBox = _unlocked["rest"]
	var room := 0.0 if kind == Kind.ICON else _padlock_size() + _padlock_gap()
	var margins := [rest.get_margin(SIDE_LEFT) + room, rest.get_margin(SIDE_TOP), rest.get_margin(SIDE_RIGHT), rest.get_margin(SIDE_BOTTOM)]
	var key := "%s %s" % [state, margins]
	if not _locked_boxes.has(key):
		var sb: StyleBoxTexture = KitTex.button(&"btn", &"locked", state).duplicate()
		for side in 4:
			sb.set_content_margin(side, margins[side])
		_locked_boxes[key] = sb
	return _locked_boxes[key]


func _padlock_size() -> float:
	return roundf(get_theme_font_size("font_size") * 0.92)


func _padlock_gap() -> float:
	return roundf(get_theme_font_size("font_size") * 0.28)


## The padlock, just before the requirement (the pair is centred on the face).
func _draw_padlock() -> void:
	var box := get_theme_stylebox("disabled")
	var side := _padlock_size()
	var left := box.get_margin(SIDE_LEFT)
	var room := size.x - left - box.get_margin(SIDE_RIGHT)
	var text_width := get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size")).x
	var text_left := left + maxf(0.0, (room - text_width) * 0.5)
	var middle := box.get_margin(SIDE_TOP) + (size.y - box.get_margin(SIDE_TOP) - box.get_margin(SIDE_BOTTOM)) * 0.5
	draw_texture_rect(KitTex.tex(&"icon_lock"), Rect2(text_left - _padlock_gap() - side, middle - side * 0.5, side, side), false)


func _gui_input(event: InputEvent) -> void:
	if _unlocked.is_empty():
		return
	var click := event as InputEventMouseButton
	if (click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed(&"ui_accept"):
		accept_event()
		UiSound.locked()
		UiFx.shake(self)
		locked_pressed.emit()


func _on_down() -> void:
	UiFx.squash(self, UiFx.HOVER_SCALE if KitHover.is_lifted(self) else 1.0)
	# The paint flashes as it is struck.
	self_modulate = Color(1.3, 1.3, 1.3)
	create_tween().tween_property(self, "self_modulate", Color.WHITE, 0.18).set_ease(Tween.EASE_OUT)


func _on_pressed() -> void:
	if kind == Kind.BACK:
		UiSound.back()
	elif toggle_mode:
		UiSound.tab()
	else:
		UiSound.click()


func _draw() -> void:
	if not _unlocked.is_empty() and kind != Kind.ICON:
		_draw_padlock()
	if shine < 0.0 or shine > 1.0:
		return
	var lean := size.y * 0.5
	var x := lerpf(-lean - 30.0, size.x + lean, shine)
	var top := 5.0
	var bottom := size.y - 12.0
	_shine_points[0] = Vector2(clampf(x, 8.0, size.x - 8.0), top)
	_shine_points[1] = Vector2(clampf(x + 30.0, 8.0, size.x - 8.0), top)
	_shine_points[2] = Vector2(clampf(x + 30.0 - lean, 8.0, size.x - 8.0), bottom)
	_shine_points[3] = Vector2(clampf(x - lean, 8.0, size.x - 8.0), bottom)
	if _shine_points[1].x - _shine_points[0].x > 1.0 and _shine_points[2].x - _shine_points[3].x > 1.0:
		draw_colored_polygon(_shine_points, Color(1, 1, 1, 0.2))
