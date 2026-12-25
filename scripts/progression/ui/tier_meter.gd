class_name TierMeter
extends Control
## The mastery meter: one rounded pip per rank, the earned ones filled, the
## next filled as far as its progress, the rest empty. With tier colours on,
## every pip wears the colour of its rank's tier (Bronze, Silver, Gold,
## Diamond, Prismatic), so the climb reads at a glance; on a lap after an
## Ascension star the empty pips are rimmed in the stars' gold. Every screen
## that shows a weapon's rank as pips uses this (RankPips is the same meter
## in one flat colour). Redraws only when set, while a gain animates, and
## while a Prismatic pip is lit (not under Reduce motion).
##
##   var meter := TierMeter.make()                 # ten pips, 18 px tall
##   meter.set_weapon(&"ion_carbine")              # its lap rank, progress, stars
##   meter.set_ranks(4, 10, 0.4)                   # or by hand
##   meter.animate_gain(2, 0.1)                    # fill up from rank 2 + 10%
##   TierMeter.make(10, 10.0)                      # a slim one for cards

const GAP_SHARE := 0.34
const EMPTY_EDGE := Color("4a3b86")
## Seconds a gain takes to fill, per rank crossed (never longer than GAIN_MAX).
const GAIN_PER_RANK := 0.22
const GAIN_MAX := 1.1

## Pips filled, as shown: ranks earned plus the progress into the next
## (4.4 = four full pips and 40% of the fifth). Tweened by animate_gain().
var shown := 0.0:
	set(v):
		shown = v
		queue_redraw()

var _count := 10
var _height := 18.0
var _rank := 0
var _progress := 0.0
var _tiers := true
## One flat fill colour when tier colours are off (RankPips).
var _flat := UiKit.AMBER
## Ascension stars held: a lap after a star rims its empty pips in gold.
var _stars := 0
var _time := 0.0
var _gain: Tween
var _empty_box := _box(Color(UiKit.INK, 0.95))
var _fill_box := _box(Color.WHITE)


## A meter of `segments` pips, `height` pixels tall, in tier colours.
static func make(segments := 10, height := 18.0) -> TierMeter:
	var m := TierMeter.new()
	m._setup(segments, height)
	return m


## A meter of `segments` pips, `height` px tall, as wide as it is given.
func _setup(segments: int, height: float) -> void:
	_count = maxi(1, segments)
	_height = height
	custom_minimum_size = Vector2(0, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(false)


## `rank` of `count` earned, `progress` (0-1) into the next.
func set_ranks(rank: int, count: int, progress: float) -> void:
	_count = maxi(1, count)
	_rank = clampi(rank, 0, _count)
	_progress = clampf(progress, 0.0, 1.0) if _rank < _count else 0.0
	if _gain and _gain.is_valid():
		_gain.kill()
	shown = _rank + _progress
	_refresh_process()


## Tier colours on (the default) or one flat `color` for every pip.
func set_tiers(on: bool, color := UiKit.AMBER) -> void:
	_tiers = on
	_flat = color
	_refresh_process()
	queue_redraw()


## Ascension stars the weapon holds (0 = its first climb).
func set_ascension(stars: int) -> void:
	_stars = maxi(0, stars)
	queue_redraw()


## The shown rank, progress and stars of `weapon_id`.
func set_weapon(weapon_id: StringName) -> void:
	set_ascension(Mastery.stars(weapon_id))
	set_ranks(Mastery.lap_rank(weapon_id), Mastery.max_rank(), Mastery.lap_progress(weapon_id))


## Fills from `from_rank` + `from_progress` up to what is set (set_ranks or
## set_weapon first). Returns the tween, or null when nothing moves (no gain,
## or Reduce motion: the meter simply shows the new value).
func animate_gain(from_rank: int, from_progress: float) -> Tween:
	var to := _rank + _progress
	var from := clampf(from_rank + clampf(from_progress, 0.0, 1.0), 0.0, to)
	if _gain and _gain.is_valid():
		_gain.kill()
	if is_equal_approx(from, to) or Settings.reduce_motion() or not is_inside_tree():
		shown = to
		return null
	shown = from
	_gain = create_tween()
	_gain.tween_property(self, "shown", to, minf(GAIN_MAX, maxf(0.25, (to - from) * GAIN_PER_RANK))).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return _gain


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Only a lit Prismatic pip moves by itself.
func _refresh_process() -> void:
	var top := Mastery.tier(_count) if _tiers and _count == Mastery.max_rank() else null
	set_process(top != null and top.animated and _rank >= _count and not Settings.reduce_motion())


func _draw() -> void:
	var gap := _height * GAP_SHARE
	var w := (size.x - gap * (_count - 1)) / _count
	if w <= 2.0:
		return
	var h := minf(size.y, _height)
	var y := (size.y - h) * 0.5
	for sb: StyleBoxFlat in [_empty_box, _fill_box]:
		sb.set_corner_radius_all(int(h * 0.5))
		sb.set_border_width_all(maxi(1, int(round(h / 9.0))))
	for i in _count:
		var r := Rect2(i * (w + gap), y, w, h)
		var col := _pip_color(i + 1)
		var edge := EMPTY_EDGE.lerp(col, 0.35) if _tiers else EMPTY_EDGE
		if _stars > 0:
			edge = EMPTY_EDGE.lerp(StarRow.gold(), 0.6)
		_empty_box.border_color = edge
		draw_style_box(_empty_box, r)
		var fill := clampf(shown - i, 0.0, 1.0)
		if fill > 0.0:
			_fill_box.bg_color = col
			_fill_box.border_color = col.lightened(0.4)
			draw_style_box(_fill_box, Rect2(r.position, Vector2(maxf(minf(h, r.size.x), r.size.x * fill), h)))


## The colour pip `rank_number` fills with. Tier colours belong to the
## game's ten ranks: a meter of any other length is flat.
func _pip_color(rank_number: int) -> Color:
	if not _tiers or _count != Mastery.max_rank():
		return _flat
	return ProgStyle.rank_color(rank_number, _time)


## The flat box a pip is drawn with, in `fill`.
static func _box(fill: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.anti_aliasing_size = 0.6
	return sb
