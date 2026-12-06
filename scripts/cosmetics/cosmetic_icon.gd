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
			var c0 := item.color(0, Color(0.3, 0.95, 1.0))
			TracerArt.draw(p, String(item.params.get("style", "standard")), c0, item.color(1, c0.lerp(Color.WHITE, 0.5)), bool(item.params.get("flakes", false)))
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
