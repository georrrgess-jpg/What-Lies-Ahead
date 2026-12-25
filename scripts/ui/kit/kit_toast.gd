class_name KitToast
extends CanvasLayer
## Toasts: short messages on a floating plate that pop in under the header
## row, stack, and leave by themselves. One shared layer above every screen
## (it works while paused). A toast has a kind (its colour, glyph and sound),
## a title, a line of text and optionally a picture:
##
##   UiKit.notify("LOADOUT SAVED")                                         # INFO
##   UiKit.notify("CONTRACT DONE", "Pop 50 runners", KitToast.Kind.SUCCESS)
##   UiKit.notify("LEVEL 60", "New weapon: Comet Hand Cannon", KitToast.Kind.REWARD, thumbnail)
##   UiKit.toast("Not enough Arcade Tokens", UiKit.RED)                    # the older one-line call
##
## At most MAX_SHOWN are up at once: the rest wait their turn. The same
## message again within MERGE_WINDOW seconds does not stack: the toast that
## is up counts it ("x2") and stays a little longer.

enum Kind {
	## Something happened (cyan).
	INFO,
	## It worked: saved, equipped, done (green).
	SUCCESS,
	## Heads up, nothing was refused (amber).
	WARN,
	## It did not work (red).
	ERROR,
	## The player got something: a level, an unlock, tokens (gold).
	REWARD,
}

## Toasts shown at once; more wait in a queue.
const MAX_SHOWN := 3
const MAX_WIDTH := 760.0
## Top of the stack: under the menu's top bar and header row.
const TOP := 208.0
## A repeat within this many seconds joins the toast that is up.
const MERGE_WINDOW := 1.0
const MEDALLION := 52.0
const ART := 64.0
## Icons with their own colours: shown as they are, not as a glyph on a disc.
const PAINTED := [&"icon_spark", &"icon_credit", &"icon_lock", &"icon_star", &"icon_star_empty"]
const _LOOK := {
	Kind.INFO: [Color("35f0ff"), &"icon_info"],
	Kind.SUCCESS: [Color("52f060"), &"icon_check"],
	Kind.WARN: [Color("ffc24a"), &"icon_warn"],
	Kind.ERROR: [Color("ff4d6a"), &"icon_close"],
	Kind.REWARD: [Color("ffd84a"), &"icon_gift"],
}

static var _layer: KitToast

var _stack: VBoxContainer
## Entries waiting for a free place.
var _queue: Array[Dictionary] = []


## Shows a toast of `kind` with a `title` (sign lettering in the kind's
## colour), an optional line of `text` and an optional picture `art` (any
## Control: a thumbnail, a badge; it replaces the kind's glyph).
static func notify(title: String, text := "", kind := Kind.INFO, art: Control = null, seconds := 4.0) -> void:
	var look: Array = _LOOK[kind]
	_send({"title": title, "text": text, "accent": look[0], "icon": look[1], "art": art, "seconds": seconds, "kind": kind})


## Shows a one-line toast in `accent` (see UiKit.toast).
static func show_toast(text: String, accent: Color, icon_name: StringName, seconds: float) -> void:
	var icon := icon_name
	if icon == &"":
		icon = &"icon_close" if accent.is_equal_approx(UiKit.RED) else (&"icon_check" if accent.is_equal_approx(UiKit.GREEN) else &"icon_info")
	_send({"title": "", "text": text, "accent": accent, "icon": icon, "art": null, "seconds": seconds, "kind": -1})


## Removes every toast, shown and waiting (a screen change that makes them stale).
static func clear() -> void:
	if not is_instance_valid(_layer):
		return
	_layer._queue.clear()
	for panel in _layer._stack.get_children():
		panel.queue_free()


static func _send(entry: Dictionary) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if not is_instance_valid(_layer):
		_layer = KitToast.new()
		tree.root.add_child.call_deferred(_layer)
	_layer._push.call_deferred(entry)


func _init() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	UiKit.apply(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_stack = VBoxContainer.new()
	_stack.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_stack.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_stack.offset_top = TOP
	_stack.add_theme_constant_override("separation", UiKit.GAP_S)
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_stack)


func _push(entry: Dictionary) -> void:
	var key := "%s|%s|%s" % [entry["title"], entry["text"], entry["kind"]]
	var now := Time.get_ticks_msec()
	var live := 0
	for panel in _stack.get_children():
		if panel.is_queued_for_deletion() or panel.has_meta(&"leaving"):
			continue
		live += 1
		if panel.get_meta(&"key") == key and now - int(panel.get_meta(&"at")) <= MERGE_WINDOW * 1000.0:
			_merge(panel as Control, entry)
			return
	if live >= MAX_SHOWN:
		_queue.append(entry)
		return
	_show(entry, key)


## One more of the toast that is up: its count goes up and it stays longer.
func _merge(panel: Control, entry: Dictionary) -> void:
	var art: Control = entry["art"]
	if art:
		art.queue_free()
	var count := int(panel.get_meta(&"count")) + 1
	panel.set_meta(&"count", count)
	panel.set_meta(&"at", Time.get_ticks_msec())
	var chip: KitChip = panel.get_meta(&"chip")
	chip.set_text("x%d" % count)
	chip.visible = true
	UiFx.pulse(chip, 1.25)
	_leave_after(panel, float(entry["seconds"]))


func _show(entry: Dictionary, key: String) -> void:
	var accent: Color = entry["accent"]
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", KitTex.box_copy(&"float_plate", Color.WHITE, Vector2(18, 12)))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_meta(&"key", key)
	panel.set_meta(&"at", Time.get_ticks_msec())
	panel.set_meta(&"count", 1)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiKit.GAP_M)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var art: Control = entry["art"]
	if art:
		if art.custom_minimum_size == Vector2.ZERO:
			art.custom_minimum_size = Vector2(ART, ART)
		art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(art)
	else:
		row.add_child(_medallion(accent, entry["icon"]))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -6)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var title := String(entry["title"])
	var text := String(entry["text"])
	if title != "":
		var head := UiKit.label(title, UiKit.SIZE_LABEL, accent.lightened(0.15), true)
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cap_width(head, title, UiKit.display_font(), UiKit.SIZE_LABEL)
		col.add_child(head)
	if text != "":
		var size := UiKit.SIZE_BODY if title == "" else 22
		var line := UiKit.label(text, size, UiKit.CREAM)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cap_width(line, text, UiKit.body_font(), size)
		col.add_child(line)
	var chip := KitChip.make("x2", accent, UiKit.SIZE_SMALL, false)
	chip.visible = false
	row.add_child(chip)
	panel.set_meta(&"chip", chip)
	_stack.add_child(panel)
	match int(entry["kind"]):
		Kind.WARN, Kind.ERROR:
			UiSound.warn()
		Kind.REWARD:
			UiSound.reward()
		_:
			UiSound.toast()
	if UiFx.calm():
		UiFx.fade_in(panel, 0.12)
	else:
		UiFx.pop_in(panel)
	_leave_after(panel, float(entry["seconds"]))


## Text wider than MAX_WIDTH wraps inside it.
func _cap_width(label: Label, text: String, font: Font, font_size: int) -> void:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > MAX_WIDTH:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = MAX_WIDTH
		label.add_theme_constant_override("line_spacing", -6)


## The kind's glyph on a disc in its colour (a painted icon is shown as it is).
func _medallion(accent: Color, icon_name: StringName) -> Control:
	if icon_name in PAINTED:
		return UiKit.icon(icon_name, MEDALLION - 6.0)
	var disc := Control.new()
	disc.custom_minimum_size = Vector2(MEDALLION, MEDALLION)
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.draw.connect(func() -> void:
		var centre := disc.size * 0.5
		var r := MEDALLION * 0.5
		disc.draw_circle(centre, r, Color("1a0b22"), true, -1.0, true)
		disc.draw_circle(centre, r - 2.0, accent, true, -1.0, true)
		disc.draw_circle(centre, r - 5.5, accent.darkened(0.62), true, -1.0, true)
		disc.draw_arc(centre, r - 3.5, PI * 1.15, PI * 1.85, 16, Color(1, 1, 1, 0.5), 2.0, true)
		var glyph := KitTex.tex(icon_name)
		if glyph:
			var side := MEDALLION * 0.5
			disc.draw_texture_rect(glyph, Rect2(centre - Vector2(side, side) * 0.5, Vector2(side, side)), false, accent.lightened(0.55)))
	return disc


## (Re)starts the toast's stay: `seconds`, a fade, then the next in the queue.
func _leave_after(panel: Control, seconds: float) -> void:
	if panel.has_meta(&"stay"):
		(panel.get_meta(&"stay") as Tween).kill()
	var tw := panel.create_tween()
	tw.tween_interval(seconds + 0.25)
	tw.tween_callback(panel.set_meta.bind(&"leaving", true))
	tw.tween_property(panel, "modulate:a", 0.0, 0.3)
	tw.tween_callback(_gone.bind(panel))
	panel.set_meta(&"stay", tw)


func _gone(panel: Control) -> void:
	panel.queue_free()
	if not _queue.is_empty():
		var entry: Dictionary = _queue.pop_front()
		_push(entry)
