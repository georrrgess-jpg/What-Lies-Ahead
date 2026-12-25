class_name RankBadge
extends Control
## The mastery badge, drawn one way everywhere: a pointed shield in the tier
## colour (Bronze, Silver, Gold, Diamond, Prismatic) with the rank number, a
## grey outline at rank 0. Diamond gets facet lines; Prismatic cycles through
## the rainbow. A weapon that holds Ascension stars wears them as a crown over
## the shield (StarRow's glyph; prismatic for an All-Time Great), and the
## number it shows is the lap's rank.
##
##   RankBadge.make(4, 64.0)                  # rank 4, no stars
##   RankBadge.make(7, 64.0, 2)               # rank 7 of the lap after two stars
##   RankBadge.for_weapon(&"ion_carbine", 62.0)
##
## It only runs per frame while it flashes or shows something that cycles
## (never under Reduce motion, flash aside).

## The crown's stars, as a share of the badge's height (tip to tip).
const CROWN_STAR := 0.24
## Badges shorter than this wear one star in place of the crown.
const CROWN_MIN_HEIGHT := 48.0
## How far apart the crown's stars sit, as a share of the height (they overlap a little).
const CROWN_STEP := 0.17

var rank := 0:
	set(v):
		rank = v
		_refresh()
## Ascension stars shown as the crown.
var stars := 0:
	set(v):
		stars = v
		_refresh()
## The crown in prismatic colours (an All-Time Great).
var prismatic := false:
	set(v):
		prismatic = v
		_refresh()
## A white flash over the shield that fades by itself (set it to 1).
var flash := 0.0:
	set(v):
		flash = v
		_refresh()

var _time := 0.0


## A badge `height` pixels tall showing `rank_number`, crowned with
## `ascension` stars (prismatic for an `all_time_great`).
static func make(rank_number := 0, height := 64.0, ascension := 0, all_time_great := false) -> RankBadge:
	var badge := RankBadge.new()
	badge._setup(rank_number, height)
	badge.stars = ascension
	badge.prismatic = all_time_great
	return badge


## The badge of `weapon_id` as every screen shows it: lap rank and stars.
static func for_weapon(weapon_id: StringName, height := 64.0) -> RankBadge:
	var badge := RankBadge.new()
	badge._setup(0, height)
	badge.set_weapon(weapon_id)
	return badge


## Shows `weapon_id` as it stands now: its lap rank and its stars.
func set_weapon(weapon_id: StringName) -> void:
	rank = Mastery.lap_rank(weapon_id)
	stars = Mastery.stars(weapon_id)
	prismatic = Mastery.is_all_time_great(weapon_id)


## A badge `height` px tall showing `rank_number`.
func _setup(rank_number: int, height: float) -> void:
	custom_minimum_size = Vector2(height * 0.86, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rank = rank_number


func _ready() -> void:
	_refresh()


func _process(delta: float) -> void:
	_time += delta
	if flash > 0.0:
		flash = maxf(0.0, flash - delta * 1.4)
	else:
		_refresh()
	queue_redraw()


## Draws again, and runs per frame only while something on it moves.
func _refresh() -> void:
	var t := Mastery.tier(rank)
	var cycles := ((t != null and t.animated) or (prismatic and stars > 0)) and not Settings.reduce_motion()
	set_process(flash > 0.0 or cycles)
	queue_redraw()


## Shield outline centred on `c`, `w` wide and `h` tall (half extents).
static func shield(c: Vector2, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([
		c + Vector2(-w, -h), c + Vector2(0, -h * 1.12), c + Vector2(w, -h),
		c + Vector2(w, h * 0.2), c + Vector2(0, h), c + Vector2(-w, h * 0.2)])


func _draw() -> void:
	# The crown takes the top of the box: the shield sits lower and a little smaller.
	var crowned := stars > 0
	var c := size * 0.5 + Vector2(0, size.y * (0.1 if crowned else 0.03))
	var h := size.y * (0.38 if crowned else 0.44)
	var w := minf(size.x * 0.46, h * 0.86)
	var t := Mastery.tier(rank)
	var col := ProgStyle.rank_color(rank, _time)
	if t == null:
		ProgStyle.fill_gradient(self, shield(c, w, h), Color(UiKit.INK, 0.8), Color(UiKit.INK, 0.8))
		ProgStyle.outline(self, shield(c, w * 0.92, h * 0.92), StarRow.gold() if crowned else Color(1, 1, 1, 0.3), maxf(1.5, h * 0.06))
		_number("–", c, h, Color(1, 1, 1, 0.5))
	else:
		ProgStyle.fill_gradient(self, shield(c + Vector2(0, h * 0.1), w, h), Color(UiKit.INK, 0.55), Color(UiKit.INK, 0.55))
		var low := t.color_at(_time, 0.4) if t.animated else col
		ProgStyle.fill_gradient(self, shield(c, w, h), t.highlight if not t.animated else col.lightened(0.4), low.darkened(0.5))
		var inner := shield(c, w * 0.74, h * 0.74)
		ProgStyle.fill_gradient(self, inner, col.lightened(0.15), low.darkened(0.2))
		if t.id == &"diamond" or t.animated:
			for i in inner.size():
				draw_line(c + Vector2(0, -h * 0.15), inner[i], Color(1, 1, 1, 0.28), maxf(1.0, h * 0.03), true)
		ProgStyle.outline(self, inner, Color(1, 1, 1, 0.55), maxf(1.0, h * 0.045))
		_number(str(rank), c + Vector2(0, -h * 0.06), h, Color.WHITE)
		if flash > 0.0:
			ProgStyle.fill_gradient(self, shield(c, w, h), Color(1, 1, 1, flash * 0.85), Color(col.lightened(0.5), flash * 0.5))
	if crowned:
		_crown()


## The stars in an arc over the shield, the middle one highest. A badge too
## small to carry a row wears one star instead (the count is on the star row
## next to it).
func _crown() -> void:
	var look := StarRow.Look.PRISMATIC if prismatic else StarRow.Look.GOLD
	if size.y < CROWN_MIN_HEIGHT:
		StarRow.draw_star(self, Vector2(size.x * 0.5, size.y * 0.2), size.y * 0.2, look, _time)
		return
	var star := size.y * CROWN_STAR
	var step := size.y * CROWN_STEP
	var x0 := size.x * 0.5 - step * (stars - 1) * 0.5
	for i in stars:
		var off := (i - (stars - 1) * 0.5) / maxf(1.0, (Mastery.max_stars() - 1) * 0.5)
		var at := Vector2(x0 + i * step, star * 0.55 + size.y * 0.07 * off * off)
		StarRow.draw_star(self, at, star * 0.5, look, _time, 0.0, float(i) / Mastery.max_stars())


## The rank number, centred on `c`, in a badge `h` tall.
func _number(text: String, c: Vector2, h: float, color: Color) -> void:
	var font := UiKit.display_font()
	var fs := int(h * (0.95 if text.length() < 2 else 0.8))
	var pos := Vector2(0, c.y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, maxi(4, fs / 5), Color(UiKit.INK, 0.85))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, color)
