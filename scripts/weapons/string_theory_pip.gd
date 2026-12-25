class_name StringTheoryPip
extends Control
## The String Theory's reticle pip (made by its mode, under the HUD): a small
## lamp just under the crosshair that says what a lash thrown now would do to
## the zombie under the crosshair. A hollow ring: nothing in reach. A cream
## dot: the cord reaches it. A gold lamp with a glint either side: it stands
## in the crack band, the tip will crack on it. A crack that lands throws a
## gold ring out of the pip. Shape as well as colour changes, so it reads
## without the colour. It redraws only while the whip is in hand.

const GOLD := Color(1.0, 0.82, 0.25)
const CREAM := Color(1.0, 0.96, 0.86)
const SHADOW := Color(0.08, 0.04, 0.03, 0.55)
## Pixels (at 1080p) from the crosshair down to the pip, and the pip's radius.
const DROP := 27.0
const RADIUS := 4.5
## Seconds the ring of a crack that landed lasts.
const PULSE_TIME := 0.28

var mode: StringTheoryMode
var _shown := 0.0
var _reach := 0.0
var _gold := 0.0
var _pulse := 0.0
var _seen := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	var w := mode.controller
	var held := w != null and w.current == mode.data and w.enabled and w.player.alive
	var zone := mode.crosshair_zone() if held else 0
	if mode.cracks != _seen:
		_seen = mode.cracks
		_pulse = PULSE_TIME
	var was := _shown
	_shown = move_toward(_shown, 1.0 if held else 0.0, delta * 6.0)
	_reach = move_toward(_reach, 1.0 if zone >= 1 else 0.0, delta * 12.0)
	_gold = move_toward(_gold, 1.0 if zone == 2 else 0.0, delta * 12.0)
	_pulse = maxf(0.0, _pulse - delta)
	if _shown > 0.0 or was > 0.0:
		queue_redraw()


func _draw() -> void:
	if _shown <= 0.0:
		return
	var s := size.y / 1080.0
	var c := size * 0.5 + Vector2(0.0, DROP * s)
	var a := _shown
	if _pulse > 0.0:
		var k := 1.0 - _pulse / PULSE_TIME
		draw_arc(c, (RADIUS + 24.0 * k) * s, 0.0, TAU, 32, Color(GOLD, (1.0 - k) * a), (3.0 - 2.0 * k) * s, true)
	var r := RADIUS * (1.0 + 0.3 * _gold) * s
	draw_circle(c, r + 1.6 * s, Color(SHADOW, SHADOW.a * a * maxf(_reach, 0.5)))
	if _reach <= 0.0:
		draw_arc(c, RADIUS * s, 0.0, TAU, 24, Color(CREAM, 0.5 * a), 1.5 * s, true)
		return
	draw_arc(c, RADIUS * s, 0.0, TAU, 24, Color(CREAM, 0.5 * a * (1.0 - _reach)), 1.5 * s, true)
	draw_circle(c, r * lerpf(0.55, 1.0, _reach), Color(CREAM.lerp(GOLD, _gold), a * _reach))
	if _gold > 0.0:
		for side: float in [-1.0, 1.0]:
			var d := Vector2(side, 0.0)
			draw_line(c + d * (r + 3.5 * s), c + d * (r + 3.5 * s + 6.0 * s * _gold), Color(GOLD, a * _gold), 2.0 * s, true)
