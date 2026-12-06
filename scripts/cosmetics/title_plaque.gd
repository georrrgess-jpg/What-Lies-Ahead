class_name TitlePlaque
extends MarginContainer
## A title's name plate, made per rarity (the Rarity Code for titles: Common
## plain lettering, Rare a coloured plate, Epic and up more): Common is bare
## lettering; Rare and Epic an enamel plate in the rarity colour with a
## bright rim and four rivets; Legendary a gold foil plate with a bevel and
## dark engraved lettering; Mastery a dark plate with cyan chevron ends;
## Mythic a plate in the animated red-gold flow (MythicFx). Epic lettering
## breathes, and a light sweeps across Legendary foil every few seconds (both
## still with Reduce motion on).
##
##   var plate := TitlePlaque.make(item, 30, 148.0)   # font size, lettering width

const GOLD_LIGHT := Color(1.0, 0.93, 0.62)
const GOLD := Color(1.0, 0.76, 0.24)
const GOLD_DEEP := Color(0.72, 0.45, 0.08)
const ENGRAVE := Color(0.25, 0.12, 0.02)
## Seconds between two sweeps of light across Legendary foil.
const SWEEP_EVERY := 4.5

var rarity := 0
var label: Label


static func make(item: CosmeticItem, font_size: int, width: float) -> TitlePlaque:
	var p := TitlePlaque.new()
	p.rarity = int(item.rarity)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad_x := 0 if p.rarity == CosmeticItem.Rarity.COMMON else 10
	var pad_y := 0 if p.rarity == CosmeticItem.Rarity.COMMON else 8
	p.add_theme_constant_override("margin_left", pad_x)
	p.add_theme_constant_override("margin_right", pad_x)
	p.add_theme_constant_override("margin_top", pad_y)
	p.add_theme_constant_override("margin_bottom", pad_y + 2)
	var colour := CosmeticItem.rarity_color(item.rarity).lerp(Color.WHITE, 0.35)
	if p.rarity == CosmeticItem.Rarity.COMMON:
		colour = UiKit.CREAM.darkened(0.08)
	elif p.rarity != CosmeticItem.Rarity.MASTERY:
		colour = UiKit.CREAM
	var l := UiKit.sign_label(item.display_name.to_upper(), font_size, colour)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.add_theme_constant_override("line_spacing", -8)
	l.custom_minimum_size = Vector2(width - pad_x * 2.0, 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if p.rarity == CosmeticItem.Rarity.LEGENDARY:
		# Engraved into the foil: dark lettering with a light lip.
		l.add_theme_color_override("font_color", ENGRAVE)
		l.add_theme_color_override("font_outline_color", Color(GOLD_LIGHT, 0.9))
		l.add_theme_constant_override("outline_size", 3)
		l.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0.0))
	p.add_child(l)
	p.label = l
	if MythicFx.is_mythic(item):
		# The flow takes the plate; the lettering keeps its own material.
		p.material = MythicFx.material()
	return p


func _ready() -> void:
	var animated := rarity == CosmeticItem.Rarity.EPIC or rarity == CosmeticItem.Rarity.LEGENDARY
	set_process(animated and not Settings.reduce_motion())


func _process(_delta: float) -> void:
	if rarity == CosmeticItem.Rarity.EPIC:
		var k := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0025)
		label.self_modulate = Color.WHITE.lerp(Color(1.25, 1.15, 1.35), k)
	else:
		queue_redraw()


## The sweep of light across Legendary foil `r`: a slanted bright band.
func _draw_sweep(r: Rect2) -> void:
	if not is_processing():
		return
	var k := fmod(Time.get_ticks_msec() / 1000.0 / SWEEP_EVERY, 1.0) * 1.8 - 0.4
	var x := r.position.x + r.size.x * k
	var lean := r.size.y * 0.5
	var w := 14.0
	var pts := PackedVector2Array([Vector2(x + lean, r.position.y), Vector2(x + lean + w, r.position.y),
		Vector2(x + w, r.end.y), Vector2(x, r.end.y)])
	for i in pts.size():
		pts[i].x = clampf(pts[i].x, r.position.x + 4.0, r.end.x - 4.0)
	if pts[1].x - pts[0].x < 1.0 and pts[2].x - pts[3].x < 1.0:
		return
	draw_colored_polygon(pts, Color(1, 1, 0.92, 0.5))


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var c: Control = self
	match rarity:
		CosmeticItem.Rarity.COMMON:
			return
		CosmeticItem.Rarity.LEGENDARY:
			_shadow(c, r)
			c.draw_style_box(_box(GOLD_DEEP.darkened(0.45), 9), r)
			var foil := r.grow(-2.0)
			_gradient(c, foil, GOLD_LIGHT, GOLD.darkened(0.05), 7.0)
			# The bevel: a bright lip at the top, a darker one at the bottom.
			c.draw_line(foil.position + Vector2(8, 2), Vector2(foil.end.x - 8, foil.position.y + 2), Color(1, 1, 0.9, 0.9), 2.0)
			c.draw_line(Vector2(foil.position.x + 8, foil.end.y - 2), foil.end - Vector2(8, 2), Color(GOLD_DEEP, 0.9), 2.0)
			_draw_sweep(foil.grow(-1.0))
			var inner := foil.grow(-4.0)
			c.draw_style_box(_outline(Color(GOLD_DEEP, 0.7), 5, 1), inner)
			_rivets(c, foil, Color(0.98, 0.86, 0.5), GOLD_DEEP)
		CosmeticItem.Rarity.MASTERY:
			var cyan := CosmeticItem.rarity_color(rarity)
			_shadow(c, r)
			var pts := _chevron_plate(r)
			c.draw_colored_polygon(pts, Color(0.04, 0.12, 0.18))
			pts.append(pts[0])
			c.draw_polyline(pts, cyan, 2.0, true)
			var inner := _chevron_plate(r.grow(-4.0))
			inner.append(inner[0])
			c.draw_polyline(inner, Color(cyan, 0.4), 1.0, true)
		CosmeticItem.Rarity.MYTHIC:
			_shadow(c, r)
			c.draw_style_box(_box(Color(0.1, 0.02, 0.05), 9), r)
			# Bright, so the Mythic flow takes it (dark pixels keep their colour).
			c.draw_style_box(_outline(Color.WHITE, 8, 3), r.grow(-1.0))
			var enamel := r.grow(-5.0)
			c.draw_style_box(_box(Color(0.32, 0.05, 0.1), 5), enamel)
			_rivets(c, r.grow(-1.0), Color.WHITE, Color(0.1, 0.02, 0.05))
		_:
			# Enamel in the rarity colour, a bright metal rim and rivets.
			var col := CosmeticItem.rarity_color(rarity)
			var rim := Color(0.86, 0.9, 1.0) if rarity == CosmeticItem.Rarity.RARE else col.lerp(Color.WHITE, 0.55)
			_shadow(c, r)
			c.draw_style_box(_box(UiKit.INK, 9), r)
			c.draw_style_box(_box(rim, 8), r.grow(-1.5))
			var enamel := r.grow(-4.0)
			_gradient(c, enamel, col.darkened(0.15), col.darkened(0.6), 6.0)
			c.draw_line(enamel.position + Vector2(7, 1.5), Vector2(enamel.end.x - 7, enamel.position.y + 1.5), Color(1, 1, 1, 0.35), 1.5)
			_rivets(c, r.grow(-1.5), rim, UiKit.INK)


func _shadow(c: Control, r: Rect2) -> void:
	c.draw_style_box(_box(Color(0, 0, 0, 0.35), 10), Rect2(r.position + Vector2(0, 3), r.size))


## Four rivets just inside the corners of `r`.
func _rivets(c: Control, r: Rect2, light: Color, dark: Color) -> void:
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at: Vector2 = r.position + Vector2(6.5, 6.5) + (r.size - Vector2(13, 13)) * corner
		c.draw_circle(at, 2.8, dark)
		c.draw_circle(at, 2.0, light)
		c.draw_circle(at + Vector2(-0.6, -0.6), 0.9, Color(1, 1, 1, 0.9))


## A vertical gradient from `top` to `bottom` filling `r` (rounded by `radius`).
func _gradient(c: Control, r: Rect2, top: Color, bottom: Color, radius: float) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var steps := 4
	# Top edge (rounded corners), then the bottom edge back.
	for i in steps + 1:
		var a := PI + (PI * 0.5) * i / steps
		pts.append(r.position + Vector2(radius, radius) + Vector2(cos(a), sin(a)) * radius)
	for i in steps + 1:
		var a := -PI * 0.5 + (PI * 0.5) * i / steps
		pts.append(Vector2(r.end.x - radius, r.position.y + radius) + Vector2(cos(a), sin(a)) * radius)
	for i in steps + 1:
		var a := (PI * 0.5) * i / steps
		pts.append(r.end - Vector2(radius, radius) + Vector2(cos(a), sin(a)) * radius)
	for i in steps + 1:
		var a := PI * 0.5 + (PI * 0.5) * i / steps
		pts.append(Vector2(r.position.x + radius, r.end.y - radius) + Vector2(cos(a), sin(a)) * radius)
	for p in pts:
		cols.append(top.lerp(bottom, clampf((p.y - r.position.y) / maxf(r.size.y, 1.0), 0.0, 1.0)))
	c.draw_polygon(pts, cols)


## A plate with pointed (chevron) ends filling `r`.
func _chevron_plate(r: Rect2) -> PackedVector2Array:
	var tip := minf(r.size.y * 0.5, 12.0)
	var mid := r.position.y + r.size.y * 0.5
	return PackedVector2Array([Vector2(r.position.x + tip, r.position.y), Vector2(r.end.x - tip, r.position.y),
		Vector2(r.end.x, mid), Vector2(r.end.x - tip, r.end.y), Vector2(r.position.x + tip, r.end.y), Vector2(r.position.x, mid)])


static func _box(fill: Color, radius: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.set_corner_radius_all(radius)
	b.anti_aliasing = true
	return b


static func _outline(col: Color, radius: int, width: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.draw_center = false
	b.border_color = col
	b.set_border_width_all(width)
	b.set_corner_radius_all(radius)
	return b
