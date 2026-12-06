class_name MenuHero
extends Control
## The home screen's showcase: the world PLAY opens, presented over that
## world itself (the shell shows it live behind the menu, see world_changed).
## Across the top, CONTINUE / START HERE / PLAY AGAIN (and NEW for a world of
## the newest region) and a pager (◀ WORLD 2 / 15 ▶) through the open worlds;
## the player's operator stands at the right (drag to turn); at the foot, by
## an accent bar in the world's colour, the world, the level's name in big
## arcade lettering, the world's tagline, its stars and the player's
## progress. Locked worlds are skipped; the arrow past the last open world
## names what opens the next. Changing world sweeps the text in from the side.

## The browsed world changed (by the pager or a refresh): its index and first level.
signal world_changed(index: int, level: LevelData)

const MIN_SIZE := Vector2(640, 360)
## The operator's share of the width, and its gap under the top row.
const OPERATOR_SHARE := 0.34
const OPERATOR_TOP := 64.0
## The level's name: its font size, shrunk to fit down to the floor.
const NAME_FONT := 100
const NAME_FONT_MIN := 56
## The accent bar beside the text.
const BAR := 8.0

## The world shown (its index in GameData.worlds()).
var world_index := -1
## Worlds at or after this sort order wear NEW (MenuHome sets it).
var new_from_sort := 1 << 30
var _caption: KitChip
var _new_chip: KitChip
var _counter: Label
var _prev: SignButton
var _next: SignButton
var _foot: HBoxContainer
var _bar: ColorRect
var _text: VBoxContainer
var _name: Label
var _world: Label
var _tagline: Label
var _stars: HBoxContainer
var _note: Label
var _operator: OperatorPreview
## Open world indices, in order.
var _open: Array[int] = []
var _swap: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = MIN_SIZE
	_operator = OperatorPreview.new()
	_operator.name = "Operator"
	_operator.turntable_speed = 0.0
	_operator.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	add_child(_operator)
	_build_head()
	_build_foot()
	resized.connect(_fit)


## CONTINUE (and NEW) and the pager across the top.
func _build_head() -> void:
	var head := HBoxContainer.new()
	head.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	head.add_theme_constant_override("separation", UiKit.GAP_S)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	_caption = UiKit.chip("CONTINUE", UiKit.PINK, 24)
	_caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_caption)
	_new_chip = UiKit.chip("NEW", UiKit.PINK, 22, false)
	_new_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_new_chip.visible = false
	head.add_child(_new_chip)
	head.add_child(UiKit.filler())
	var pager := HBoxContainer.new()
	pager.add_theme_constant_override("separation", UiKit.GAP_S)
	pager.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(pager)
	_prev = UiKit.icon_button(&"icon_arrow_left", "Previous world")
	_prev.name = "PrevWorld"
	_prev.pressed.connect(step.bind(-1))
	pager.add_child(_prev)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.INK, 0.8), Color.TRANSPARENT, 24, 0, 6))
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pager.add_child(plate)
	_counter = UiKit.label("", UiKit.SIZE_SMALL, UiKit.CREAM, true)
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_counter.custom_minimum_size.x = 150
	plate.add_child(_counter)
	_next = UiKit.icon_button(&"icon_arrow_right", "Next world")
	_next.name = "NextWorld"
	_next.pressed.connect(step.bind(1))
	pager.add_child(_next)


## The accent bar and, beside it, the world, the level's name, the tagline
## and the progress, along the foot left of the operator.
func _build_foot() -> void:
	_foot = HBoxContainer.new()
	_foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_foot.add_theme_constant_override("separation", UiKit.GAP_L)
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_foot)
	_bar = ColorRect.new()
	_bar.custom_minimum_size.x = BAR
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foot.add_child(_bar)
	_text = VBoxContainer.new()
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.add_theme_constant_override("separation", -6)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foot.add_child(_text)
	_world = _outlined(UiKit.label("", UiKit.SIZE_LABEL, UiKit.CREAM, true))
	_text.add_child(_world)
	_name = UiKit.arcade_label("", NAME_FONT)
	_name.clip_text = true
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_text.add_child(_name)
	_tagline = _outlined(UiKit.label("", UiKit.SIZE_BODY, UiKit.CREAM))
	_tagline.clip_text = true
	_tagline.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_text.add_child(_tagline)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", UiKit.GAP_S)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_child(UiKit.spacer(UiKit.GAP_S + 6.0))
	_text.add_child(line)
	_stars = WorldCard.star_row(0, 30.0)
	line.add_child(_stars)
	_note = _outlined(UiKit.label("", UiKit.SIZE_BODY, UiKit.CREAM, true))
	_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_note)


static func _outlined(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", Color(UiKit.INK, 0.92))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Re-reads the worlds: shows the player's next goal unless they browsed to
## another open world since the page was built.
func refresh() -> void:
	var worlds := GameData.worlds()
	_open.clear()
	for i in worlds.size():
		if GameData.is_world_unlocked(worlds[i]):
			_open.append(i)
	if _open.is_empty():
		return
	var goal := _goal_index()
	_show_world(world_index if world_index in _open else goal, false)


## Steps `by` open worlds along (the pager, or the shoulder of a pad).
func step(by: int) -> void:
	var at := _open.find(world_index)
	var to := clampi(at + by, 0, _open.size() - 1)
	if to == at:
		UiFx.deny(_next if by > 0 else _prev)
		return
	UiSound.select()
	_show_world(_open[to], true, signf(by))


## Shows open world `index` (the Nightmare Midway cards pick one).
func show_world(index: int) -> void:
	if index in _open and index != world_index:
		UiSound.select()
		_show_world(index, true, 1.0 if index > world_index else -1.0)


## The first open world not cleared yet; when all are, the one played last.
func _goal_index() -> int:
	var worlds := GameData.worlds()
	for i in _open:
		if not is_cleared(worlds[i]):
			return i
	var last := int(Profile.section("menu").get("world", 0))
	return last if last in _open else _open[_open.size() - 1]


## True when every level of `world` is cleared.
static func is_cleared(world: WorldData) -> bool:
	for l in world.levels:
		if not Profile.is_level_completed(l.id):
			return false
	return true


func _show_world(index: int, animate: bool, from_side := 1.0) -> void:
	var changed := index != world_index
	world_index = index
	var worlds := GameData.worlds()
	var world := worlds[index]
	var level: LevelData = world.levels[0] if not world.levels.is_empty() else null
	_caption.set_text(_caption_for(index))
	_caption.set_color(world.accent_color)
	_new_chip.visible = world.sort_order >= new_from_sort
	_bar.color = world.accent_color
	_counter.text = "WORLD %d / %d" % [index + 1, worlds.size()]
	_world.text = "WORLD %d  ·  %s" % [index + 1, world.display_name.to_upper()]
	_world.add_theme_color_override("font_color", world.accent_color.lerp(UiKit.CREAM, 0.45))
	_name.text = (level.display_name if level else world.display_name).to_upper()
	_tagline.text = world.tagline
	_tagline.visible = world.tagline != ""
	var count := WorldCard.world_stars(world)
	for i in _stars.get_child_count():
		(_stars.get_child(i) as TextureRect).texture = KitTex.tex(&"icon_star" if i < count else &"icon_star_empty")
	# No stars yet: the progress line says so on its own.
	_stars.visible = count > 0
	_note.text = MenuHome.goal_progress(level)
	_fit_pager()
	_fit_name()
	if animate and changed:
		_sweep_in(from_side)
	if changed:
		world_changed.emit(index, level)


## CONTINUE on the goal, START HERE before anything is cleared, PLAY AGAIN
## on a cleared world.
func _caption_for(index: int) -> String:
	var worlds := GameData.worlds()
	if is_cleared(worlds[index]):
		return "PLAY AGAIN"
	for i in _open:
		if is_cleared(worlds[i]):
			return "CONTINUE"
	return "START HERE"


## The arrows grey out at the ends; past the last open world the tooltip
## says what opens the next one.
func _fit_pager() -> void:
	var at := _open.find(world_index)
	_prev.disabled = at <= 0
	_next.disabled = at >= _open.size() - 1
	# An arrow that greys out under the keyboard hands focus to the other one.
	if _prev.disabled and _prev.has_focus() and not _next.disabled:
		_next.grab_focus()
	elif _next.disabled and _next.has_focus() and not _prev.disabled:
		_prev.grab_focus()
	var worlds := GameData.worlds()
	var after := world_index + 1
	if _next.disabled and after < worlds.size() and worlds[after].requirement:
		_next.tooltip_text = "World %d: %s" % [after + 1, worlds[after].requirement.describe()]
	else:
		_next.tooltip_text = "Next world"
	_prev.visible = _open.size() > 1
	_next.visible = _open.size() > 1 or after < worlds.size()


## The level's name keeps to one line left of the operator: its font
## shrinks to fit, down to NAME_FONT_MIN (then it ends in "…").
func _fit_name() -> void:
	var room := _text.size.x
	if room <= 0.0 or _name.text == "":
		return
	var font := _name.get_theme_font("font")
	var px := NAME_FONT
	while px > NAME_FONT_MIN and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room - 16.0:
		px -= 4
	_name.add_theme_font_size_override("font_size", px)


## The new world's text slides in from the side it came from and the name
## pulses; the operator turns to greet it.
func _sweep_in(side: float) -> void:
	if _swap and _swap.is_valid():
		_swap.kill()
	if Settings.reduce_motion():
		return
	_text.modulate.a = 0.0
	_swap = create_tween().set_parallel()
	_swap.tween_property(_text, "modulate:a", 1.0, 0.22)
	_swap.tween_property(_foot, "position:x", 0.0, 0.32).from(60.0 * side) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_bar.pivot_offset = Vector2(0.0, _bar.size.y)
	_swap.tween_property(_bar, "scale:y", 1.0, 0.3).from(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	UiFx.pulse(_name, 1.04)


## The operator takes the right share under the top row; the text keeps to
## its left.
func _fit() -> void:
	var op_w := roundf(size.x * OPERATOR_SHARE)
	_operator.offset_left = -op_w
	_operator.offset_right = 0.0
	_operator.offset_top = OPERATOR_TOP
	_operator.offset_bottom = 0.0
	_foot.offset_right = -op_w * 0.85
	_fit_name.call_deferred()


## The arrows of the pager (for focus wiring).
func pager_buttons() -> Array[Control]:
	return [_prev, _next]
