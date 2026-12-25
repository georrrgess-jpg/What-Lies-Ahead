class_name LevelBadge
extends Control
## The player's level on a shield: the one look for the level wherever it is
## drawn (LevelEmblem, in a run and on the results, draws through draw_on()).
## The shield changes every ten levels (art/ui/level_badge_<0-10>.png, from
## tools/gen_ui_textures.py): a colour and a trim that grows grander, wings
## and a metal edge from 51, laurels from 91 and a crown at the top level,
## whose band shimmers. By default the badge shows the player's level and
## follows it; set_level() pins another number (a reward track, a requirement).
##
##   bar.add_child(UiKit.level_badge())          # the player's level, 72 px
##   var need := UiKit.level_badge(48.0)
##   need.set_level(5)
##
## The shield fills the control; the trim of the higher tiers draws a little
## outside it (up to ART_OVERHANG of the size above, half that at the sides).

## The colour of each bracket, for text and bars that name a level.
const COLORS := [
	Color("35f0ff"), Color("52f060"), Color("ff7cc6"), Color("b46bff"), Color("ffc24a"),
	Color("6fa8ff"), Color("ff5cb0"), Color("ff7a3a"), Color("3fe0b0"), Color("ff4d6d"),
]
## The bracket of the top level: its own art and a colour that cycles.
const TOP_BRACKET := 10
## The art's canvas against the badge size: the shield takes 3/4 of the canvas.
const ART_SCALE := 1.18
## How far the canvas sits above centre (the trim is taller than the base), of the size.
const ART_RISE := 0.081
## The most the trim reaches outside the control (the crown), of the size.
const ART_OVERHANG := 0.17
## Font size of the number by its digit count (1, 2, 3 or more), of the size:
## three digits stay inside the rim.
const NUMBER_SIZES := [0.54, 0.5, 0.39]
## Centre of the number, down from the top, of the size.
const NUMBER_CENTER := 0.455
## Height of the display font's digits, of the font size.
const DIGIT_HEIGHT := 0.72
const NUMBER_COLOR := Color("fff3dc")
const NUMBER_OUTLINE := Color("1a0f26")

var _level := 1
var _follow := true
var _time := 0.0
var _flash := 0.0


static func make(badge_size := 72.0) -> LevelBadge:
	var b := LevelBadge.new()
	b._build(badge_size)
	return b


## The bracket of `level`: 0-9 for each ten levels, TOP_BRACKET at the top level.
static func bracket(level: int) -> int:
	if level >= Progression.MAX_LEVEL:
		return TOP_BRACKET
	return clampi((level - 1) / 10, 0, COLORS.size() - 1)


## The colour that goes with `level`; at the top level it drifts with `time`.
static func bracket_color(level: int, time := 0.0) -> Color:
	var b := bracket(level)
	if b == TOP_BRACKET:
		return Color.from_hsv(fposmod(0.11 + time * 0.1, 1.0), 0.5, 1.0)
	return COLORS[b]


## Whether a badge of `level` moves by itself (the top level's band shimmers).
static func animated(level: int) -> bool:
	return bracket(level) == TOP_BRACKET and not Settings.reduce_motion()


## Draws the badge of `level` on `ci` with its shield filling the square
## `rect`. `time` moves the top level's shimmer; `flash` (0-1) lights it up.
static func draw_on(ci: CanvasItem, rect: Rect2, level: int, time := 0.0, flash := 0.0) -> void:
	var side := minf(rect.size.x, rect.size.y)
	var center := rect.get_center()
	var b := bracket(level)
	var art := Vector2(side, side) * ART_SCALE
	var art_rect := Rect2(center - art * 0.5 - Vector2(0.0, side * ART_RISE), art)
	var glow := 1.0 + flash * 1.6
	var shield := KitTex.tex(StringName("level_badge_%d" % b))
	if shield:
		ci.draw_texture_rect(shield, art_rect, false, Color(glow, glow, glow))
	if b == TOP_BRACKET:
		var shine := KitTex.tex(&"level_badge_shine")
		if shine:
			ci.draw_texture_rect(shine, art_rect, false, Color.from_hsv(fposmod(time * 0.14, 1.0), 0.6, 1.0, 0.42))
	var text := str(level)
	var font := UiKit.display_font()
	var font_size := maxi(8, roundi(side * float(NUMBER_SIZES[clampi(text.length(), 1, NUMBER_SIZES.size()) - 1])))
	var top := rect.position.y + (rect.size.y - side) * 0.5
	var baseline := top + side * NUMBER_CENTER + font_size * DIGIT_HEIGHT * 0.5
	var pos := Vector2(center.x - side, baseline)
	ci.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, side * 2.0, font_size, maxi(3, roundi(font_size * 0.2)), NUMBER_OUTLINE)
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, side * 2.0, font_size, NUMBER_COLOR.lerp(Color.WHITE, flash))


func _build(badge_size: float) -> void:
	custom_minimum_size = Vector2(badge_size, badge_size)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	if _follow:
		_level = Progression.level()
		Progression.level_up.connect(_on_level_up)
		Progression.xp_changed.connect(_on_xp_changed)
	_refresh()


func _process(delta: float) -> void:
	_time += delta
	_flash = maxf(0.0, _flash - delta * 1.4)
	if _flash <= 0.0 and not animated(_level):
		set_process(false)
	queue_redraw()


func _draw() -> void:
	draw_on(self, Rect2(Vector2.ZERO, size), _level, _time, _flash)


## Shows `level` and stops following the player's level.
func set_level(level: int) -> void:
	_follow = false
	_level = level
	_refresh()


## Lights the badge up for a moment (a level gained).
func flash() -> void:
	_flash = 1.0
	set_process(true)


func _refresh() -> void:
	set_process(_flash > 0.0 or animated(_level))
	queue_redraw()


func _on_level_up(new_level: int) -> void:
	if not _follow:
		return
	_level = new_level
	_refresh()
	if is_visible_in_tree():
		flash()
		UiFx.pulse(self, 1.25)


## Keeps the number right when the XP is set outright (the dev menu).
func _on_xp_changed(_xp: int) -> void:
	if _follow and Progression.level() != _level:
		_level = Progression.level()
		_refresh()
