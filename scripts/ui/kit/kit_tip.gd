class_name KitTip
extends CanvasLayer
## Tips: a small floating plate beside a control that says more about it. A
## tip shows after a short hover and, for players on keys or a pad, after
## the control has held focus for a moment, so nothing a mouse can read is
## out of reach of a pad. It is placed beside its control, clamped to the
## window, on its own layer above everything, and never takes the pointer.
##
##   UiKit.tooltip(button, "What this does")                  # one line (also the engine's hover text)
##   UiKit.tip(card, "ION CARBINE", "Sustained fire.", [["DPS", "131", 12.0], ["RANGE", "36 m"]])
##   KitTip.attach_custom(card, func() -> Control: return _compare_panel(weapon))
##
## rows: [name, value] or [name, value, delta]; a delta shows green with "+"
## when it is above zero and red when below (a comparison with what is
## equipped).
##
## Every control with plain hover text (`tooltip_text`) gets the focus tip
## for free: the engine shows that text on hover (in the same plate, from the
## theme) and KitTip shows it on keyboard or pad focus. A tip goes away when
## its control is pressed, loses the pointer or the focus, or leaves the
## screen. One shared layer; it works while paused.

## Seconds the pointer rests on a control, and a control holds keyboard or
## pad focus, before its tip shows.
const HOVER_DELAY := 0.35
const FOCUS_DELAY := 0.6
## Above dialogs (90) so their buttons can have tips; below the loading screen (100).
const LAYER := 95
const MAX_WIDTH := 420.0
## Space between the control and its tip, and between the tip and the window's edge.
const GAP := 12.0
const EDGE := 16.0
const _SPEC := &"kit_tip"

static var _layer: KitTip

var _plate: PanelContainer
var _timer: Timer
## The control the timer is waiting on or the plate is shown for.
var _target: Control
## The last input came from keys or a pad (focus tips are for them only).
var _keys := false


## Gives `target` a tip: `title` in the accent, `body` under it, then `rows`
## (see above). With only a title the tip is one plain line.
static func attach(target: Control, title: String, body := "", rows: Array = [], accent := UiKit.CYAN) -> void:
	_register(target, {"title": title, "body": body, "rows": rows, "accent": accent})


## Gives `target` a tip built by `build() -> Control` each time it shows
## (a comparison, a picture); the Control goes on the tip's plate.
static func attach_custom(target: Control, build: Callable) -> void:
	_register(target, {"build": build})


## Removes the tip of `target`.
static func detach(target: Control) -> void:
	if not target.has_meta(_SPEC):
		return
	target.remove_meta(_SPEC)
	if is_instance_valid(_layer) and _layer._target == target:
		_layer._hide()


## Hides the tip that is up, if any (a page change, a dialog opening).
static func hide_all() -> void:
	if is_instance_valid(_layer):
		_layer._hide()


## Shows the tip of `target` now, without waiting (the gallery, a coach mark).
static func show_now(target: Control) -> void:
	var layer := _ensure()
	if layer:
		layer._show.call_deferred(target)


## Makes sure the shared layer exists (UiKit.apply calls it, so focus tips
## work on every screen). Safe to call often.
static func install() -> void:
	_ensure()


static func _register(target: Control, spec: Dictionary) -> void:
	var fresh := not target.has_meta(_SPEC)
	target.set_meta(_SPEC, spec)
	_ensure()
	if not fresh:
		return
	target.mouse_entered.connect(_on_pointer.bind(target, true))
	target.mouse_exited.connect(_on_pointer.bind(target, false))


static func _on_pointer(target: Control, inside: bool) -> void:
	if not is_instance_valid(_layer) or not target.has_meta(_SPEC):
		return
	if inside:
		_layer._wait(target, HOVER_DELAY)
	elif _layer._target == target:
		_layer._hide()


static func _ensure() -> KitTip:
	if is_instance_valid(_layer):
		return _layer
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	_layer = KitTip.new()
	tree.root.add_child.call_deferred(_layer)
	return _layer


func _init() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	# Not UiKit.apply(): it installs this layer, which is being made.
	root.theme = UiKit.theme()
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_plate = PanelContainer.new()
	_plate.add_theme_stylebox_override("panel", KitTex.box_copy(&"float_plate", Color.WHITE, Vector2(18, 12)))
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.visible = false
	root.add_child(_plate)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timer)
	add_child(_timer)


func _ready() -> void:
	get_viewport().gui_focus_changed.connect(_on_focus)


## Notes the device in use, and puts the tip away on any press.
func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction:
		_keys = true
		if event.is_pressed() and not event.is_echo() and _plate.visible and not _is_navigation(event):
			_hide()
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > 0.5:
			_keys = true
	elif event is InputEventMouseButton:
		_keys = false
		if event.is_pressed():
			_hide()
	elif event is InputEventMouseMotion:
		_keys = false


func _is_navigation(event: InputEvent) -> bool:
	for action in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]:
		if event.is_action(action):
			return true
	return false


## Focus moved: a player on keys or a pad gets the tip of what they stopped on.
func _on_focus(control: Control) -> void:
	if _target and _target != control:
		_hide()
	if _keys and control and _has_tip(control):
		_wait(control, FOCUS_DELAY)


func _has_tip(control: Control) -> bool:
	return control.has_meta(_SPEC) or control.tooltip_text != ""


func _wait(target: Control, seconds: float) -> void:
	if _plate.visible and _target == target:
		return
	_hide()
	_target = target
	_timer.start(seconds)


func _on_timer() -> void:
	if not is_instance_valid(_target) or not _target.is_visible_in_tree():
		_target = null
		return
	# Still wanted? The pointer is over it, or it holds focus under keys or a pad.
	var hovered := _target.get_global_rect().has_point(_target.get_global_mouse_position()) and not _keys
	if hovered or (_keys and _target.has_focus()):
		_show(_target)
	else:
		_target = null


func _show(target: Control) -> void:
	if not is_instance_valid(target) or not target.is_visible_in_tree():
		return
	_timer.stop()
	_target = target
	for child in _plate.get_children():
		_plate.remove_child(child)
		child.queue_free()
	var content := _content(target)
	if content == null:
		_target = null
		return
	_plate.add_child(content)
	_plate.reset_size()
	_plate.visible = true
	_place()
	if not target.visibility_changed.is_connected(_on_target_hidden):
		target.visibility_changed.connect(_on_target_hidden, CONNECT_ONE_SHOT)
	if not target.tree_exiting.is_connected(_hide):
		target.tree_exiting.connect(_hide, CONNECT_ONE_SHOT)
	_plate.modulate.a = 0.0
	_plate.create_tween().tween_property(_plate, "modulate:a", 1.0, 0.0 if UiFx.calm() else UiFx.FAST)


func _on_target_hidden() -> void:
	_hide()


func _hide() -> void:
	_timer.stop()
	_plate.visible = false
	_target = null


## What goes on the plate for `target`: its custom Control, its title / body
## / rows, or its plain hover text.
func _content(target: Control) -> Control:
	var spec: Dictionary = target.get_meta(_SPEC, {})
	if spec.has("build"):
		var build: Callable = spec["build"]
		var made: Variant = build.call() if build.is_valid() else null
		if made is Control:
			(made as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
			return made
		return null
	var title := String(spec.get("title", ""))
	var body := String(spec.get("body", ""))
	var rows: Array = spec.get("rows", [])
	if spec.is_empty():
		title = target.tooltip_text
	if title == "" and body == "" and rows.is_empty():
		return null
	var accent: Color = spec.get("accent", UiKit.CYAN)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if body == "" and rows.is_empty():
		# A one-line tip reads as a sentence, not as a heading.
		col.add_child(_text(title, 22, UiKit.CREAM, false))
		return col
	if title != "":
		col.add_child(_text(title, UiKit.SIZE_BODY, accent, true))
	if body != "":
		col.add_child(_text(body, UiKit.SIZE_SMALL, UiKit.CREAM, false))
	if not rows.is_empty():
		var rule := ColorRect.new()
		rule.color = Color(accent, 0.3)
		rule.custom_minimum_size = Vector2(0, 2)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(UiKit.spacer(4.0))
		col.add_child(rule)
		col.add_child(UiKit.spacer(2.0))
	# One row with a change keeps the column for all, so the values line up.
	var with_change := rows.any(func(entry: Array) -> bool: return entry.size() > 2)
	for entry: Array in rows:
		col.add_child(_row(entry, with_change))
	return col


## A line of text that wraps inside MAX_WIDTH.
func _text(text: String, font_size: int, color: Color, display: bool) -> Label:
	var label := UiKit.label(text, font_size, color, display)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_constant_override("line_spacing", -6 if not display else -4)
	var font := UiKit.display_font() if display else UiKit.body_font()
	if font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > MAX_WIDTH:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = MAX_WIDTH
	return label


## One row: the name on the left, the value on the right and, when the tip
## has changes (`with_change`), the row's change after it.
func _row(entry: Array, with_change: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiKit.GAP_M)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := UiKit.label(String(entry[0]), UiKit.SIZE_SMALL, UiKit.MUTED, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	if entry.size() > 1:
		row.add_child(UiKit.label(String(entry[1]), UiKit.SIZE_SMALL + 2, UiKit.CREAM, true))
	if with_change:
		var delta := float(entry[2]) if entry.size() > 2 else 0.0
		var shown := ""
		if not is_zero_approx(delta):
			shown = ("+%s" if delta > 0.0 else "%s") % (str(int(delta)) if is_equal_approx(delta, roundf(delta)) else "%.1f" % delta)
		var change := UiKit.label(shown, UiKit.SIZE_SMALL, UiKit.GREEN if delta > 0.0 else UiKit.RED, true)
		change.custom_minimum_size.x = 48
		change.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(change)
	return row


## Puts the plate beside its control: to the side of a tall control (a
## card), under or over a wide one (a button, a row), whichever side has the
## room, and always inside the window.
func _place() -> void:
	var view := _plate.get_viewport_rect()
	var size := _plate.size
	var rect := _target.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, _target.size)
	var wide := rect.size.x > rect.size.y * 1.6
	var below := Vector2(rect.get_center().x - size.x * 0.5, rect.end.y + GAP)
	var above := Vector2(rect.get_center().x - size.x * 0.5, rect.position.y - GAP - size.y)
	var right := Vector2(rect.end.x + GAP, rect.position.y)
	var left := Vector2(rect.position.x - GAP - size.x, rect.position.y)
	var order := [below, above, right, left] if wide else [right, left, below, above]
	var at: Vector2 = order[0]
	for candidate: Vector2 in order:
		if view.grow(-EDGE).encloses(Rect2(candidate, size)):
			at = candidate
			break
	at.x = clampf(at.x, EDGE, maxf(EDGE, view.size.x - size.x - EDGE))
	at.y = clampf(at.y, EDGE, maxf(EDGE, view.size.y - size.y - EDGE))
	_plate.position = at.round()
