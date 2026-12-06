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
## How often a moving icon redraws (frames per second); each icon starts at
## its own phase so a tray of them spreads the work over frames.
const ANIM_FPS := 15.0

var item: CosmeticItem
var _time := 0.0
## A cell with a moving pattern (params.fx) draws its body with a shader.
var _cell_body: ColorRect
## The additive light pass, drawn over the body.
var _light: Control
## A cell's caps, drawn over its glass (body pass on top of the shader).
var _front: Control
## A sight's lens view.
var _lens: SightPreview
var _paint := IconPaint.new()
## Time since the last redraw of a moving icon.
var _since := 0.0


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
	_since = randf() / ANIM_FPS
	if item and item.slot == &"weapon_cell":
		_cell_body = ColorRect.new()
		_cell_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = WeaponCosmetics.shader(CELL_ICON_SHADER)
		m.set_shader_parameter("fx", int(WeaponCosmetics.CELL_FX.get(String(item.params.get("fx", "")), 0)))
		m.set_shader_parameter("color_b", WeaponCosmetics.cell_glow_color(item.color(1, Color.WHITE)))
		_cell_body.material = m
		add_child(_cell_body)
		_front = Control.new()
		_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_front.draw.connect(_draw_cell_front)
		add_child(_front)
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


func _ready() -> void:
	# Processing starts here: a _process override would switch it back on at ready.
	set_process(alive())


func _process(delta: float) -> void:
	_time += delta
	_since += delta
	if _since < 1.0 / ANIM_FPS or not _on_screen():
		return
	var still := Settings.reduce_motion()
	if still and _paint.t == 0.0:
		return
	_since = 0.0
	queue_redraw()


## True while some of the icon is inside the window (a scrolled-away card stays still).
func _on_screen() -> bool:
	return is_visible_in_tree() and get_viewport_rect().intersects(get_global_rect())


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
		if _front:
			_front.queue_redraw()
	_stage(p)
	match item.slot:
		&"weapon_cell":
			_draw_cell(p)
		&"kill_effect":
			var effect := KillEffects.effect_of(item)
			KillEffectArt.draw(p, effect, KillEffects.colors_for(item, effect))
		&"tracer":
			var c0 := item.color(0, Color(0.3, 0.95, 1.0))
			TracerArt.draw(p, String(item.params.get("style", "standard")), c0, item.color(1, c0.lerp(Color.WHITE, 0.5)), bool(item.params.get("flakes", false)))
		&"weapon_sight":
			_draw_sight(p)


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


## The cell's liquid colour now (animated cells cycle while alive).
func _cell_color(t: float) -> Color:
	var c := item.color(0, Color(0.3, 0.95, 1.0))
	if item.params.has("animate"):
		var anim := String(item.params["animate"])
		# A still lub-dub cell shows its beat, not the pause between.
		c = CellGlow.color_at(anim, item.colors, t if t > 0.0 or anim != "lubdub" else 0.05)
	return WeaponCosmetics.cell_glow_color(c)


## Units of the cell: the glass tube's half width and half height.
const CELL_HALF := Vector2(0.44, 0.9)


## A cell: a glass tube of liquid light (the shader) behind its caps
## (_draw_cell_front), glowing on the card.
func _draw_cell(p: IconPaint) -> void:
	var c := _cell_color(p.t)
	p.bloom(Vector2.ZERO, 1.7, c, 0.5)
	p.bloom(Vector2(0, 0.15), 1.05, c, 0.55)
	p.ground(Vector2(0.05, 1.3), 0.7, 0.13, 0.55)
	# The tube's outline and shadow, under the glass.
	p.shape(IconPaint.rect(Vector2.ZERO, CELL_HALF + Vector2(0.06, 0.0), 0.05), Color(0.1, 0.08, 0.2), 0.0, 1.0, 1.0)
	if not p.light:
		var top_left := p.px(-CELL_HALF)
		_cell_body.position = top_left
		_cell_body.size = p.px(CELL_HALF) - top_left
		var m := _cell_body.material as ShaderMaterial
		m.set_shader_parameter("color_a", c)
		m.set_shader_parameter("clock", p.t)
		m.set_shader_parameter("aspect", _cell_body.size.y / maxf(_cell_body.size.x, 1.0))
		m.set_shader_parameter("level", 0.8)
	p.glow(Vector2(0, 0.2), 1.1, c, 0.35 + 0.1 * p.tier)
	if p.tier >= 2:
		var tw := 1.0 if p.t == 0.0 else 0.4 + 0.6 * absf(sin(p.t * 2.4))
		p.flare(Vector2(-0.22, -0.35), 0.3, Color.WHITE, 0.0, tw)
		p.flare(Vector2(0.18, 0.5), 0.2, c.lerp(Color.WHITE, 0.5), 0.0, 1.0 - tw * 0.6)
	if p.tier >= 3:
		for i in 3:
			var a := p.t * 0.9 + TAU * i / 3.0
			p.flare(Vector2(cos(a) * 0.75, sin(a) * 0.35 - 0.1 + 0.25 * i - 0.25), 0.16, Color(1.0, 0.9, 0.6), 0.0, 0.8)


## The caps over the cell's glass: steel for Common and Rare, chrome trimmed
## in the cell's colour for Epic, gold from Legendary.
func _draw_cell_front() -> void:
	var p := _paint
	p.begin(_front, false, size * 0.5, minf(size.x, size.y) / UNITS_PER_SIDE)
	p.tier = tier()
	p.t = _time if p.tier >= 2 and not Settings.reduce_motion() else 0.0
	var c := _cell_color(p.t)
	var metal := Color(0.55, 0.57, 0.7)
	if p.tier == 2:
		metal = Color(0.82, 0.86, 0.96)
	elif p.tier >= 3:
		metal = Color(1.0, 0.76, 0.28)
	p.stroke(PackedVector2Array([Vector2(-CELL_HALF.x - 0.01, -CELL_HALF.y), Vector2(-CELL_HALF.x - 0.01, CELL_HALF.y)]), IconPaint.INK, IconPaint.OUTLINE)
	p.stroke(PackedVector2Array([Vector2(CELL_HALF.x + 0.01, -CELL_HALF.y), Vector2(CELL_HALF.x + 0.01, CELL_HALF.y)]), IconPaint.INK, IconPaint.OUTLINE)
	for side in [-1.0, 1.0]:
		var y: float = side * (CELL_HALF.y + 0.12)
		var cap := IconPaint.rect(Vector2(0, y), Vector2(0.54, 0.17), 0.08)
		p.shape(cap, metal, 1.0, 1.0, 0.8)
		for k in 2:
			var ry: float = y + (k - 0.5) * 0.12
			p.fill(IconPaint.rect(Vector2(0, ry), Vector2(0.5, 0.018)), Color(IconPaint.INK, 0.35))
		if p.tier >= 2:
			p.fill(IconPaint.rect(Vector2(0, y - side * 0.17), Vector2(0.48, 0.025)), c.lightened(0.3))
	var nub := IconPaint.rect(Vector2(0, -CELL_HALF.y - 0.35), Vector2(0.17, 0.08), 0.04)
	p.shape(nub, metal.darkened(0.1), 0.8, 1.0, 0.0)
	if p.tier >= 3:
		p.shape(IconPaint.star_pts(Vector2(0, CELL_HALF.y + 0.12), 0.11, 5, 0.45), Color(1.0, 0.95, 0.75), 0.6, 0.6, 0.0)


## A sight: its lens view (SightPreview) in a round eyepiece.
func _draw_sight(p: IconPaint) -> void:
	if _lens == null:
		_lens = SightPreview.new(item)
		add_child(_lens)
		move_child(_lens, 0)
	var half := Vector2(1.35, 1.1)
	p.shape(IconPaint.rect(Vector2(0, 0.05), half + Vector2(0.1, 0.1), 0.3), Color(0.16, 0.13, 0.28), 0.4, 1.0, 1.0)
	if not p.light:
		_lens.position = p.px(-half)
		_lens.size = p.px(half) - _lens.position
