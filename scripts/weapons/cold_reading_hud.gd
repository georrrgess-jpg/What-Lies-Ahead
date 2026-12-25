class_name ColdReadingHud
extends Control
## The Cold Reading's read of the deck on the HUD (made by its mode, under
## the HUD), so the next card can be told without looking down at the ball:
##
##   under the crosshair  the next card's sign, small: a rayed sun, a crescent
##                        or a star (told by shape as well as colour); a plain
##                        card is a little hollow lozenge
##   by the ammo counter  the next card as a card, with the three fated signs
##                        under it: lit while that card is still in the deck
##
## While the deck is being shuffled the card shows its back. The sign pops
## when it changes; nothing here blinks.

const INK := Color(0.08, 0.05, 0.16)
const FACE := Color(0.11, 0.07, 0.27)
const BACK := Color(0.26, 0.09, 0.5)
const GOLD := Color(1.0, 0.8, 0.32)
const CREAM := Color(1.0, 0.957, 0.839)
## Under the crosshair (pixels at 1080p; scaled with the screen height).
const OFFSET := Vector2(0.0, 58.0)
const SIGN_RADIUS := 10.0
## The card by the ammo counter (in the counter's own pixels) and its gap to the digits.
const CARD := Vector2(60.0, 86.0)
const GAP := 30.0
const FATED: Array[int] = [ColdReadingMode.SUN, ColdReadingMode.MOON, ColdReadingMode.STAR]

var mode: ColdReadingMode
var _shown := 0.0
var _kind := -1
var _pop := 0.0
var _ammo: HudAmmo
var _search := 0.0
var _font: Font
var _box := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = UiKit.display_font()
	_box.border_color = GOLD


func _process(delta: float) -> void:
	var was := _shown
	_shown = move_toward(_shown, _wanted(), delta * 6.0)
	if _shown <= 0.0 and was <= 0.0:
		return
	var kind := mode.next_sign()
	if kind != _kind:
		_kind = kind
		_pop = 1.0
	_pop = maxf(0.0, _pop - delta * 5.0)
	if not is_instance_valid(_ammo):
		_search -= delta
		if _search <= 0.0:
			_search = 1.0
			_ammo = _find_ammo()
	queue_redraw()


## 0-1: how much the widget shows (hidden while the weapon is away).
func _wanted() -> float:
	var w := mode.controller
	if w == null or w.current != mode.data or not w.enabled or not w.player.alive:
		return 0.0
	return 1.0


## The HUD's ammo counter (the card sits beside it).
func _find_ammo() -> HudAmmo:
	for hud in get_tree().get_nodes_in_group(&"hud"):
		for node in hud.find_children("*", "Control", true, false):
			if node is HudAmmo:
				return node
	return null


func _draw() -> void:
	if _shown <= 0.0:
		return
	var s := size.y / 1080.0
	var aim := mode.controller.player.aim_blend
	if _kind >= 0:
		var r := SIGN_RADIUS * s * (1.0 + 0.5 * _pop) * (1.0 if _kind > ColdReadingMode.PLAIN else 0.6)
		_sign(size * 0.5 + OFFSET * s, r, _kind, _shown * lerpf(1.0, 0.65, aim), true)
	if not is_instance_valid(_ammo) or not _ammo.is_visible_in_tree():
		return
	var rect := _ammo.get_global_rect()
	var k := _ammo.get_global_transform().get_scale().x
	var right := rect.position.x + (_ammo.digits_left() - GAP) * k
	var card := Rect2(right - CARD.x * k, rect.get_center().y - CARD.y * k * 0.5 - 14.0 * k, CARD.x * k, CARD.y * k)
	var a := _shown
	_box.bg_color = Color(FACE if _kind >= 0 else BACK, 0.92 * a)
	_box.border_color = Color(GOLD, a)
	_box.set_border_width_all(maxi(1, roundi(2.0 * k)))
	_box.set_corner_radius_all(roundi(9.0 * k))
	draw_style_box(_box, card)
	var c := card.get_center()
	if _kind >= 0:
		_sign(c, 17.0 * k * (1.0 + 0.3 * _pop), _kind, a, false)
	else:
		# The card's back while the deck is shuffled: a gold lozenge.
		var lozenge := PackedVector2Array([c + Vector2(0, -20) * k, c + Vector2(13, 0) * k, c + Vector2(0, 20) * k, c + Vector2(-13, 0) * k, c + Vector2(0, -20) * k])
		draw_polyline(lozenge, Color(GOLD, a), 2.0 * k, true)
	var label_at := Vector2(card.position.x - 20.0 * k, card.position.y - 8.0 * k)
	var label_size := roundi(15.0 * k)
	draw_string_outline(_font, label_at, "NEXT", HORIZONTAL_ALIGNMENT_CENTER, card.size.x + 40.0 * k, label_size, roundi(5.0 * k), Color(INK, 0.85 * a))
	draw_string(_font, label_at, "NEXT", HORIZONTAL_ALIGNMENT_CENTER, card.size.x + 40.0 * k, label_size, Color(CREAM, a))
	# The fated cards still in the deck.
	for i in FATED.size():
		var at := Vector2(card.position.x + card.size.x * (0.5 + (i - 1) * 0.36), card.end.y + 15.0 * k)
		_sign(at, 6.5 * k, FATED[i], a * (1.0 if mode.in_deck(FATED[i]) else 0.2), true)


## One sign of radius `r` at `c`: the Sun a disc in eight rays, the Moon a
## crescent, the Star five points, a plain card a hollow lozenge. `backed`
## puts a dark disc behind it so it reads over the level.
func _sign(c: Vector2, r: float, kind: int, a: float, backed: bool) -> void:
	if a <= 0.0:
		return
	var col := Color(ColdReadingMode.COLORS[kind], a)
	if backed:
		draw_circle(c, r * 1.45, Color(INK, 0.5 * a))
	match kind:
		ColdReadingMode.SUN:
			draw_circle(c, r * 0.5, col)
			for i in 8:
				var t := i * TAU / 8.0
				var out := Vector2(cos(t), sin(t))
				var side := Vector2(-out.y, out.x) * r * 0.19
				draw_colored_polygon(PackedVector2Array([c + out * r * 0.66 + side, c + out * r * 1.08, c + out * r * 0.66 - side]), col)
		ColdReadingMode.MOON:
			var pts := PackedVector2Array()
			var a0 := acos(0.638)
			var b0 := acos(0.2725)
			for i in 15:
				var t := a0 + (TAU - 2.0 * a0) * i / 14.0
				pts.append(c + Vector2(cos(t), sin(t)) * r - Vector2(r * 0.14, 0.0))
			for i in range(1, 14):
				var t := -b0 + (2.0 * b0 - TAU) * i / 14.0
				pts.append(c + Vector2(r * 0.42 + cos(t) * r * 0.8, sin(t) * r * 0.8) - Vector2(r * 0.14, 0.0))
			draw_colored_polygon(pts, col)
		ColdReadingMode.STAR:
			var pts := PackedVector2Array()
			for i in 10:
				var t := -PI * 0.5 + i * TAU / 10.0
				pts.append(c + Vector2(cos(t), sin(t)) * (r * 1.08 if i % 2 == 0 else r * 0.45))
			draw_colored_polygon(pts, col)
		_:
			var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.66, 0), c + Vector2(0, r), c + Vector2(-r * 0.66, 0), c + Vector2(0, -r)])
			draw_polyline(pts, col, maxf(1.0, r * 0.22), true)
