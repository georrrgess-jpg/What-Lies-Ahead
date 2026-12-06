class_name MenuSettings
extends MenuPage
## The menu's Settings page: the options list (SettingsPanel, shared with the
## pause menu) on a signboard that scrolls, and the controls reference on a
## second board beside it. A tab per section of the list (Controls, Reticle,
## Audio, Comfort, Display) sits in the header row: picking one glides the
## list to that section, and scrolling the list lights the tab of the
## section in view. Changes apply at once and are saved on leaving.

var _panel: SettingsPanel
var _scroll: ScrollContainer
var _tabs: KitTabs
var _glide: Tween
## True while the list glides to a picked section (the tabs then stay put).
var _gliding := false


func uses_shell_header() -> bool:
	return true


func header_extra() -> Control:
	return _tabs


func _ready() -> void:
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UiKit.GAP_L)
	add_child(row)
	var board := UiKit.signboard()
	board.custom_minimum_size.x = 1060
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(board)
	_scroll = UiKit.scroll()
	board.add_child(_scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", UiKit.GAP_L)
	_scroll.add_child(margin)
	_panel = SettingsPanel.new()
	_panel.show_header = false
	_panel.show_controls = false
	_panel.closed.connect(func(): back.emit())
	margin.add_child(_panel)
	var side := UiKit.signboard()
	side.custom_minimum_size.x = 540
	side.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	side.add_child(SettingsPanel.controls_reference())
	row.add_child(side)
	_tabs = UiKit.tabs(24)
	_tabs.alignment = BoxContainer.ALIGNMENT_END
	_tabs.tab_changed.connect(_jump_to)
	if _panel.is_node_ready():
		_add_tabs()
	else:
		_panel.ready.connect(_add_tabs)
	_scroll.get_v_scroll_bar().value_changed.connect(_on_scrolled)
	visibility_changed.connect(_on_visibility_changed)


## A tab per section of the list, once the panel has built them.
func _add_tabs() -> void:
	for text: String in _panel.sections:
		_tabs.add_tab(StringName(text), text)
	if not _panel.sections.is_empty():
		_tabs.select(StringName(_panel.sections.keys()[0]))


func refresh() -> void:
	# Focus lands on the first option; keep the list at its top all the same.
	_scroll.set_deferred("scroll_vertical", 0)
	if not _panel.sections.is_empty():
		_tabs.select(StringName(_panel.sections.keys()[0]))


func first_focus() -> Control:
	return _panel.find_child("FirstFocus", true, false) as Control


## Glides the list so section `id`'s header is at the top.
func _jump_to(id: StringName) -> void:
	var head := _panel.sections.get(String(id)) as Control
	if head == null:
		return
	var to := clampf(head.position.y - UiKit.GAP_S, 0.0, _scroll.get_v_scroll_bar().max_value)
	if _glide and _glide.is_valid():
		_glide.kill()
	if Settings.reduce_motion() or not is_visible_in_tree():
		_scroll.scroll_vertical = int(to)
		return
	_gliding = true
	_glide = create_tween()
	_glide.tween_property(_scroll, "scroll_vertical", int(to), 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_glide.tween_callback(func(): _gliding = false)


## The list scrolled: the tab of the last section whose header has reached
## the top of the view lights (the last section's at the end of the list).
func _on_scrolled(value: float) -> void:
	if _gliding or _panel.sections.is_empty():
		return
	var keys := _panel.sections.keys()
	var lit: String = keys[0]
	var bar := _scroll.get_v_scroll_bar()
	if bar.max_value > bar.page and value >= bar.max_value - bar.page - 1.0:
		lit = keys[-1]
	else:
		for text: String in keys:
			if (_panel.sections[text] as Control).position.y <= value + UiKit.GAP_L * 2.0:
				lit = text
	if StringName(lit) != _tabs.current:
		_tabs.select(StringName(lit))


## Leaving the page by any route (BACK, a tab, Esc) saves the settings.
func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		Settings.save()
