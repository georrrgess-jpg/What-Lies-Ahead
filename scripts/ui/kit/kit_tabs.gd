class_name KitTabs
extends HBoxContainer
## A row of tabs: toggle sign buttons (purple, the selected one pink) that
## behave as one group. Left/right moves between them with the keyboard or a
## gamepad; step() lets a page bind shoulder buttons or Q/E.
##
##   var tabs := UiKit.tabs()
##   tabs.add_tab(&"mastery", "WEAPON MASTERY")
##   tabs.add_tab(&"challenges", "CHALLENGES", 3)   # with a count badge
##   tabs.tab_changed.connect(_show_tab)
##   tabs.select(&"mastery")

## The player picked another tab (not emitted by select() unless asked).
signal tab_changed(id: StringName)

## Lettering of a count badge (the kit's text floor), the padding beside its
## digits, and where the badge sits inside the tab's top right corner.
const BADGE_FONT := UiKit.SIZE_SMALL
const BADGE_PAD := 7.0
const BADGE_INSET := Vector2(6, 4)
## The least padding left of a badged tab's label, and the gap kept between
## the label and the badge.
const BADGE_MIN_LEFT := 8.0
const BADGE_GAP := 4.0
const _STATES: Array[StringName] = [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]

var current: StringName
var _group := ButtonGroup.new()
var _buttons := {}
var _order: Array[StringName] = []
var _font_size := 26
var _quiet := false


## `quiet` tabs are dark when off (for rows on a dark bar) instead of purple.
static func make(font_size := 26, quiet := false) -> KitTabs:
	var t := KitTabs.new()
	t._font_size = font_size
	t._quiet = quiet
	t.add_theme_constant_override("separation", UiKit.GAP_S)
	return t


## Adds a tab and returns its button. `badge` > 0 shows a small count on it.
func add_tab(id: StringName, text: String, badge := 0) -> SignButton:
	var b := SignButton.make_tab(text, _group, _font_size) if _quiet else SignButton.make_toggle(text, _group, _font_size)
	b.pressed.connect(_on_pressed.bind(id))
	add_child(b)
	_buttons[id] = b
	_order.append(id)
	set_badge(id, badge)
	if _order.size() == 1:
		current = id
		b.set_pressed_no_signal(true)
	return b


## The button of a tab (null if there is none).
func button(id: StringName) -> SignButton:
	return _buttons.get(id)


## Shows `count` in a gold badge on the tab (0 hides it). The badge is
## lettered at the kit's text floor; the tab's label moves over (and, for a
## long count on a narrow tab, the tab widens) so the two never overlap.
func set_badge(id: StringName, count: int) -> void:
	var b: SignButton = _buttons.get(id)
	if b == null:
		return
	var badge := b.get_node_or_null("Badge") as KitChip
	if count <= 0:
		if badge:
			badge.visible = false
			_reserve_badge_room(b, 0.0)
		return
	if badge == null:
		badge = KitChip.make("", UiKit.AMBER, BADGE_FONT, false)
		badge.set_padding(BADGE_PAD)
		badge.name = "Badge"
		b.add_child(badge)
		badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		# Inside the tab's top right corner, clear of the frame above the row
		# and of the neighbouring tab (it grows to the left as the count widens).
		badge.position += Vector2(-BADGE_INSET.x, BADGE_INSET.y)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.visible = true
	badge.set_text(str(count))
	# Measured from the font: a badge outside the tree has no size yet.
	_reserve_badge_room(b, UiKit.display_font().get_string_size(str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, BADGE_FONT).x + BADGE_PAD * 2.0)


## Makes room for a badge `badge_width` wide beside the tab's label: padding
## moves from the label's left side to its right (the tab keeps its width, so
## rows of tabs such as the Shop's still fit), and only what is still missing
## widens the tab. 0 gives the tab its own padding back.
func _reserve_badge_room(b: SignButton, badge_width: float) -> void:
	if not b.has_meta(&"badge_base"):
		if badge_width <= 0.0:
			return
		var base := {}
		for state in _STATES:
			var box := b.get_theme_stylebox(state)
			if box:
				base[state] = box.get_meta(&"kit_base", box)
		b.set_meta(&"badge_base", base)
	var boxes: Dictionary = b.get_meta(&"badge_base")
	var first: StyleBox = boxes[&"normal"]
	var need := maxf(0.0, badge_width + BADGE_INSET.x + BADGE_GAP - first.get_margin(SIDE_RIGHT)) if badge_width > 0.0 else 0.0
	var moved := clampf(need, 0.0, maxf(0.0, first.get_margin(SIDE_LEFT) - BADGE_MIN_LEFT))
	var key := Vector2(moved, need - moved)
	if b.get_meta(&"badge_room", Vector2.ZERO) == key:
		return
	b.set_meta(&"badge_room", key)
	for state: StringName in boxes:
		var box: StyleBox = boxes[state]
		if is_zero_approx(need):
			b.add_theme_stylebox_override(state, box)
			continue
		var wide := box.duplicate() as StyleBox
		wide.content_margin_left = box.get_margin(SIDE_LEFT) - moved
		wide.content_margin_right = box.get_margin(SIDE_RIGHT) + need
		# KitTex.fit_frames rebuilds a squeezed frame from this base.
		wide.set_meta(&"kit_base", wide)
		b.add_theme_stylebox_override(state, wide)
	KitTex.fit_frames(b)


## The tab ids, left to right.
func ids() -> Array[StringName]:
	return _order


## No tab selected (the screen shows something that is not one of the tabs).
func clear_selection() -> void:
	current = &""
	for id in _buttons:
		(_buttons[id] as SignButton).set_pressed_no_signal(false)


## Selects a tab. `emit` true also emits tab_changed.
func select(id: StringName, emit := false) -> void:
	var b: SignButton = _buttons.get(id)
	if b == null:
		return
	current = id
	for key in _buttons:
		(_buttons[key] as SignButton).set_pressed_no_signal(key == id)
	if emit:
		tab_changed.emit(id)


## Moves to the next (1) or previous (-1) tab, wrapping, and emits tab_changed.
func step(direction: int) -> void:
	if _order.is_empty():
		return
	var i := posmod(_order.find(current) + direction, _order.size())
	UiSound.tab()
	select(_order[i], true)


func _on_pressed(id: StringName) -> void:
	if id == current:
		return
	current = id
	tab_changed.emit(id)
