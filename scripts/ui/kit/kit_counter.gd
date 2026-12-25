class_name KitCounter
extends HBoxContainer
## A number that counts: an optional icon and a figure that rolls to its new
## value with ticks, shows what changed ("+250") beside it, and lands with a
## small pop. It keeps the width of the wider of the two values while it
## rolls, so nothing beside it jitters.
##
##   var tokens := UiKit.counter(UiKit.SIZE_HEADING, Wallet.COLOR, &"icon_spark")
##   tokens.set_value(Wallet.balance(), false)      # the first value: no roll
##   tokens.set_value(Wallet.balance())             # later: rolls, ticks, shows the change
##   var xp := UiKit.counter(UiKit.SIZE_LABEL)
##   xp.suffix = " XP"
##   tokens.delta_side = SIDE_BOTTOM                # a counter at the window's right edge
##
## Numbers are written by UiKit.num() ("12,500"). Under Reduce motion the
## figure is simply set and the change fades in place. For a plain Label,
## UiFx.count_up(label, from, to) does the roll alone.

## Seconds a roll takes, whatever the distance.
const ROLL := 0.6
## How long the "+250" stays, and how far it drifts (in font sizes).
const DELTA_TIME := 0.9
const DELTA_RISE := 0.3

## Text before and after the figure ("x", " XP").
var prefix := ""
var suffix := ""
## Colour of a gain's "+n" (a loss is always red).
var gain_color := UiKit.GREEN
## Whether a roll ticks.
var ticks := true
## Where the change shows: after the figure (SIDE_RIGHT, the default), before
## it (SIDE_LEFT), over it (SIDE_TOP) or under it (SIDE_BOTTOM). Pick the side
## with free room; it is not laid out, so it moves nothing. A change that
## would leave the window on its side shows under the figure instead.
var delta_side := SIDE_RIGHT

var _value := 0
var _font_size := UiKit.SIZE_HEADING
var _label: Label
var _delta: Label
var _roll: Tween
var _delta_tween: Tween


static func make(font_size := UiKit.SIZE_HEADING, color := UiKit.CREAM, icon: StringName = &"") -> KitCounter:
	var c := KitCounter.new()
	c._build(font_size, color, icon)
	return c


func _build(font_size: int, color: Color, icon: StringName) -> void:
	_font_size = font_size
	add_theme_constant_override("separation", maxi(4, font_size / 6))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon != &"":
		add_child(UiKit.icon(icon, font_size * 1.1))
	_label = UiKit.label("0", font_size, color, true)
	_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	# The change floats beside the figure: a child of the Label (not of this
	# row), so it is never laid out and moves nothing.
	_delta = UiKit.label("", maxi(UiKit.SIZE_SMALL, roundi(font_size * 0.6)), gain_color, true)
	_delta.add_theme_color_override("font_outline_color", Color(UiKit.INK, 0.9))
	_delta.add_theme_constant_override("outline_size", 6)
	_delta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_delta.visible = false
	_label.add_child(_delta)


## The value the counter stands at (the end of a roll in progress).
func value() -> int:
	return _value


## Sets the value. With `animate` (and on screen) the figure rolls from the
## old value, the change floats off it and it lands with a pop.
func set_value(new_value: int, animate := true) -> void:
	var from := _value
	_value = new_value
	if _roll:
		_roll.kill()
	_label.custom_minimum_size.x = 0.0
	if not animate or from == new_value or not is_visible_in_tree():
		_label.text = _text(new_value)
		return
	# Room for the wider of the two figures from the first frame.
	var font := _label.get_theme_font(&"font")
	var widest := ceilf(maxf(font.get_string_size(_text(from), HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size).x, font.get_string_size(_text(new_value), HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size).x))
	_show_delta(new_value - from, maxf(widest, _label.size.x))
	if UiFx.calm():
		_label.text = _text(new_value)
		return
	_label.custom_minimum_size.x = widest
	_roll = UiFx.count_up(_label, from, new_value, ROLL, _text, ticks)
	_roll.tween_callback(_land)


func _land() -> void:
	_label.custom_minimum_size.x = 0.0
	UiFx.pulse(_label, 1.12)


func _text(n: int) -> String:
	return prefix + UiKit.num(n) + suffix


## "+250" (or "-450" in red) beside the figure (`width` wide while it
## rolls), drifting a little as it fades.
func _show_delta(change: int, width: float) -> void:
	if _delta_tween:
		_delta_tween.kill()
	_delta.text = ("+" if change > 0 else "") + UiKit.num(change)
	_delta.add_theme_color_override("font_color", gain_color if change > 0 else UiKit.RED)
	_delta.reset_size()
	var side := delta_side
	var rest := _delta_rest(side, width)
	if not get_viewport_rect().grow(-4.0).encloses(Rect2(_label.global_position + rest - Vector2(0.0, _font_size * DELTA_RISE), _delta.size + Vector2(0.0, _font_size * DELTA_RISE))):
		side = SIDE_BOTTOM
		rest = _delta_rest(side, width)
	_delta.position = rest
	_delta.modulate.a = 1.0
	_delta.visible = true
	_delta_tween = _delta.create_tween()
	if UiFx.calm():
		_delta_tween.tween_interval(DELTA_TIME * 0.6)
	else:
		var drift := _font_size * DELTA_RISE * (1.0 if side == SIDE_BOTTOM else -1.0)
		_delta_tween.tween_property(_delta, "position:y", rest.y + drift, DELTA_TIME * 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_delta_tween.tween_property(_delta, "modulate:a", 0.0, DELTA_TIME * 0.4)
	_delta_tween.tween_callback(_delta.hide)


## Where the change starts on `side` of a figure `width` wide (in the
## figure's own coordinates).
func _delta_rest(side: Side, width: float) -> Vector2:
	var gap := maxf(6.0, _font_size * 0.18)
	var middle := (_label.size.y - _delta.size.y) * 0.5
	match side:
		SIDE_LEFT:
			return Vector2(-_delta.size.x - gap, middle)
		SIDE_TOP:
			return Vector2(width - _delta.size.x, -_delta.size.y * 0.8)
		SIDE_BOTTOM:
			return Vector2(width - _delta.size.x, _label.size.y - _delta.size.y * 0.2)
	return Vector2(width + gap, middle)
