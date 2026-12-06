class_name PageTitle
extends HBoxContainer
## A page's title in the shell's header row: the section's icon in a round
## medallion ringed in its accent (MenuSections), a caption in the accent
## saying what the page is for, the title in sign lettering, and an accent
## rule under them. flash() is the page's entrance: the medallion pops, the
## rule draws across and the title catches a band of light. fold() gives
## room back to a crowded header row: first the caption goes, then the
## medallion.
##
##   var title := PageTitle.make("arsenal", "ARSENAL")
##   head.add_child(title)
##   title.flash()

const MEDALLION := 84.0
const ICON := 46.0
const TITLE_FONT := 52
const CAPTION_FONT := 20
## The caption is cut to at least this width (the title may be shorter).
const CAPTION_MIN := 260.0
const RULE := 4.0
## fold() levels: all shown; caption folded away; medallion folded too.
enum Fold { FULL, NO_CAPTION, TITLE_ONLY }

var accent := UiKit.CYAN
var _medallion: Control
var _text: VBoxContainer
var _caption: Label
var _title: Label
var _fold := Fold.FULL
var _has_caption := false
## How much of the rule is drawn (0-1).
var _rule := 1.0:
	set(v):
		_rule = v
		queue_redraw()
## A band of light across the medallion (-1 off, 0-1 across).
var _shine := -1.0:
	set(v):
		_shine = v
		_medallion.queue_redraw()


static func make(id: String, text: String) -> PageTitle:
	var t := PageTitle.new()
	t.name = "Title"
	t.accent = MenuSections.accent(id)
	t._build(MenuSections.icon(id, ICON), MenuSections.purpose(id).to_upper(), text, TITLE_FONT)
	return t


## A title for a screen outside the menu's sections (pause, results): its
## own icon, accent, caption and title size.
static func custom(icon: Control, accent_color: Color, caption: String, text: String, font_size := TITLE_FONT) -> PageTitle:
	var t := PageTitle.new()
	t.name = "Title"
	t.accent = accent_color
	t._build(icon, caption, text, font_size)
	# These screens have the room: the caption (a world's name) shows whole.
	t._caption.clip_text = false
	t._caption.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	return t


func _build(icon: Control, caption: String, text: String, font_size: int) -> void:
	add_theme_constant_override("separation", UiKit.GAP_M)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_medallion = Control.new()
	_medallion.custom_minimum_size = Vector2(MEDALLION, MEDALLION)
	_medallion.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_medallion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_medallion.draw.connect(_draw_medallion)
	add_child(_medallion)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(icon)
	_medallion.add_child(center)
	_text = VBoxContainer.new()
	_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_text.add_theme_constant_override("separation", -8)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_text)
	_caption = UiKit.label(caption, CAPTION_FONT, accent.lerp(UiKit.CREAM, 0.25), true)
	_caption.clip_text = true
	_caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_has_caption = caption != ""
	_caption.visible = _has_caption
	_text.add_child(_caption)
	_title = UiKit.sign_label(text, font_size)
	_text.add_child(_title)
	_text.add_child(UiKit.spacer(RULE + 6.0))
	_text.custom_minimum_size.x = CAPTION_MIN
	_text.resized.connect(queue_redraw)


## The title's width at fold level `level` (canvas pixels).
func width_at(level: Fold) -> float:
	var text := _title.get_combined_minimum_size().x
	if level == Fold.FULL and _has_caption:
		text = maxf(text, CAPTION_MIN)
	if level == Fold.TITLE_ONLY:
		return text
	return MEDALLION + get_theme_constant("separation") + text


## Folds the title to `level` (see Fold).
func fold(level: Fold) -> void:
	if level == _fold:
		return
	_fold = level
	_caption.visible = level == Fold.FULL and _has_caption
	_text.custom_minimum_size.x = CAPTION_MIN if level == Fold.FULL else 0.0
	_medallion.visible = level != Fold.TITLE_ONLY


## The page came up: the medallion pops, the rule draws across, a light
## band crosses the medallion.
func flash() -> void:
	if Settings.reduce_motion():
		return
	_medallion.pivot_offset = _medallion.size * 0.5
	_medallion.scale = Vector2(0.7, 0.7)
	var tw := create_tween().set_parallel()
	tw.tween_property(_medallion, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_rule", 1.0, 0.36).from(0.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.06)
	tw.tween_property(self, "_shine", 1.0, 0.45).from(0.0).set_delay(0.12)
	tw.chain().tween_callback(func(): _shine = -1.0)


## The accent rule under the caption and title, fading out at its end.
func _draw() -> void:
	var r := _text.get_rect()
	var w := r.size.x * _rule
	if w <= 0.0:
		return
	var y := r.end.y - RULE - 2.0
	var a := Color(accent, 0.95)
	var none := Color(accent, 0.0)
	draw_polygon(PackedVector2Array([Vector2(r.position.x, y), Vector2(r.position.x + w, y),
		Vector2(r.position.x + w, y + RULE), Vector2(r.position.x, y + RULE)]), PackedColorArray([a, none, none, a]))


## Ink disc, a soft accent halo, the accent ring and, during flash(), a
## band of light across.
func _draw_medallion() -> void:
	var c := _medallion.size * 0.5
	var rad := MEDALLION * 0.5
	_medallion.draw_circle(c, rad, Color(accent, 0.18), true, -1.0, true)
	_medallion.draw_circle(c, rad - 5.0, Color(UiKit.INK, 0.96), true, -1.0, true)
	_medallion.draw_arc(c, rad - 6.0, 0.0, TAU, 48, accent, 4.0, true)
	_medallion.draw_arc(c, rad - 11.0, PI * 1.1, PI * 1.6, 16, Color(1, 1, 1, 0.35), 3.0, true)
	if _shine >= 0.0:
		var x := lerpf(-rad * 0.6, rad * 0.6, _shine)
		_medallion.draw_line(c + Vector2(x - 8.0, rad * 0.55), c + Vector2(x + 8.0, -rad * 0.55), Color(1, 1, 1, 0.35), 8.0, true)
