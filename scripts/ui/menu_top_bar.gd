class_name MenuTopBar
extends Control
## The menu shell's top bar, always on screen: home and the game's name, one
## tab per section between the Q / E keys that step through them (LB / RB
## on a pad), then the player (level, title, XP), the Arcade Tokens balance,
## settings and quit. Drawn as a dark strip on a riveted teal rail; a bar in
## the open section's accent (MenuSections) slides under its tab and the
## strip's lower edge glows in that accent. When the row runs short of room
## (many sections, a narrow window, a pad's wider glyphs) the name steps
## aside first, then the Q / E keys.

signal home_pressed
signal tab_pressed(id: String)
signal player_pressed
signal settings_pressed
signal quit_pressed

const RAIL := 10.0
## The bar under the open section's tab.
const UNDERLINE := 5.0

var _tabs: KitTabs
var _row: HBoxContainer
var _home: SignButton
var _wordmark: Label
## The open page wants the name shown (every page but home).
var _wants_wordmark := false
## The Q / E (LB / RB) keys either side of the tabs.
var _hints: Array[NavHint] = []
var _title: Label
var _xp: ProgressBar
var _settings: SignButton
## The open section's accent and the underline's span (x, width) in the bar.
var _accent := UiKit.PINK
var _line := Vector2.ZERO
var _from := Vector2.ZERO
## 0-1 along the slide from _from to the open tab.
var _slide := 1.0:
	set(v):
		_slide = v
		queue_redraw()
var _line_alpha := 0.0:
	set(v):
		_line_alpha = v
		queue_redraw()
var _line_tween: Tween
var _open_id := ""


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	custom_minimum_size.y = MenuPage.TOP_BAR
	offset_bottom = MenuPage.TOP_BAR
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_row = row
	row.offset_left = 26
	row.offset_right = -26
	row.offset_top = 6
	row.offset_bottom = -RAIL - 4
	row.add_theme_constant_override("separation", UiKit.GAP_M)
	add_child(row)
	_home = UiKit.icon_button(&"icon_home", "Home")
	_home.pressed.connect(func(): home_pressed.emit())
	row.add_child(_home)
	_wordmark = UiKit.sign_label("WHAT LIES AHEAD", 30)
	_wordmark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_wordmark)
	row.add_child(UiKit.spacer(0, UiKit.GAP_S))
	_hints = [NavHint.make(NavHint.PREV, 36.0), NavHint.make(NavHint.NEXT, 36.0)]
	row.add_child(_hints[0])
	_tabs = KitTabs.make(28, true)
	_tabs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tabs.tab_changed.connect(func(id: StringName): tab_pressed.emit(String(id)))
	row.add_child(_tabs)
	row.add_child(_hints[1])
	row.add_child(UiKit.filler())
	row.add_child(_player_strip())
	row.add_child(UiKit.sparks_chip())
	_settings = UiKit.icon_button(&"icon_gear", "Settings")
	_settings.pressed.connect(func(): settings_pressed.emit())
	row.add_child(_settings)
	var quit := UiKit.icon_button(&"icon_power", "Quit")
	quit.pressed.connect(func(): quit_pressed.emit())
	row.add_child(quit)


## Adds a section tab (in call order).
func add_tab(id: String, text: String) -> void:
	_tabs.add_tab(StringName(id), text.to_upper())
	_tabs.clear_selection()


## Highlights the tab of `id`; any other id (home, settings) clears the row.
func select(id: String) -> void:
	if _tabs.button(StringName(id)):
		_tabs.select(StringName(id))
	else:
		_tabs.clear_selection()
	_wants_wordmark = id != "title"
	_fit_row()
	_open_id = id
	_slide_line.call_deferred(true)


## Moves the accent bar under the open section's tab (gone on home and
## pages without a tab) and recolours the strip's edge. The bar's target is
## read from the tab each time it is drawn, so it follows the row's layout.
func _slide_line(animate: bool) -> void:
	_accent = MenuSections.accent(_open_id) if _open_id != "" else UiKit.PINK
	var target := _tab_span()
	var want_alpha := 1.0 if target.y > 0.0 else 0.0
	_from = _line if _line_alpha > 0.0 else target
	if _line_tween and _line_tween.is_valid():
		_line_tween.kill()
	if not animate or Settings.reduce_motion():
		_slide = 1.0
		_line_alpha = want_alpha
		queue_redraw()
		return
	_slide = 0.0
	_line_tween = create_tween().set_parallel()
	_line_tween.tween_property(self, "_slide", 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_line_tween.tween_property(self, "_line_alpha", want_alpha, 0.16)


## The open tab's span in the bar (x, width); zero width when it has none.
func _tab_span() -> Vector2:
	var b := _tabs.button(StringName(_open_id)) if _open_id != "" else null
	if b == null or not b.is_visible_in_tree() or b.size.x <= 0.0:
		return Vector2.ZERO
	var x := b.get_global_rect().position.x - get_global_rect().position.x
	return Vector2(x + 14.0, b.size.x - 28.0)


## Shows the Q / E keys, then the name, only where they fit beside
## everything else in the row.
func _fit_row() -> void:
	var sep := float(_row.get_theme_constant("separation"))
	# The bar's width, not the row's: a row too full grows past the bar.
	var room := size.x + _row.offset_right - _row.offset_left + sep
	for c: Control in _row.get_children():
		if c != _wordmark and not (c is NavHint) and c.visible:
			room -= c.get_combined_minimum_size().x + sep
	var keys := 0.0
	for h in _hints:
		keys += h.get_combined_minimum_size().x + sep
	var show_keys := room >= keys
	for h in _hints:
		h.visible = show_keys
	if show_keys:
		room -= keys
	_wordmark.visible = _wants_wordmark and room >= _wordmark.get_combined_minimum_size().x + sep


## Down from any of the bar's buttons lands on `target` (the open page's
## first control), not on whichever button happens to sit lowest.
func set_down_target(target: Control) -> void:
	var todo: Array[Node] = [_row]
	while not todo.is_empty():
		var node: Node = todo.pop_back()
		todo.append_array(node.get_children())
		var c := node as Control
		if c and c.focus_mode == Control.FOCUS_ALL:
			c.focus_neighbor_bottom = c.get_path_to(target) if target else NodePath()


## The ids of the tabs, left to right.
func tab_ids() -> Array[StringName]:
	return _tabs.ids()


## Level, title and XP bar; opens the Career page.
func _player_strip() -> Control:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("focus", KitTex.box(&"focus_ring"))
	b.tooltip_text = "Your level and career"
	b.custom_minimum_size = Vector2(250, 60)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		UiSound.click()
		player_pressed.emit())
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", UiKit.GAP_S)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	row.add_child(UiKit.level_badge(60.0))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_title = UiKit.label("", 24, UiKit.CREAM, true)
	_title.clip_text = true
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_title)
	_xp = UiKit.progress(0.0, 12.0, UiKit.AMBER)
	_xp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_xp)
	return b


func _ready() -> void:
	Cosmetics.equipped_changed.connect(func(_slot: StringName, _weapon: StringName): refresh())
	Progression.xp_changed.connect(func(_xp_now: int): refresh())
	resized.connect(queue_redraw)
	resized.connect(_fit_row, CONNECT_DEFERRED)
	_row.minimum_size_changed.connect(_fit_row, CONNECT_DEFERRED)
	for h in _hints:
		h.minimum_size_changed.connect(_fit_row, CONNECT_DEFERRED)
	_tabs.sort_children.connect(queue_redraw)
	_row.sort_children.connect(queue_redraw)
	refresh()


## Re-reads the player's title and XP.
func refresh() -> void:
	var title := Cosmetics.equipped_or_default(&"title")
	_title.text = (title.display_name if title else "Rookie").to_upper()
	_xp.value = Progression.level_progress()


func _draw() -> void:
	var h := size.y
	draw_rect(Rect2(0, 0, size.x, h - RAIL), Color(UiKit.INK, 0.92))
	# The strip's lower edge glows in the open section's accent.
	var glow := Color(_accent, 0.35)
	var none := Color(_accent, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, h - RAIL - 16.0), Vector2(size.x, h - RAIL - 16.0), Vector2(size.x, h - RAIL), Vector2(0, h - RAIL)]),
		PackedColorArray([none, none, glow, glow]))
	var target := _tab_span()
	if target.y > 0.0:
		_line = _from.lerp(target, _slide) if _from.y > 0.0 else target
	if _line_alpha > 0.0 and _line.y > 0.0:
		var line := Rect2(_line.x, h - RAIL - UNDERLINE - 1.0, _line.y, UNDERLINE)
		draw_rect(line.grow(2.0), Color(_accent, 0.3 * _line_alpha))
		draw_rect(line, Color(_accent, _line_alpha))
	draw_rect(Rect2(0, h - RAIL, size.x, RAIL), UiKit.METAL)
	draw_rect(Rect2(0, h - RAIL, size.x, 3), UiKit.METAL.lightened(0.35))
	draw_rect(Rect2(0, h - 3, size.x, 3), UiKit.METAL.darkened(0.45))
	draw_rect(Rect2(0, h, size.x, 6), Color(0, 0, 0, 0.3))
	var rivet := KitTex.tex(&"rivet")
	if rivet == null:
		return
	var count := maxi(2, int(size.x / 240.0))
	var rect := Rect2(0, h - RAIL - 3, 16, 16)
	for i in count + 1:
		rect.position.x = clampf(size.x * i / count - 8.0, 6.0, size.x - 22.0)
		draw_texture_rect(rivet, rect, false)
