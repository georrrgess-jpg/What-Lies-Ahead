class_name MenuFeatureStrip
extends VBoxContainer
## The home screen's spotlight on the newest region, the Nightmare Midway:
## a NEW chip, the region's name and how far the player is into it, then a
## card per world of the region (its key art, name, and stars or the padlock
## and what opens it). An open world's card shows it in the hero; a locked
## one opens the Play page on it, where its lock and requirement are shown.
## The card of the world the hero shows is lit in that world's accent.
## The region is every world at or after FROM_SORT (worlds added later join
## it by their sort order, no list to edit).

## A card was pressed: the world's index in GameData.worlds() and whether it is open.
signal picked(index: int, open: bool)

## The region's name and its pitch.
const TITLE := "THE NIGHTMARE MIDWAY"
const PITCH := "The hardest worlds yet"
## Worlds with this sort order or later belong to the region.
const FROM_SORT := 160
## Cards in the row (the region's first worlds; empty slots keep the size).
const CARDS := 5
const CARD_MIN := Vector2(176, 124)

var _status: Label
var _row: HBoxContainer
var _cards: Array[Button] = []
## World index of each card, in order.
var _indices: Array[int] = []
var _lit := -1


## The indices (in GameData.worlds()) of the region's worlds, in order.
static func region() -> Array[int]:
	var out: Array[int] = []
	var worlds := GameData.worlds()
	for i in worlds.size():
		if worlds[i].sort_order >= FROM_SORT:
			out.append(i)
	return out


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", UiKit.GAP_S)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UiKit.GAP_M)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	var chip := UiKit.chip("NEW", UiKit.PINK, 20, false)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(chip)
	var title := UiKit.sign_label(TITLE, 30)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	var pitch := UiKit.label(PITCH, UiKit.SIZE_SMALL, UiKit.MUTED)
	pitch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pitch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pitch.clip_text = true
	pitch.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(pitch)
	_status = UiKit.label("", UiKit.SIZE_SMALL, UiKit.AMBER, true)
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_status)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", UiKit.GAP_M)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)


## Rebuilds the cards from the worlds (new worlds, new locks and stars).
func refresh() -> void:
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	_cards.clear()
	_indices = region().slice(0, CARDS)
	var worlds := GameData.worlds()
	var cleared := 0
	var first_locked: WorldData = null
	for i in _indices:
		var world := worlds[i]
		var open := GameData.is_world_unlocked(world)
		if MenuHero.is_cleared(world):
			cleared += 1
		if not open and first_locked == null:
			first_locked = world
		var card := _card(i, world, open)
		_row.add_child(card)
		_cards.append(card)
	for k in CARDS - _indices.size():
		var gap := Control.new()
		gap.custom_minimum_size = CARD_MIN
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_row.add_child(gap)
	var all_locked := not _indices.is_empty() and first_locked == worlds[_indices[0]]
	if all_locked and first_locked.requirement:
		_status.text = first_locked.requirement.describe().to_upper() + " TO ENTER"
		_status.add_theme_color_override("font_color", UiKit.AMBER)
	else:
		_status.text = "%d / %d CLEARED" % [cleared, _indices.size()]
		_status.add_theme_color_override("font_color", UiKit.GREEN if cleared == _indices.size() else UiKit.CREAM)
	visible = not _indices.is_empty()
	light(_lit)


## Lights the card of world `index` (the one the hero shows); -1 none.
func light(index: int) -> void:
	_lit = index
	for k in _cards.size():
		_cards[k].set_meta(&"lit", _indices[k] == index)
		_cards[k].get_node("Frame").queue_redraw()


## The cards (for focus wiring).
func cards() -> Array[Button]:
	return _cards


func _card(index: int, world: WorldData, open: bool) -> Button:
	var b := Button.new()
	b.name = "Feature_" + String(world.id)
	b.custom_minimum_size = CARD_MIN
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	b.clip_contents = true
	var empty := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(state, empty)
	b.add_theme_stylebox_override("focus", KitTex.box(&"focus_ring"))
	b.tooltip_text = world.display_name + ("" if open else "\n" + (world.requirement.describe() if world.requirement else "Locked"))
	var art := TextureRect.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load(KeyArt.CARD_SHADER)
	m.set_shader_parameter("radius", 10.0)
	m.set_shader_parameter("shade", Color(UiKit.INK, 1.0))
	m.set_shader_parameter("shade_amount", 0.75 if open else 0.9)
	m.set_shader_parameter("saturation", 1.0 if open else 0.15)
	m.set_shader_parameter("stripes", 0.0 if open else 1.0)
	art.material = m
	art.resized.connect(func(): m.set_shader_parameter("rect_size", art.size))
	b.add_child(art)
	if not world.levels.is_empty():
		KeyArt.request(world.levels[0], func(t: Texture2D): art.texture = t)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 12
	col.offset_right = -10
	col.offset_top = 8
	col.offset_bottom = -8
	col.add_theme_constant_override("separation", -2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_END
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	if open:
		var stars := WorldCard.world_stars(world)
		top.add_child(WorldCard.star_row(stars, 22.0) if stars > 0 else UiKit.chip("OPEN", world.accent_color, 16, false))
	else:
		top.add_child(UiKit.icon(&"icon_lock", 28.0, UiKit.AMBER))
	col.add_child(UiKit.filler())
	var title := UiKit.label(world.display_name.to_upper(), 21, UiKit.CREAM, true)
	title.add_theme_color_override("font_outline_color", Color(UiKit.INK, 0.95))
	title.add_theme_constant_override("outline_size", 7)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title)
	var note := UiKit.label("", 18, UiKit.AMBER if not open else world.accent_color.lerp(UiKit.CREAM, 0.5))
	note.text = (world.requirement.describe() if world.requirement else "Locked") if not open else world.tagline
	note.add_theme_color_override("font_outline_color", Color(UiKit.INK, 0.95))
	note.add_theme_constant_override("outline_size", 6)
	note.clip_text = true
	note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(note)
	var frame := Control.new()
	frame.name = "Frame"
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(func():
		var on: bool = b.get_meta(&"lit", false) or b.is_hovered() or b.has_focus()
		var colour := world.accent_color if on else Color(world.accent_color, 0.35)
		frame.draw_rect(Rect2(Vector2(1.5, 1.5), frame.size - Vector2(3, 3)), colour, false, 3.0 if on else 2.0)
		if b.get_meta(&"lit", false):
			frame.draw_rect(Rect2(0, frame.size.y - 6.0, frame.size.x, 6.0), world.accent_color))
	b.add_child(frame)
	var sweep := func(on: bool) -> void:
		frame.queue_redraw()
		if on and not Settings.reduce_motion():
			var tw := b.create_tween()
			tw.tween_method(func(v: float): m.set_shader_parameter("sweep", v), 0.0, 1.0, 0.45)
			tw.tween_callback(func(): m.set_shader_parameter("sweep", -1.0))
	b.mouse_entered.connect(func():
		UiSound.hover()
		sweep.call(true))
	b.mouse_exited.connect(sweep.bind(false))
	b.focus_entered.connect(sweep.bind(true))
	b.focus_exited.connect(sweep.bind(false))
	b.pressed.connect(func():
		UiSound.click()
		picked.emit(index, open))
	return b
