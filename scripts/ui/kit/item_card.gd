class_name ItemCard
extends Button
## Item card: a picture over a name, for weapons, cosmetics and shop offers.
## It is a toggle button: put the cards of one grid in a ButtonGroup and the
## selected one wears the cyan outline. Hover and keyboard focus lift it.
##
##   var card := UiKit.item_card("ION CARBINE")
##   card.button_group = group
##   card.set_image(thumbnail)
##   card.set_locked("Lv 5")            # padlock and requirement, picture dimmed
##   card.set_price(450)                # or: Spark icon and a price
##   card.set_tag("EQUIPPED")           # tag, in the row reserved over the picture
##   card.set_new(true)                 # NEW mark, at the right of that row
##   card.set_rarity(rarity_colour)     # coloured line under the picture
##   card.set_glow(rarity_colour)       # soft glow around the card on hover, focus and when selected
##   card.set_marks(3)                  # three of five marks along the card's foot
##   card.set_skeleton(true)            # placeholder until the card is filled
##   card.pressed.connect(_select.bind(item))
##
## The tag and the NEW mark sit in a row of their own (TAG_ROW) at the kit's
## text floor, so they never cover the picture and never shrink. Hover is
## KitHover's; nothing the card draws outside itself (glow, focus ring) is
## laid out, so a grid of cards stays put.

const LOCKED_TINT := Color(0.34, 0.31, 0.46)
## Title font size, and the smallest it shrinks to so a long word still fits.
const TITLE_SIZE := 24
const TITLE_MIN_SIZE := 14
## A name shrinks to fit two lines down to this size; past it, a third line
## reads better than tiny letters.
const TITLE_TWO_LINE_MIN := 18
## Line spacing at TITLE_SIZE (tight, as the titles are capitals); it scales
## with the font size so smaller titles do not overlap.
const TITLE_LINE_SPACING := -8.0
## Space the card keeps free on each side of its contents (the column's inset).
const INSET := 10.0
## The line under the name shrinks to at most this fraction of its size to fit a narrow card.
## The inset, and the card width under which it is used, for the narrow Arsenal cards.
const NARROW_INSET := 5.0
const NARROW_WIDTH := 120.0
const STATUS_MIN_SCALE := 0.5
## Past this much shrinking the padlock goes, so the text can stay bigger.
const STATUS_ICON_SCALE := 0.8
## The row reserved over the picture for the tag (left) and the NEW mark
## (right): its height, and where it starts below the card's top edge.
const TAG_ROW := 28.0
const TAG_TOP := 6.0
## Lettering of the tag and the NEW mark (the kit's text floor), and the
## padding beside it.
const TAG_FONT := UiKit.SIZE_SMALL
const TAG_PAD := 8.0
## Space between the tag and the NEW mark; when both do not fit at TAG_FONT
## the tag keeps its words and NEW becomes a dot of this radius.
const TAG_GAP := 6.0
const NEW_DOT := 7.0
## How far the glow of set_glow() reaches outside the card, and the scale of
## a hovered or focused card.
const GLOW_SIZE := 18
const LIFT := 1.035
## Height of the row of marks (set_marks) along the card's foot.
const MARK_ROW := 20.0
## How much of its contents a disabled card keeps.
const DISABLED_ALPHA := 0.42

## Paints one mark of set_marks(): mark_painter.call(canvas, centre, radius,
## earned). Unset, a mark is a small diamond; a lane with its own glyph (the
## Ascension star) sets this once.
static var mark_painter := Callable()
static var _glow_box: StyleBoxFlat

## Whether this card is the selected one of its group.
var selected: bool:
	get:
		return button_pressed
	set(v):
		if v and button_group:
			for other in button_group.get_buttons():
				other.set_pressed_no_signal(false)
				if other is ItemCard and other != self:
					(other as ItemCard)._refresh_glow()
		set_pressed_no_signal(v)
		_refresh_glow()
var _picture: TextureRect
var _holder: Control
## Title font size before shrinking to fit (cards may set a smaller one).
var title_size := TITLE_SIZE:
	set(value):
		title_size = value
		if _title:
			_fit_title()
var _col: VBoxContainer
var _title: Label
var _status: HBoxContainer
var _tag: KitChip
var _new: KitChip
var _rarity: ColorRect
## The rarity art behind a cosmetic's picture (set_item_rarity()).
var _frame: RarityFrame
## The band of a cosmetic thumbnail that fills the art area (fill_with_thumbnail()).
var _thumb_band := Vector2.ONE
var _inset := INSET
## The reserved row of the tag and the NEW mark.
var _tags: Control
var _tag_text := ""
var _new_on := false
## NEW is drawn as a dot (the tag left it no room for the word).
var _new_dot := false
var _glow_layer: Control
var _glow_color := Color.TRANSPARENT
## Strength of the glow, 0-1 (tweened).
var _glow := 0.0:
	set(v):
		_glow = v
		if _glow_layer:
			_glow_layer.queue_redraw()
var _glow_tween: Tween
var _marks: Control
var _mark_count := 0
var _mark_total := 0
var _skeleton: Control
## Where the placeholder's band of light is, 0-1.
var _shimmer := 0.0:
	set(v):
		_shimmer = v
		if _skeleton:
			_skeleton.queue_redraw()


static func make(title: String, card_size := Vector2(220, 250)) -> ItemCard:
	var c := ItemCard.new()
	c.custom_minimum_size = card_size
	c._build(title)
	return c


func _build(title: String) -> void:
	toggle_mode = true
	focus_mode = Control.FOCUS_ALL
	add_theme_stylebox_override("normal", KitTex.box(&"card"))
	add_theme_stylebox_override("hover", KitTex.box(&"card_hover"))
	add_theme_stylebox_override("pressed", KitTex.box(&"card_selected"))
	add_theme_stylebox_override("hover_pressed", KitTex.box(&"card_selected"))
	add_theme_stylebox_override("disabled", KitTex.box(&"card"))
	add_theme_stylebox_override("focus", KitTex.box(&"focus_ring"))
	_col = VBoxContainer.new()
	var col := _col
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(INSET))
	col.offset_top = TAG_TOP
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	_tags = Control.new()
	_tags.custom_minimum_size.y = TAG_ROW
	_tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tags.resized.connect(_fit_tags)
	_tags.draw.connect(_draw_tags)
	col.add_child(_tags)
	_holder = Control.new()
	_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_holder)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(_picture)
	_rarity = ColorRect.new()
	_rarity.custom_minimum_size = Vector2(0, 4)
	_rarity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rarity.visible = false
	col.add_child(_rarity)
	_title = UiKit.label(title, TITLE_SIZE, UiKit.CREAM, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Wrap between words only; a word too wide for the card shrinks the text
	# instead of breaking ("SHUTTERBU / G").
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD
	_title.resized.connect(_fit_title)
	resized.connect(_on_resized)
	_title.max_lines_visible = 2
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_title)
	_status = HBoxContainer.new()
	_status.alignment = BoxContainer.ALIGNMENT_CENTER
	_status.add_theme_constant_override("separation", 6)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.visible = false
	col.add_child(_status)
	KitHover.attach(self, LIFT, true, _on_lift)
	toggled.connect(_refresh_glow.unbind(1))
	pressed.connect(UiSound.select)


## A disabled card (sold out, not for this slot) reads as switched off: its
## contents fade. Button redraws when `disabled` changes, so this follows it.
func _draw() -> void:
	if _skeleton:
		return
	var want := DISABLED_ALPHA if disabled else 1.0
	if not is_equal_approx(_col.modulate.a, want):
		_col.modulate.a = want


func set_title(text: String) -> void:
	_title.text = text
	_fit_title()


## Picks the title size so that every word fits the card's width (a name
## never breaks inside a word or spills past the card's edges) and nothing
## is cut off: the biggest size at which the name takes two lines, down to
## TITLE_TWO_LINE_MIN; below that, the biggest at which it takes three.
func _fit_title() -> void:
	# A little slack for the outline, which draws outside the glyphs.
	var width := _title.size.x - 6.0
	if width <= 0.0:
		return
	var font := _title.get_theme_font(&"font")
	var words := _title.text.split(" ", false)
	var font_size := title_size
	var lines := _line_count(font, words, font_size, width)
	var two_line_min := mini(TITLE_TWO_LINE_MIN, title_size)
	while lines > 2 and font_size > two_line_min:
		font_size -= 1
		lines = _line_count(font, words, font_size, width)
	if lines > 2:
		font_size = title_size
		lines = _line_count(font, words, font_size, width)
		while lines > 3 and font_size > TITLE_MIN_SIZE:
			font_size -= 1
			lines = _line_count(font, words, font_size, width)
	var spacing := roundi(TITLE_LINE_SPACING * font_size / TITLE_SIZE)
	if _title.get_theme_font_size(&"font_size") != font_size:
		_title.add_theme_font_size_override(&"font_size", font_size)
	if _title.get_theme_constant(&"line_spacing") != spacing:
		_title.add_theme_constant_override(&"line_spacing", spacing)
	_title.max_lines_visible = clampi(lines, 2, 3)


## How many lines `words` wrap to at `font_size` in `width` (wrapping only
## between words), or 99 when one word alone is wider than `width`.
static func _line_count(font: Font, words: PackedStringArray, font_size: int, width: float) -> int:
	if words.is_empty():
		return 1
	var space := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var lines := 1
	var line_w := -space
	for word in words:
		var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if w > width:
			return 99
		if line_w + space + w > width:
			lines += 1
			line_w = w
		else:
			line_w += space + w
	return lines


## The picture (a thumbnail texture; a ViewportTexture works).
func set_image(texture: Texture2D) -> void:
	_picture.texture = texture


## Puts any Control in the picture area instead of a texture.
func set_preview(node: Control) -> void:
	_picture.visible = false
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(node)


## A plain line under the name ("Carbine", "Owned"). "" hides it.
func set_status(text: String, color := UiKit.MUTED) -> void:
	_clear_status()
	_holder.modulate = Color.WHITE
	if text != "":
		_status.add_child(UiKit.label(text, 20, color))
		_status.visible = true
		_fit_status()


## Padlock and a short requirement ("Lv 5") under the name; dims the picture.
func set_locked(requirement: String) -> void:
	_clear_status()
	_holder.modulate = LOCKED_TINT
	_status.add_child(UiKit.icon(&"icon_lock", 26.0))
	_status.add_child(UiKit.label(requirement, 22, UiKit.AMBER, true))
	_status.visible = true
	_fit_status()


## Spark icon and a price under the name; red when the player cannot pay.
func set_price(amount: int, affordable := true) -> void:
	_clear_status()
	_holder.modulate = Color.WHITE
	_status.add_child(UiKit.price_tag(amount, 22, affordable))
	_status.visible = true
	_fit_status()


## The tag at the left of the reserved row ("EQUIPPED", "1ST"). "" hides it.
## A tag wider than the card closes its wide gaps, then ends in "…"; it is
## never made smaller.
func set_tag(text: String, color := UiKit.CYAN) -> void:
	if _tag == null:
		_tag = KitChip.make("", color, TAG_FONT, false)
		_tag.set_padding(TAG_PAD)
		_tags.add_child(_tag)
	_tag_text = text
	_tag.visible = text != ""
	_tag.set_color(color)
	_fit_tags()


## The NEW mark at the right of the reserved row.
func set_new(is_new: bool) -> void:
	_new_on = is_new
	if _new == null:
		if not is_new:
			return
		_new = KitChip.make("NEW", UiKit.PINK, TAG_FONT, false)
		_new.set_padding(TAG_PAD)
		_tags.add_child(_new)
	_fit_tags()


## Whether the card keeps the tag row's height while it shows no tag and no
## NEW mark (the default, so the pictures of a grid line up). A grid whose
## cards never carry either gives the room back to the picture with false.
func set_tag_row(reserved: bool) -> void:
	_tags.set_meta(&"reserved", reserved)
	_fit_tags()


## Places the tag and the NEW mark in their row. Both keep TAG_FONT: when
## they do not fit side by side the tag keeps its words and NEW becomes a
## dot; a tag wider than the row is cut with "…".
func _fit_tags() -> void:
	var tagged := _tag != null and _tag.visible
	_tags.visible = tagged or _new_on or bool(_tags.get_meta(&"reserved", true))
	var room := _tags.size.x
	if room <= 0.0:
		return
	var new_w := 0.0
	_new_dot = false
	if _new:
		_new.visible = _new_on
		if _new_on:
			_new.reset_size()
			new_w = _new.size.x
	if tagged:
		_tag.set_max_width(0.0)
		_tag.set_text(_tag_text)
		_tag.reset_size()
		if new_w > 0.0 and _tag.size.x + TAG_GAP + new_w > room:
			_new.visible = false
			_new_dot = true
			new_w = NEW_DOT * 2.0
		var tag_room := room - (new_w + TAG_GAP if new_w > 0.0 else 0.0)
		if _tag.size.x > tag_room:
			# "NEXT  ·  LV 100" reads the same as "NEXT · LV 100".
			_tag.set_text(" ".join(_tag_text.split(" ", false)))
			_tag.reset_size()
		_tag.set_max_width(tag_room)
		_tag.reset_size()
		_tag.position = Vector2.ZERO
	if _new and _new.visible:
		_new.position = Vector2(room - new_w, 0.0)
	_tags.queue_redraw()


func _draw_tags() -> void:
	if not _new_dot:
		return
	var at := Vector2(_tags.size.x - NEW_DOT - 2.0, TAG_ROW * 0.5 - 2.0)
	_tags.draw_circle(at, NEW_DOT + 2.0, Color(UiKit.INK, 0.9))
	_tags.draw_circle(at, NEW_DOT, UiKit.PINK)
	_tags.draw_circle(at - Vector2(2.0, 2.5), 2.0, Color(1, 1, 1, 0.7))


## Coloured line under the picture. Color.TRANSPARENT hides it.
func set_rarity(color: Color) -> void:
	_rarity.visible = color.a > 0.0
	_rarity.color = color


## A cosmetic's rarity on the card: the rarity art behind the picture
## (RarityFrame: backdrop, motif, edge, aura, gem and pips), a thin divider in
## the rarity colour under the picture, and for a Mythic item the animated
## red-gold flow (MythicFx) on the divider and the title.
func set_item_rarity(item: CosmeticItem) -> void:
	set_rarity(Color(CosmeticItem.rarity_color(item.rarity), 0.7))
	MythicFx.dress(_rarity, item)
	MythicFx.dress(_title, item)
	_rarity.custom_minimum_size.y = 3 if MythicFx.is_mythic(item) else 2
	set_rarity_frame(item)


## Only the rarity art behind the picture (RarityFrame), for `item`'s rarity.
func set_rarity_frame(item: CosmeticItem) -> void:
	if _frame == null:
		_frame = RarityFrame.attach(self)
		_holder.item_rect_changed.connect(_place_frame_art)
		_col.item_rect_changed.connect(_place_frame_art)
	_frame.show_rarity(item)
	_place_frame_art()


## A cosmetic thumbnail (CosmeticThumbs frames the item in `band`, a wide
## band across the middle of a square picture) is scaled so that the band
## fills the art area, and cropped to it, instead of fitting the whole square.
func fill_with_thumbnail(band: Vector2) -> void:
	_thumb_band = band
	_holder.clip_contents = true
	if not _holder.resized.is_connected(_fit_thumbnail):
		_holder.resized.connect(_fit_thumbnail)
	_fit_thumbnail()


func _fit_thumbnail() -> void:
	var art := _holder.size
	if art.x <= 0.0 or art.y <= 0.0:
		return
	var side := minf(art.x / _thumb_band.x, art.y / _thumb_band.y)
	_picture.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_picture.size = Vector2(side, side)
	_picture.position = (art - _picture.size) * 0.5


## Tells the rarity frame where the picture is (its glow and gem follow it).
func _place_frame_art() -> void:
	_frame.art_rect = Rect2(_col.position + _holder.position, _holder.size)


## Cards narrower than NARROW_WIDTH trim the column's inset so names and the
## line under them get the room.
func _on_resized() -> void:
	_inset = NARROW_INSET if size.x < NARROW_WIDTH else INSET
	_col.offset_left = _inset
	_col.offset_right = -_inset
	_fit_status()


## Shrinks the line under the name (text and icons together) until it fits
## inside the card, so "Wave 10" on a narrow card never runs off its edge.
func _fit_status() -> void:
	if not _status.visible or size.x <= 0.0:
		return
	var room := size.x - 2.0 * _inset
	var icons := _status.get_children().filter(func(c: Node) -> bool: return c is TextureRect)
	for icon: Control in icons:
		icon.visible = true
	var factor := _shrink_status(room, STATUS_ICON_SCALE)
	if factor < STATUS_ICON_SCALE:
		# Too narrow for the padlock and a readable line: keep the line.
		for icon: Control in icons:
			icon.visible = false
		_shrink_status(room, STATUS_MIN_SCALE)


## Scales the line down in steps until it fits `room` or reaches `floor_scale`;
## returns the scale it ended on.
func _shrink_status(room: float, floor_scale: float) -> float:
	var factor := 1.0
	_scale_status(factor)
	while _status.get_combined_minimum_size().x > room and factor > floor_scale:
		factor -= 0.05
		_scale_status(factor)
	return factor


func _scale_status(factor: float) -> void:
	for node in _status.find_children("*", "", true, false):
		if node is Label:
			if not node.has_meta(&"base_size"):
				node.set_meta(&"base_size", node.get_theme_font_size(&"font_size"))
			node.add_theme_font_size_override(&"font_size", roundi(node.get_meta(&"base_size") * factor))
		elif node is TextureRect:
			if not node.has_meta(&"base_size"):
				node.set_meta(&"base_size", node.custom_minimum_size)
			node.custom_minimum_size = (node.get_meta(&"base_size") as Vector2) * factor


func _clear_status() -> void:
	for c in _status.get_children():
		_status.remove_child(c)
		c.queue_free()
	_status.visible = false


## KitHover lifted or dropped the card. A lifted card wears the face the
## pointer gives it (so pad focus looks like a hover), and the glow follows.
func _on_lift(lifted: bool) -> void:
	if lifted:
		if not has_meta(&"rest_face"):
			set_meta(&"rest_face", get_theme_stylebox(&"normal"))
		add_theme_stylebox_override(&"normal", KitTex.box(&"card_hover"))
	elif has_meta(&"rest_face"):
		add_theme_stylebox_override(&"normal", get_meta(&"rest_face"))
		remove_meta(&"rest_face")
	_refresh_glow()


# --- glow, marks, placeholder ---------------------------------------------------------

## A soft glow in `color` around the card while it is hovered, focused or
## selected (a rarity colour, an accent). Color.TRANSPARENT removes it. It is
## drawn behind the card and outside its rectangle, so it moves no layout.
func set_glow(color: Color) -> void:
	_glow_color = color
	if _glow_layer == null:
		if color.a <= 0.0:
			return
		_glow_layer = Control.new()
		_glow_layer.show_behind_parent = true
		_glow_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glow_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_glow_layer.draw.connect(_draw_glow)
		add_child(_glow_layer)
		move_child(_glow_layer, 0)
	_refresh_glow(false)


## Tweens the glow to what the card's state asks for: full while lifted,
## softer while selected, none otherwise.
func _refresh_glow(animate := true) -> void:
	if _glow_layer == null:
		return
	var want := 0.0
	if _glow_color.a > 0.0 and not disabled:
		want = 1.0 if KitHover.is_lifted(self) else (0.6 if button_pressed else 0.0)
	if _glow_tween:
		_glow_tween.kill()
	if not animate or not is_inside_tree():
		_glow = want
		return
	_glow_tween = create_tween()
	_glow_tween.tween_property(self, "_glow", want, UiFx.FAST if want > _glow else UiFx.FAST * 2.0)


func _draw_glow() -> void:
	if _glow <= 0.01:
		return
	if _glow_box == null:
		_glow_box = StyleBoxFlat.new()
		_glow_box.draw_center = false
		_glow_box.set_corner_radius_all(14)
		_glow_box.shadow_size = GLOW_SIZE
		_glow_box.anti_aliasing = true
	_glow_box.shadow_color = Color(_glow_color, 0.62 * _glow * _glow_color.a)
	_glow_layer.draw_style_box(_glow_box, Rect2(Vector2.ZERO, size).grow(-2.0))


## A row of `total` marks along the card's foot, `count` of them earned
## (stars of an ascended weapon, steps of a set). total 0 removes the row.
func set_marks(count: int, total := 5) -> void:
	_mark_count = count
	_mark_total = total
	if _marks == null:
		if total <= 0:
			return
		_marks = Control.new()
		_marks.custom_minimum_size.y = MARK_ROW
		_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marks.draw.connect(_draw_marks)
		_col.add_child(_marks)
	_marks.visible = total > 0
	_marks.queue_redraw()


func _draw_marks() -> void:
	var radius := MARK_ROW * 0.36
	var step := minf(radius * 2.9, _marks.size.x / maxf(1.0, _mark_total))
	var x := (_marks.size.x - step * (_mark_total - 1)) * 0.5
	for i in _mark_total:
		var at := Vector2(x + step * i, MARK_ROW * 0.5)
		if mark_painter.is_valid():
			mark_painter.call(_marks, at, radius, i < _mark_count)
		else:
			_draw_mark(_marks, at, radius, i < _mark_count)


## The default mark: a small diamond, amber when earned, a dark socket when not.
static func _draw_mark(canvas: CanvasItem, at: Vector2, radius: float, earned: bool) -> void:
	var outer := PackedVector2Array([at + Vector2(0, -radius - 1.5), at + Vector2(radius + 1.5, 0), at + Vector2(0, radius + 1.5), at + Vector2(-radius - 1.5, 0)])
	canvas.draw_colored_polygon(outer, Color("1a0b22"))
	var inner := PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius, 0), at + Vector2(0, radius), at + Vector2(-radius, 0)])
	canvas.draw_colored_polygon(inner, UiKit.AMBER if earned else Color("3a2d6b"))
	if earned:
		canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius, 0), at + Vector2(-radius, 0)]), Color(1, 1, 1, 0.28))


## Shows the card as a placeholder (blocks where the picture, the name and
## the line under it will be, with a band of light passing over them) until
## it is filled: set_skeleton(true) when the card is made, false once its
## picture and texts are set. Under Reduce motion the blocks stay still.
func set_skeleton(on: bool) -> void:
	if on == (_skeleton != null):
		return
	if not on:
		_skeleton.queue_free()
		_skeleton = null
		if is_inside_tree() and not UiFx.calm():
			UiFx.fade_in(_col, 0.15)
		else:
			_col.modulate.a = 1.0
		return
	_col.modulate.a = 0.0
	_skeleton = Control.new()
	_skeleton.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skeleton.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_skeleton.draw.connect(_draw_skeleton)
	add_child(_skeleton)
	_shimmer = 0.3
	if not UiFx.calm():
		var tw := _skeleton.create_tween().set_loops()
		tw.tween_property(self, "_shimmer", 1.0, 1.1).from(0.0)
		tw.tween_interval(0.25)


func _draw_skeleton() -> void:
	var w := size.x
	var h := size.y
	var art := Rect2(INSET, TAG_TOP + TAG_ROW, w - 2.0 * INSET, h * 0.5)
	var name_bar := Rect2(w * 0.16, art.end.y + 16.0, w * 0.68, 16.0)
	var line_bar := Rect2(w * 0.3, name_bar.end.y + 12.0, w * 0.4, 12.0)
	var band := lerpf(-0.35, 1.35, _shimmer) * w
	for block: Rect2 in [art, name_bar, line_bar]:
		var box := UiKit.box(Color("362a6b"), Color.TRANSPARENT, 8 if block == art else int(block.size.y * 0.5), 0, 0)
		_skeleton.draw_style_box(box, block)
		# The band of light, cut to the block.
		var x0 := clampf(band - w * 0.18, block.position.x, block.end.x)
		var x1 := clampf(band + w * 0.18, block.position.x, block.end.x)
		var mid := clampf(band, x0, x1)
		var lit := Color(0.78, 0.7, 1.0, 0.24)
		var none := Color(0.72, 0.64, 1.0, 0.0)
		var y0 := block.position.y + 1.0
		var y1 := block.end.y - 1.0
		if mid - x0 > 1.0:
			_skeleton.draw_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(mid, y0), Vector2(mid, y1), Vector2(x0, y1)]), PackedColorArray([none, lit, lit, none]))
		if x1 - mid > 1.0:
			_skeleton.draw_polygon(PackedVector2Array([Vector2(mid, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(mid, y1)]), PackedColorArray([lit, none, none, lit]))
