class_name CosmeticIcon
extends Control
## Drawn icons for cosmetics that have no thumbnail: energy cells, kill
## effects, tracers and sights (Locker and Shop cards, reward chips). Each is a
## glossy illustration (IconPaint) in two passes: the body on this control and
## its light (glows, flares, beams) on a child drawn on top with additive
## blending. The picture gets richer with rarity: Common clean, Rare a lit
## stage, Epic moving with light rays, Legendary with gold rays and orbiting
## sparkles. Only Epic and above move, and nothing moves with Reduce motion.

const CELL_ICON_SHADER := "res://art/shaders/cell_icon.gdshader"
const PATTERN_TRACERS :=["ribbon", "morse", "heartbeat", "fence", "bubbles", "neon", "tickets", "chevrons", "candy"]
## Icon units per short side of the control (IconPaint.unit = short side / this).
const UNITS_PER_SIDE := 2.95

var item: CosmeticItem
var _time := 0.0
## A cell with a moving pattern (params.fx) draws its body with a shader.
var _cell_body: ColorRect
## The additive light pass, drawn over the body.
var _light: Control
var _paint := IconPaint.new()


func _init(it: CosmeticItem = null) -> void:
	item = it
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light = Control.new()
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = add
	_light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_light.draw.connect(_draw_pass.bind(true))
	set_process(alive())
	if item and item.slot == &"weapon_cell" and item.params.has("fx"):
		_cell_body = ColorRect.new()
		_cell_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = WeaponCosmetics.shader(CELL_ICON_SHADER)
		m.set_shader_parameter("fx", int(WeaponCosmetics.CELL_FX.get(String(item.params["fx"]), 0)))
		m.set_shader_parameter("color_b", WeaponCosmetics.cell_glow_color(item.color(1, Color.WHITE)))
		_cell_body.material = m
		add_child(_cell_body)
	add_child(_light)


## True when this icon moves: Epic and above (it stops while Reduce motion is on).
func alive() -> bool:
	return item != null and tier() >= 2


## How rich the picture is: 0 Common, 1 Rare, 2 Epic, 3 Legendary and above.
func tier() -> int:
	if item == null:
		return 0
	match item.rarity:
		CosmeticItem.Rarity.COMMON: return 0
		CosmeticItem.Rarity.RARE: return 1
		CosmeticItem.Rarity.EPIC: return 2
	return 3


func _process(delta: float) -> void:
	if not is_visible_in_tree() or Settings.reduce_motion():
		return
	_time += delta
	queue_redraw()
	_light.queue_redraw()


func _draw() -> void:
	_draw_pass(false)


## One pass of the picture: the body (`is_light` false) or the light.
func _draw_pass(is_light: bool) -> void:
	if item == null:
		return
	var p := _paint
	p.begin(_light if is_light else self, is_light, size * 0.5, minf(size.x, size.y) / UNITS_PER_SIDE)
	p.tier = tier()
	p.t = _time if p.tier >= 2 and not Settings.reduce_motion() else 0.0
	if not is_light:
		_light.queue_redraw()
	_stage(p)
	match item.slot:
		&"weapon_cell":
			if not is_light:
				_draw_cell()
		&"kill_effect":
			var effect := KillEffects.effect_of(item)
			KillEffectArt.draw(p, effect, KillEffects.colors_for(item, effect))
		&"tracer":
			if not is_light:
				_draw_tracer()
		&"weapon_sight":
			if not is_light:
				_draw_sight()


## The rarity stage behind the picture: a lit backdrop from Rare, slow light
## rays from Epic, gold rays and orbiting sparkles from Legendary.
func _stage(p: IconPaint) -> void:
	if p.tier < 1:
		return
	var rc := CosmeticItem.rarity_color(item.rarity)
	p.bloom(Vector2.ZERO, 1.75, rc, 0.22 + 0.06 * p.tier)
	if p.tier >= 2:
		p.back_rays(Vector2.ZERO, 1.9, Color(rc.lerp(Color.WHITE, 0.3), 0.16), 12, p.t * 0.15, 0.09)
	if p.tier >= 3:
		var gold := Color(1.0, 0.84, 0.4)
		p.back_rays(Vector2.ZERO, 2.1, Color(gold, 0.2), 8, -p.t * 0.1 + 0.2, 0.05)
		for i in 4:
			var a := TAU * i / 4.0 + 0.6 + p.t * 0.35
			var tw := 1.0 if p.t == 0.0 else 0.4 + 0.6 * absf(sin(p.t * 1.7 + i * 1.3))
			p.flare(Vector2(cos(a) * 1.5, sin(a) * 1.15), 0.2, gold.lerp(Color.WHITE, 0.4), 0.0, tw * 0.9)


func _draw_cell() -> void:
	var c := item.color(0, Color(0.3, 0.95, 1.0))
	if item.params.has("animate"):
		c = CellGlow.color_at(String(item.params["animate"]), item.colors, _time)
	c = WeaponCosmetics.cell_glow_color(c)
	var mid := size * 0.5
	for i in 6:
		draw_circle(mid, size.y * (0.42 - i * 0.04), Color(c, 0.06 + i * 0.02))
	var w := size.x * 0.24
	var h := size.y * 0.62
	var body := Rect2(mid - Vector2(w, h) * 0.5, Vector2(w, h))
	var sb := StyleBoxFlat.new()
	sb.bg_color = c.lerp(Color.WHITE, 0.25)
	sb.set_corner_radius_all(int(w * 0.5))
	sb.border_color = Color(UiKit.INK, 0.9)
	sb.set_border_width_all(4)
	draw_style_box(sb, body)
	if _cell_body:
		# The shader draws the glass, its highlight and bands, and the pattern.
		_cell_body.position = body.position + Vector2(4, 4)
		_cell_body.size = body.size - Vector2(8, 8)
		(_cell_body.material as ShaderMaterial).set_shader_parameter("color_a", c)
		(_cell_body.material as ShaderMaterial).set_shader_parameter("aspect", _cell_body.size.y / maxf(_cell_body.size.x, 1.0))
		return
	draw_rect(Rect2(body.position + Vector2(w * 0.28, h * 0.14), Vector2(w * 0.14, h * 0.6)), Color(1, 1, 1, 0.75))
	for k in 2:
		var y := body.position.y + h * (0.33 + k * 0.33)
		draw_line(Vector2(body.position.x + 3, y), Vector2(body.end.x - 3, y), Color(UiKit.INK, 0.8), 5.0)


func _draw_tracer() -> void:
	var style := String(item.params.get("style", "standard"))
	var c0 := item.color(0, Color(0.3, 0.95, 1.0))
	var c1 := item.color(1, c0.lerp(Color.WHITE, 0.5))
	var y := size.y * 0.5
	var x0 := size.x * 0.1
	var x1 := size.x * 0.9
	if style in PATTERN_TRACERS:
		_draw_pattern_tracer(style, c0, c1, y, x0, x1)
		return
	if _draw_set_tracer(style, c0, c1, y, x0, x1):
		return
	if _draw_u24_tracer(style, c0, c1, y, x0, x1):
		return
	var pts := PackedVector2Array()
	match style:
		"helix":
			for strand in 2:
				pts.clear()
				for i in 41:
					var t := i / 40.0
					pts.append(Vector2(lerpf(x0, x1, t), y + sin(t * TAU * 2.0 + strand * PI) * size.y * 0.16))
				draw_polyline(pts, c0 if strand == 0 else c1, 6.0, true)
		"lightning":
			pts.append(Vector2(x0, y))
			for i in range(1, 8):
				pts.append(Vector2(lerpf(x0, x1, i / 8.0), y + (size.y * 0.14 if i % 2 else -size.y * 0.14)))
			pts.append(Vector2(x1, y))
			draw_polyline(pts, Color(c0, 0.45), 14.0, true)
			draw_polyline(pts, c1, 5.0, true)
		"rainbow":
			for i in 12:
				var t := i / 12.0
				draw_line(Vector2(lerpf(x0, x1, t), y), Vector2(lerpf(x0, x1, t + 1.0 / 12.0), y),
					Color.from_hsv(fmod(t * 0.9 + _time * 0.2, 1.0), 0.8, 1.0), 6.0 + t * 12.0)
		"comet":
			for i in 10:
				var t := i / 10.0
				draw_circle(Vector2(lerpf(x0, x1 - size.x * 0.12, t), y), 2.0 + t * 7.0, Color(c0, t))
			draw_circle(Vector2(x1 - size.x * 0.1, y), size.y * 0.13, c1)
			_star(Vector2(x1 - size.x * 0.1, y), size.y * 0.2, Color(c0, 0.9))
		_:
			var c := c0 if style != "standard" else Color(0.3, 0.95, 1.0)
			draw_line(Vector2(x0, y), Vector2(x1, y), Color(c, 0.35), 18.0)
			draw_line(Vector2(x0, y), Vector2(x1, y), c.lerp(Color.WHITE, 0.4), 6.0)
			if style == "sparkle":
				for i in 7:
					var p := Vector2(lerpf(x0, x1, (i + 0.5) / 7.0), y + (size.y * 0.13 if i % 2 else -size.y * 0.1))
					if item.params.get("flakes", false):
						_snowflake(p, 9.0, c1)
					else:
						_star(p, 9.0, c1 if i % 2 else Color.WHITE)


## An optic seen from behind: a lens in a housing with the reticle lit.
func _draw_sight() -> void:
	var c := item.color(0, UiKit.CYAN)
	var mid := size * 0.5
	var r := minf(size.x, size.y) * 0.34
	var housing := StyleBoxFlat.new()
	housing.bg_color = Color("2a2440")
	housing.border_color = Color("4a3b86")
	housing.set_border_width_all(4)
	housing.set_corner_radius_all(int(r * 0.45))
	draw_style_box(housing, Rect2(mid - Vector2(r * 1.25, r * 1.1), Vector2(r * 2.5, r * 2.2)))
	draw_rect(Rect2(mid.x - r * 0.9, mid.y + r * 1.1, r * 1.8, r * 0.35), Color("1b1730"))
	draw_circle(mid, r * 0.92, Color(c, 0.14))
	draw_arc(mid, r * 0.92, 0.0, TAU, 40, Color(c, 0.5), 3.0, true)
	draw_arc(mid, r * 0.42, 0.0, TAU, 28, c, 3.0, true)
	draw_circle(mid, r * 0.11, c.lerp(Color.WHITE, 0.5))
	for k in 4:
		var d := Vector2.RIGHT.rotated(TAU * k / 4.0)
		draw_line(mid + d * r * 0.55, mid + d * r * 0.82, c, 3.0, true)


func _star(p: Vector2, r: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + PI * i / 5.0
		pts.append(p + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, c)


func _heart(p: Vector2, r: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var t := TAU * i / 20.0
		pts.append(p + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * r / 16.0)
	draw_colored_polygon(pts, c)


func _snowflake(p: Vector2, r: float, c: Color) -> void:
	for k in 3:
		var a := PI * k / 3.0
		var d := Vector2(cos(a), sin(a)) * r
		draw_line(p - d, p + d, c, 3.0)


func _confetti_piece(p: Vector2, s: float, c: Color, a: float) -> void:
	var d := Vector2(cos(a), sin(a))
	var n := Vector2(-d.y, d.x)
	draw_colored_polygon(PackedVector2Array([p - d * s - n * s * 0.4, p + d * s - n * s * 0.4, p + d * s + n * s * 0.4, p - d * s + n * s * 0.4]), c)


## The pattern tracers and the bubble stream.
func _draw_pattern_tracer(style: String, c0: Color, c1: Color, y: float, x0: float, x1: float) -> void:
	var h := size.y
	match style:
		"ribbon":
			for i in 24:
				var t0 := i / 24.0
				var t1 := (i + 1) / 24.0
				var w := absf(cos(t0 * TAU * 1.5)) * h * 0.14 + 2.0
				draw_line(Vector2(lerpf(x0, x1, t0), y), Vector2(lerpf(x0, x1, t1), y), c0 if fmod(t0 * 3.0 + 0.25, 1.0) < 0.5 else c1, w)
		"morse":
			var x := x0
			for run in [1, 3, 3, 1, 0, 3, 3, 3, 0, 1, 3]:
				if run > 0:
					var len: float = run * h * 0.05
					draw_line(Vector2(x + h * 0.025, y), Vector2(x + len - h * 0.025, y), c0, h * 0.05)
					draw_circle(Vector2(x + h * 0.025, y), h * 0.025, c0)
					draw_circle(Vector2(x + len - h * 0.025, y), h * 0.025, c0)
					x += len + h * 0.04
				else:
					x += h * 0.08
		"heartbeat":
			var pts := PackedVector2Array()
			for k in 2:
				var bx := lerpf(x0, x1, k * 0.5)
				var seg := (x1 - x0) * 0.5
				for v in [[0.0, 0.0], [0.3, 0.0], [0.36, -0.05], [0.42, 0.0], [0.5, 0.06], [0.56, -0.3], [0.62, 0.15], [0.68, 0.0], [0.8, -0.06], [0.9, 0.0]]:
					pts.append(Vector2(bx + seg * v[0], y + h * v[1]))
			pts.append(Vector2(x1, y))
			draw_polyline(pts, Color(c0, 0.4), 9.0, true)
			draw_polyline(pts, c0.lerp(Color.WHITE, 0.3), 4.0, true)
		"fence":
			for side in [-1.0, 1.0]:
				draw_line(Vector2(x0, y + side * h * 0.12), Vector2(x1, y + side * h * 0.12), c0, 4.0)
			for i in 9:
				var xx := lerpf(x0, x1, (i + 0.5) / 9.0)
				draw_line(Vector2(xx, y - h * 0.12), Vector2(xx, y + h * 0.12), c1, 3.0)
		"bubbles":
			draw_line(Vector2(x0, y), Vector2(x1, y), c0, 3.0)
			for i in 7:
				var p := Vector2(lerpf(x0, x1, (i + 0.5) / 7.0), y - h * (0.08 + 0.08 * float(i % 3)))
				draw_arc(p, h * (0.05 + 0.02 * float(i % 2)), 0.0, TAU, 20, c1 if i % 2 else c0, 2.5, true)
		"neon":
			draw_line(Vector2(x0, y), Vector2(x1, y), Color(c0, 0.25), h * 0.26)
			draw_line(Vector2(x0, y), Vector2(x1, y), c0, h * 0.13)
			draw_line(Vector2(x0, y), Vector2(x1, y), c0.lerp(Color.WHITE, 0.8), h * 0.04)
		"tickets":
			for i in 4:
				var w := (x1 - x0) / 4.0
				var cx := x0 + w * (i + 0.5)
				draw_rect(Rect2(cx - w * 0.47, y - h * 0.11, w * 0.94, h * 0.22), c0)
				draw_rect(Rect2(cx - w * 0.36, y - h * 0.07, w * 0.72, h * 0.14), c1, false, 2.0)
				_star(Vector2(cx, y), h * 0.045, c1)
		"chevrons":
			for i in 5:
				var cx := lerpf(x0, x1, (i + 0.5) / 5.0)
				draw_polyline(PackedVector2Array([Vector2(cx - h * 0.08, y - h * 0.14), Vector2(cx + h * 0.04, y), Vector2(cx - h * 0.08, y + h * 0.14)]), c0, 6.0, true)
		"candy":
			var r := h * 0.08
			draw_line(Vector2(x0, y), Vector2(x1, y), c1, r * 2.0)
			var x2 := x0
			while x2 < x1 - r:
				draw_colored_polygon(PackedVector2Array([Vector2(x2, y + r), Vector2(x2 + r, y + r), Vector2(minf(x2 + r * 2.0, x1), y - r), Vector2(minf(x2 + r, x1), y - r)]), c0)
				x2 += r * 2.6


## The tracers that match a finish (Insert Coin, Kintsugi, Koi Pond). False
## for any other style.
func _draw_set_tracer(style: String, c0: Color, c1: Color, y: float, x0: float, x1: float) -> bool:
	var h := size.y
	match style:
		"pixels":
			var s := h * 0.09
			var n := int((x1 - x0) / s)
			for i in n:
				for row in 3:
					var keep := row == 1 and i % 7 != 3 or row != 1 and (i * 5 + row * 3) % 7 < 2
					if keep:
						draw_rect(Rect2(x0 + i * s + 1.0, y + (row - 1.5) * s + 1.0, s - 2.0, s - 2.0), c0 if (i + row) % 3 else c1)
		"gold_seam":
			var pts := PackedVector2Array()
			for i in 9:
				pts.append(Vector2(lerpf(x0, x1, i / 8.0), y + (h * 0.1 if i % 2 else -h * 0.08) * (0.4 + 0.6 * float(i % 3) / 2.0)))
			draw_polyline(pts, Color(c1, 0.5), 10.0, true)
			draw_polyline(pts, c0, 5.0, true)
			draw_polyline(pts, Color(1.0, 0.97, 0.85), 2.0, true)
		"koi":
			var pts := PackedVector2Array()
			for i in 25:
				var t := i / 24.0
				pts.append(Vector2(lerpf(x0, x1 - h * 0.1, t), y + sin(t * TAU * 1.5) * h * 0.1))
			for i in 24:
				draw_line(pts[i], pts[i + 1], c0 if i % 8 < 4 else c1, h * 0.09 * (0.5 + 0.5 * sin(PI * minf(1.0, (i + 2) / 20.0))))
			var head := pts[24]
			draw_circle(head, h * 0.05, c0)
			draw_colored_polygon(PackedVector2Array([pts[0], pts[0] + Vector2(-h * 0.08, -h * 0.07), pts[0] + Vector2(-h * 0.08, h * 0.07)]), c1)
		_:
			return false
	return true


## The update-24 pattern tracers (film, zigzag, synthwave, stars, fireflies,
## bunting). False for any other style.
func _draw_u24_tracer(style: String, c0: Color, c1: Color, y: float, x0: float, x1: float) -> bool:
	var h := size.y
	match style:
		"film":
			draw_rect(Rect2(x0, y - h * 0.15, x1 - x0, h * 0.3), c0.darkened(0.75))
			var fw := (x1 - x0) / 4.0
			for i in 4:
				draw_rect(Rect2(x0 + fw * i + 3.0, y - h * 0.08, fw - 6.0, h * 0.16), c1.lerp(c0, float(i % 2) * 0.3))
			var n := int((x1 - x0) / (h * 0.07))
			for i in n:
				for side in [-1.0, 1.0]:
					draw_rect(Rect2(x0 + i * h * 0.07 + h * 0.015, y + side * h * 0.115 - h * 0.015, h * 0.03, h * 0.03), Color(1, 1, 1, 0.85))
		"zigzag":
			var pts := PackedVector2Array()
			for i in 11:
				pts.append(Vector2(lerpf(x0, x1, i / 10.0), y + (h * 0.12 if i % 2 else -h * 0.12)))
			for i in 10:
				draw_line(pts[i], pts[i + 1], c0 if i % 2 == 0 else c1, h * 0.08, true)
		"synthwave":
			var pts := PackedVector2Array()
			for i in 41:
				var t := i / 40.0
				pts.append(Vector2(lerpf(x0, x1, t), y + sin(t * TAU * 2.0) * h * 0.14 * minf(1.0, t * 4.0)))
			draw_polyline(pts, Color(c0, 0.35), 12.0, true)
			draw_polyline(pts, c0, 5.0, true)
			draw_polyline(pts, c1.lerp(Color.WHITE, 0.5), 2.0, true)
		"stars":
			draw_line(Vector2(x0, y), Vector2(x1, y), Color(c0, 0.35), 3.0)
			for i in 6:
				_star(Vector2(lerpf(x0, x1, (i + 0.5) / 6.0), y), h * 0.09, c0 if i % 2 == 0 else c1)
		"fireflies":
			draw_line(Vector2(x0, y), Vector2(x1, y), Color(c0, 0.3), 2.0)
			for i in 8:
				var p := Vector2(lerpf(x0, x1, (i + 0.5) / 8.0), y + sin(i * 2.3) * h * 0.12)
				draw_circle(p, h * 0.07, Color(c0, 0.25))
				draw_circle(p, h * 0.03, c1.lerp(Color.WHITE, 0.5))
		"bunting":
			var top := y - h * 0.1
			draw_line(Vector2(x0, top), Vector2(x1, top), Color(0.95, 0.92, 0.85), 2.0)
			var fw := (x1 - x0) / 7.0
			for i in 7:
				var fx := x0 + fw * i
				var col: Color = [c0, c1, Color.WHITE][i % 3]
				draw_colored_polygon(PackedVector2Array([Vector2(fx + 2.0, top), Vector2(fx + fw - 2.0, top), Vector2(fx + fw * 0.5, top + h * 0.26)]), col)
		_:
			return false
	return true
