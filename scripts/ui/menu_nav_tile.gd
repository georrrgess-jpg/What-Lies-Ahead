class_name MenuNavTile
extends Button
## A row of the home screen's navigation list (ENDLESS, ARSENAL, LOCKER, SHOP,
## PRIZES, CAREER, SETTINGS): the section's icon in a dark medallion, its name
## in sign lettering and, right-aligned, one line of what waits there
## ("95 new to try on", "1 capsule to open"; cut with an ellipsis when long,
## in full in the tooltip), with a pink count badge when something is new and
## a chevron at the end. The row is a dark glass strip; hover or keyboard
## focus lights it in the section's accent (MenuSections): the strip fills
## with a gradient from the left, an accent bar lights its left edge, the
## content slides right and the icon pops, so the list reads like a menu
## being run through.

const HEIGHT := 62.0
## The medallion behind the icon.
const MEDALLION := 50.0
const BADGE_FONT := 16
## Pixels the content slides right while the row is lit.
const SLIDE := 14.0
## Width of the accent bar on the left edge when lit.
const BAR := 6.0

## The page the row opens.
var page_id := ""
var accent := UiKit.CYAN
## 0 at rest, 1 lit (drawn by _draw, tweened).
var lit := 0.0:
	set(v):
		lit = v
		queue_redraw()
		if _icon_holder:
			_icon_holder.queue_redraw()
var _content: HBoxContainer
var _icon_holder: Control
var _title: Label
var _note: Label
var _badge: KitChip
var _chevron: Control
var _tween: Tween


static func make(id: String, title: String, icon: Control) -> MenuNavTile:
	var t := MenuNavTile.new()
	t.page_id = id
	t.name = "Nav_" + id
	t.accent = MenuSections.accent(id)
	t._build(title, icon)
	return t


func _build(title: String, icon: Control) -> void:
	custom_minimum_size = Vector2(0, HEIGHT)
	focus_mode = Control.FOCUS_ALL
	var empty := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, empty)
	add_theme_stylebox_override("focus", KitTex.box(&"focus_ring"))
	_content = HBoxContainer.new()
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.offset_left = UiKit.GAP_M
	_content.offset_right = -UiKit.GAP_M
	_content.add_theme_constant_override("separation", UiKit.GAP_M)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_icon_holder = Control.new()
	_icon_holder.custom_minimum_size = Vector2(MEDALLION, MEDALLION)
	_icon_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_holder.draw.connect(_draw_medallion)
	_content.add_child(_icon_holder)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(icon)
	_icon_holder.add_child(center)
	_title = UiKit.sign_label(title, 34)
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_title)
	_note = UiKit.label("", UiKit.SIZE_SMALL, UiKit.MUTED)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_note.clip_text = true
	_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_note)
	_badge = UiKit.chip("", UiKit.PINK, BADGE_FONT, false)
	_badge.visible = false
	_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_content.add_child(_badge)
	_chevron = Control.new()
	_chevron.modulate.a = 0.0
	_chevron.custom_minimum_size = Vector2(14, 24)
	_chevron.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chevron.draw.connect(func():
		_chevron.draw_polyline(PackedVector2Array([Vector2(2, 2), Vector2(12, 12), Vector2(2, 22)]), accent, 4.0, true))
	_content.add_child(_chevron)
	mouse_entered.connect(func():
		UiSound.hover()
		_light(true))
	mouse_exited.connect(func(): if not has_focus(): _light(false))
	focus_entered.connect(_light.bind(true))
	focus_exited.connect(func(): if not is_hovered(): _light(false))


## The line at the right of the row: cream when it is news, muted when not.
func set_note(text: String, news := false) -> void:
	_note.text = text
	tooltip_text = text
	_note.add_theme_color_override("font_color", UiKit.CREAM if news else UiKit.MUTED)


## A count badge before the chevron (hidden at 0).
func set_badge(count: int) -> void:
	_badge.visible = count > 0
	if count > 0:
		_badge.set_text(str(count) if count < 100 else "99+")
		_badge.set_color(UiKit.PINK)


## A word in the badge's place (ENDLESS's NEW MODE); "" hides it.
func set_flag(text: String, color := UiKit.PINK) -> void:
	_badge.visible = text != ""
	if text != "":
		_badge.set_text(text)
		_badge.set_color(color)


func _light(on: bool) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	var still := Settings.reduce_motion()
	var t := UiFx.FAST * 1.6
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "lit", 1.0 if on else 0.0, t)
	_tween.tween_property(_content, "offset_left", UiKit.GAP_M + (SLIDE if on and not still else 0.0), t) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_content, "offset_right", -UiKit.GAP_M + (SLIDE if on and not still else 0.0), t) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_chevron, "modulate:a", 1.0 if on else 0.0, t)
	_icon_holder.pivot_offset = _icon_holder.size * 0.5
	var k := 1.14 if on and not still else 1.0
	_tween.tween_property(_icon_holder, "scale", Vector2(k, k), t) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_title.add_theme_color_override("font_color", Color.WHITE if on else UiKit.CREAM)


func _pressed() -> void:
	UiSound.click()
	UiFx.squash(self, 1.0)


## The glass strip: dark at rest; lit, an accent gradient from the left and
## the accent bar on the edge; a hairline in the accent along the bottom.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(UiKit.INK, 0.62 + 0.2 * lit))
	if lit > 0.0:
		var w := size.x * 0.9
		var a := Color(accent, 0.45 * lit)
		var none := Color(accent, 0.0)
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, size.y), Vector2(0, size.y)]),
			PackedColorArray([a, none, none, a]))
		draw_rect(Rect2(0, 0, BAR * lit, size.y), accent)
	draw_rect(Rect2(0, size.y - 2.0, size.x, 2.0), Color(accent, 0.3 + 0.5 * lit))


func _draw_medallion() -> void:
	var c := _icon_holder.size * 0.5
	var rad := MEDALLION * 0.5
	_icon_holder.draw_circle(c, rad, Color(UiKit.INK, 0.95), true, -1.0, true)
	_icon_holder.draw_arc(c, rad - 1.5, 0.0, TAU, 40, Color(accent, 0.5 + 0.5 * lit), 3.0, true)
