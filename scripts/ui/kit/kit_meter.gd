class_name KitMeter
extends Control
## A progress meter that reads as a meter even when it is empty: a recessed
## track with a lit rim and an end cap, a glossy fill, optional ticks (ranks,
## levels), milestones (a marker with an icon at a point of the track, lit
## once reached), a caption line over the bar and a "gained this run" chunk
## that shows pale first and then fills in.
##
##   var xp := UiKit.meter(18.0, UiKit.AMBER)
##   xp.set_text("LEVEL 62", "1,240 / 3,000 XP")
##   xp.set_value(0.41)                                   # animates when on screen
##   xp.set_segments(10)                                  # nine ticks
##   xp.set_milestones([{"at": 0.5, "icon": &"icon_gift", "tip": "Level 50: Gold badge"}])
##   xp.set_gain(0.41, 0.63)                              # results: pale chunk, then solid
##   xp.milestone_passed.connect(_celebrate)
##
## Everything is drawn in _draw(): milestone markers are taller than the bar
## but inside the meter's own rectangle (its minimum height makes the room),
## so nothing sticks out of a container. It redraws only while a tween runs.
## UiKit.progress() (a plain ProgressBar) stays for simple bars.

## The fill passed milestone `index` (set_milestones order) while animating.
signal milestone_passed(index: int)

const TRACK := Color("140d2a")
const TRACK_RIM := Color("5b4a9e")
const CAPTION_FONT := UiKit.SIZE_SMALL
## Room the caption line takes over the bar.
const CAPTION_ROW := 30.0
## A milestone marker's radius, as a multiple of the bar's height (at least MARKER_MIN).
const MARKER_SCALE := 0.95
const MARKER_MIN := 13.0

## Colour of the fill (and of reached milestones).
var fill_color := UiKit.CYAN:
	set(v):
		fill_color = v
		queue_redraw()
var _height := 18.0
var _value := 0.0
## The fraction drawn now (tweened towards _value).
var _shown := 0.0:
	set(v):
		var before := _shown
		_shown = v
		_check_milestones(before, v)
		queue_redraw()
## The pale chunk of set_gain(): drawn from _shown up to here; -1 when none.
var _gain_to := -1.0
## Opacity of the pale chunk (it breathes once before the fill arrives).
var _gain_alpha := 1.0:
	set(v):
		_gain_alpha = v
		queue_redraw()
var _ticks := PackedFloat32Array()
var _marks: Array[Dictionary] = []
## Scale of each marker (a marker pops as the fill passes it).
var _pop := PackedFloat32Array()
var _left := ""
var _right := ""
var _tween: Tween

static var _box: StyleBoxFlat


static func make(height := 18.0, fill := UiKit.CYAN) -> KitMeter:
	var m := KitMeter.new()
	m._height = height
	m.fill_color = fill
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.update_minimum_size()
	return m


func _get_minimum_size() -> Vector2:
	var h := _height
	if not _marks.is_empty():
		h = maxf(h, _marker_radius() * 2.0 + 4.0)
	if _left != "" or _right != "":
		h += CAPTION_ROW
	return Vector2(_height * 3.0, h)


## The value, 0-1.
func value() -> float:
	return _value


## Sets the fill (0-1). It animates when the meter is on screen and `animate`
## is true; under Reduce motion it is simply set.
func set_value(fraction: float, animate := true) -> void:
	_value = clampf(fraction, 0.0, 1.0)
	_gain_to = -1.0
	if _tween:
		_tween.kill()
	if not animate or not is_visible_in_tree() or UiFx.calm():
		_shown = _value
		return
	_tween = create_tween()
	_tween.tween_property(self, "_shown", _value, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Shows a gain: the meter stands at `from`, the part up to `to` appears as a
## pale chunk, then the solid fill runs through it in `seconds` (milestones
## on the way pop and emit milestone_passed). Returns the tween.
func set_gain(from: float, to: float, seconds := 0.6) -> Tween:
	from = clampf(from, 0.0, 1.0)
	_value = clampf(to, 0.0, 1.0)
	if _tween:
		_tween.kill()
	_shown = from
	_gain_to = _value
	_gain_alpha = 1.0
	_tween = create_tween()
	if UiFx.calm() or not is_visible_in_tree():
		_tween.tween_interval(0.0)
		_gain_to = -1.0
		_shown = _value
		return _tween
	_tween.tween_property(self, "_gain_alpha", 0.45, 0.22)
	_tween.tween_property(self, "_gain_alpha", 1.0, 0.22)
	_tween.tween_property(self, "_shown", _value, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func(): _gain_to = -1.0)
	return _tween


## Thin dividers at these fractions of the track (rank or level boundaries).
func set_ticks(fractions: PackedFloat32Array) -> void:
	_ticks = fractions
	queue_redraw()


## `count` equal segments: ticks at 1/count, 2/count ...
func set_segments(count: int) -> void:
	var out := PackedFloat32Array()
	for i in range(1, count):
		out.append(float(i) / count)
	set_ticks(out)


## Milestones along the track. Each is {at: 0-1, icon: StringName (art/ui,
## optional), reached: bool (optional: by default it follows the fill),
## tip: String (optional, shown on hover)}.
func set_milestones(marks: Array[Dictionary]) -> void:
	_marks = marks
	_pop.resize(marks.size())
	_pop.fill(1.0)
	# Only a meter with tips to show answers the pointer.
	mouse_filter = Control.MOUSE_FILTER_PASS if marks.any(func(m: Dictionary) -> bool: return String(m.get("tip", "")) != "") else Control.MOUSE_FILTER_IGNORE
	update_minimum_size()
	queue_redraw()


## The caption line over the bar: `left` in sign lettering ("LEVEL 62"),
## `right` plain ("1,240 / 3,000 XP"). Both empty removes the line.
func set_text(left: String, right := "") -> void:
	_left = left
	_right = right
	update_minimum_size()
	queue_redraw()


# --- drawing ---------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _marker_radius() -> float:
	return maxf(MARKER_MIN, _height * MARKER_SCALE)


## The bar's rectangle inside the meter: its full width (so it lines up with
## what is above and below), under the caption, centred on the markers.
func _bar() -> Rect2:
	var top := CAPTION_ROW if (_left != "" or _right != "") else 0.0
	var room := size.y - top
	return Rect2(0.0, top + (room - _height) * 0.5, maxf(1.0, size.x), _height)


## Where a milestone's marker sits: on its fraction of the bar, moved in at
## the bar's ends so that the marker stays inside the meter.
func _marker_at(mark: Dictionary, recess: Rect2) -> Vector2:
	var reach := _marker_radius() + 2.0
	var x := recess.position.x + recess.size.x * float(mark.get("at", 0.0))
	return Vector2(clampf(x, reach, maxf(reach, size.x - reach)), recess.get_center().y)


func _draw() -> void:
	var bar := _bar()
	var radius := _height * 0.5
	_draw_caption()
	# Track: a lit rim around a dark recess, with a shade under its top edge.
	draw_style_box(_pill(TRACK_RIM, radius), bar)
	var rim := 2.0 if _height >= 12.0 else 1.0
	var recess := bar.grow(-rim)
	draw_style_box(_pill(TRACK, radius - rim), recess)
	if _height >= 12.0:
		draw_style_box(_pill(Color(0, 0, 0, 0.35), radius - rim), Rect2(recess.position, Vector2(recess.size.x, recess.size.y * 0.42)))
		# End cap: where a full meter ends, so an empty one shows its length.
		draw_circle(Vector2(recess.end.x - recess.size.y * 0.5, recess.get_center().y), recess.size.y * 0.24, Color(TRACK_RIM, 0.9), true, -1.0, true)
	# Gain chunk, then the fill.
	if _gain_to > _shown:
		_draw_fill(recess, _gain_to, Color(fill_color.lightened(0.5), 0.5 * _gain_alpha), false)
	if _shown > 0.0:
		_draw_fill(recess, _shown, fill_color, true)
	# Ticks: dark over the fill, lit over the empty track.
	for t in _ticks:
		var x := recess.position.x + recess.size.x * t
		var over_fill := t <= _shown
		draw_line(Vector2(x, recess.position.y + 1.0), Vector2(x, recess.end.y - 1.0), Color(UiKit.INK, 0.6) if over_fill else Color(TRACK_RIM, 0.75), 2.0)
	for i in _marks.size():
		_draw_marker(i, recess)


func _draw_fill(recess: Rect2, fraction: float, color: Color, gloss: bool) -> void:
	# Never narrower than the bar is tall, so its round end reads.
	var w := maxf(recess.size.y, recess.size.x * fraction)
	var r := Rect2(recess.position, Vector2(minf(w, recess.size.x), recess.size.y))
	draw_style_box(_pill(color, recess.size.y * 0.5), r)
	if not gloss or recess.size.y < 8.0:
		return
	# Gloss along the top, a shade along the bottom, a bright leading edge.
	var top := Rect2(r.position + Vector2(3.0, 1.5), Vector2(maxf(0.0, r.size.x - 6.0), r.size.y * 0.34))
	if top.size.x > 2.0:
		draw_style_box(_pill(Color(1, 1, 1, 0.36), top.size.y * 0.5), top)
	var foot := Rect2(Vector2(r.position.x + 3.0, r.end.y - r.size.y * 0.26), Vector2(maxf(0.0, r.size.x - 6.0), r.size.y * 0.2))
	if foot.size.x > 2.0:
		draw_style_box(_pill(Color(0, 0, 0, 0.16), foot.size.y * 0.5), foot)


func _draw_caption() -> void:
	if _left == "" and _right == "":
		return
	var base := CAPTION_ROW - 9.0
	if _left != "":
		var font := UiKit.display_font()
		draw_string(font, Vector2(0.0, base + 2.0), _left, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_FONT + 2, Color(UiKit.INK, 0.7))
		draw_string(font, Vector2(0.0, base), _left, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_FONT + 2, UiKit.CREAM)
	if _right != "":
		var body := UiKit.body_font()
		draw_string(body, Vector2(0.0, base), _right, HORIZONTAL_ALIGNMENT_RIGHT, size.x, CAPTION_FONT, UiKit.MUTED)


func _draw_marker(index: int, recess: Rect2) -> void:
	var mark := _marks[index]
	var at := _marker_at(mark, recess)
	var reached := _reached(index)
	var r := _marker_radius() * _pop[index]
	draw_circle(at, r + 2.0, Color("1a0b22"), true, -1.0, true)
	draw_circle(at, r, fill_color if reached else TRACK_RIM, true, -1.0, true)
	draw_circle(at, r - 3.0, fill_color.darkened(0.45) if reached else TRACK, true, -1.0, true)
	if reached:
		draw_arc(at, r - 1.5, PI * 1.1, PI * 1.9, 12, Color(1, 1, 1, 0.55), 2.0, true)
	var icon := KitTex.tex(StringName(mark.get("icon", &"")))
	if icon == null and reached:
		icon = KitTex.tex(&"icon_check")
	if icon:
		var side := (r - 3.0) * 1.3
		draw_texture_rect(icon, Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side)), false, Color.WHITE if reached else Color(1, 1, 1, 0.45))


func _reached(index: int) -> bool:
	var mark := _marks[index]
	if mark.has("reached"):
		return bool(mark["reached"])
	return _shown + 0.0005 >= float(mark.get("at", 0.0))


## Milestones the fill has just run past pop and are announced.
func _check_milestones(before: float, now: float) -> void:
	if now <= before or _tween == null or not _tween.is_running():
		return
	for i in _marks.size():
		var at := float(_marks[i].get("at", 0.0))
		if before < at and now >= at:
			milestone_passed.emit(i)
			UiSound.milestone()
			var pop := create_tween()
			pop.tween_method(_set_pop.bind(i), 1.45, 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_pop(scale_now: float, index: int) -> void:
	if index < _pop.size():
		_pop[index] = scale_now
		queue_redraw()


## A milestone's tip while the pointer is over its marker.
func _get_tooltip(at_position: Vector2) -> String:
	var recess := _bar()
	for mark in _marks:
		if _marker_at(mark, recess).distance_to(at_position) <= _marker_radius() + 4.0:
			return String(mark.get("tip", ""))
	return ""


## One shared box, restyled for each shape as it is drawn (a draw call copies
## what it needs, so nothing is allocated while a meter animates).
static func _pill(color: Color, radius: float) -> StyleBoxFlat:
	if _box == null:
		_box = StyleBoxFlat.new()
		_box.anti_aliasing = true
	_box.bg_color = color
	_box.set_corner_radius_all(maxi(0, roundi(radius)))
	return _box
