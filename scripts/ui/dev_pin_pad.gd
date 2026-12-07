class_name DevPinPad
extends Control
## The access-code pad in front of the developer menu: a keypad on a
## signboard, four dots, and keyboard digits too. A right code opens the menu
## (and keeps it open for the rest of the session); a wrong one clears the dots.
## Works over the pause menu (it ignores the pause).

const LAYER := 92
const KEYPAD := [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["CLEAR", "0", "DEL"]]

var _entry := ""
var _dots: Array[Panel] = []
var _status: Label
var _busy := false
var _panel: KitPanel
var _dim: ColorRect


## Asks for the code, or opens the menu straight away when it was entered
## already this session.
static func open(host: Node) -> void:
	if DevTools.session_unlocked:
		DevMenu.open(host)
		return
	if KitDialog.open_count > 0 or is_instance_valid(host.get_tree().root.find_child("DevPinPad", true, false)):
		return
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var pad := DevPinPad.new()
	pad.name = "DevPinPad"
	layer.add_child(pad)
	host.get_tree().root.add_child(layer)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiKit.apply(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim = ColorRect.new()
	_dim.color = Color(UiKit.INK, 0.8)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = UiKit.signboard()
	center.add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiKit.GAP_M)
	col.custom_minimum_size.x = 560
	_panel.add_child(col)
	var head := UiKit.sign_label("ACCESS CODE", 52, UiKit.AMBER)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var sub := UiKit.label("Staff only. Type the code or tap the keys.", UiKit.SIZE_BODY, UiKit.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	var dots := HBoxContainer.new()
	dots.alignment = BoxContainer.ALIGNMENT_CENTER
	dots.add_theme_constant_override("separation", 22)
	col.add_child(dots)
	for i in DevTools.CODE_LENGTH:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(34, 34)
		dots.add_child(dot)
		_dots.append(dot)
	_status = UiKit.label(" ", UiKit.SIZE_LABEL, UiKit.CYAN, true)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_status)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", UiKit.GAP_M)
	grid.add_theme_constant_override("v_separation", UiKit.GAP_M)
	var center_row := HBoxContainer.new()
	center_row.alignment = BoxContainer.ALIGNMENT_CENTER
	center_row.add_child(grid)
	col.add_child(center_row)
	var first: Button
	for row in KEYPAD:
		for key: String in row:
			var b := UiKit.soft_button(key, 34 if key.length() == 1 else 24)
			b.custom_minimum_size = Vector2(150, 84)
			b.pressed.connect(_press.bind(key))
			grid.add_child(b)
			if key == "5":
				first = b
	var cancel := UiKit.sign_button("CANCEL", SignButton.Kind.NEUTRAL, UiKit.SIZE_LABEL)
	cancel.pressed.connect(_close)
	col.add_child(cancel)
	_paint()
	UiSound.open()
	UiFx.fade_in(_dim, 0.15)
	UiFx.pop_in.call_deferred(_panel)
	first.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if _busy:
		get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		var digit := -1
		if key.keycode >= KEY_0 and key.keycode <= KEY_9:
			digit = key.keycode - KEY_0
		elif key.keycode >= KEY_KP_0 and key.keycode <= KEY_KP_9:
			digit = key.keycode - KEY_KP_0
		if digit >= 0:
			get_viewport().set_input_as_handled()
			_press(str(digit))
			return
		if key.keycode == KEY_BACKSPACE:
			get_viewport().set_input_as_handled()
			_press("DEL")
			return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()


func _press(key: String) -> void:
	if _busy:
		return
	match key:
		"CLEAR":
			_entry = ""
		"DEL":
			_entry = _entry.substr(0, maxi(0, _entry.length() - 1))
		_:
			if _entry.length() < DevTools.CODE_LENGTH:
				_entry += key
	UiSound.click()
	_status.text = " "
	_paint()
	if _entry.length() == DevTools.CODE_LENGTH:
		_check()


func _check() -> void:
	_busy = true
	if DevTools.is_code(_entry):
		DevTools.session_unlocked = true
		_status.text = "ACCESS GRANTED"
		_status.add_theme_color_override("font_color", UiKit.GREEN)
		_paint(UiKit.GREEN)
		UiSound.confirm()
		await get_tree().create_timer(0.4, true, false, true).timeout
		var host := get_parent().get_parent()
		_close()
		DevMenu.open(host)
	else:
		_status.text = "ACCESS DENIED"
		_status.add_theme_color_override("font_color", UiKit.PINK)
		_paint(UiKit.PINK)
		UiSound.back()
		await get_tree().create_timer(0.7, true, false, true).timeout
		_entry = ""
		_status.text = " "
		_status.add_theme_color_override("font_color", UiKit.CYAN)
		_busy = false
		_paint()


## The dots: filled for each digit typed, tinted `tint` when given.
func _paint(tint := Color.TRANSPARENT) -> void:
	for i in _dots.size():
		var filled := i < _entry.length()
		var fill := (tint if tint.a > 0.0 else UiKit.AMBER) if filled else Color(UiKit.INK, 0.95)
		_dots[i].add_theme_stylebox_override("panel", UiKit.box(fill, Color("4a3b86") if not filled else fill.lightened(0.4), 17, 3, 0))


func _close() -> void:
	if not is_inside_tree():
		return
	set_process_input(false)
	get_parent().queue_free()
