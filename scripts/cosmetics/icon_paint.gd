class_name IconPaint
extends RefCounted
## The drawing kit of the premium cosmetic icons (CosmeticIcon): glossy,
## outlined shapes with a body gradient, a specular highlight and a soft drop
## shadow, and additive light (glows, flares, beams) for anything that shines.
##
## An icon is drawn in two passes over the same calls: the body pass on the
## icon itself (normal blending) and the light pass on a child drawn on top
## with additive blending. Every call draws in only one of them (body calls in
## the body pass, `glow`, `flare`, `beam` and the other light calls in the
## light pass), so a picture is written once as one list of calls.
##
## Coordinates are in units: the origin is the icon's centre and one unit is
## `unit` pixels (about a third of the icon's short side), y down. push() and
## pop() move, turn and scale a local frame. Widths are in units too.

const INK := Color("120c2e")
## Outline width, in units at scale 1.
const OUTLINE := 0.075
## Where the light comes from (top left): the side gradients brighten.
const LIGHT_DIR := Vector2(-0.45, -1.0)

## The canvas item this pass draws on.
var ci: CanvasItem
## True in the additive light pass, false in the body pass.
var light := false
## The animation clock in seconds (still icons keep it at 0).
var t := 0.0
## How rich the picture is: 0 Common, 1 Rare, 2 Epic, 3 Legendary and up.
var tier := 0
## Pixels per unit at scale 1.
var unit := 40.0
## The icon's centre in pixels.
var centre := Vector2.ZERO

var _m := Transform2D.IDENTITY
var _k := 1.0
var _stack: Array = []

static var _textures := {}


## Starts a pass on `target`.
func begin(target: CanvasItem, is_light: bool, mid: Vector2, px_per_unit: float) -> void:
	ci = target
	light = is_light
	centre = mid
	unit = px_per_unit
	_stack.clear()
	_m = Transform2D(0.0, Vector2(unit, unit), 0.0, centre)
	_k = unit


## Moves the local frame to `at`, turned by `rot` radians and scaled by `s`.
func push(at: Vector2, rot := 0.0, s := 1.0) -> void:
	_stack.append([_m, _k])
	_m = _m * Transform2D(rot, Vector2(s, s), 0.0, at)
	_k *= s


## Squashes the local frame (x and y scale), for ellipses and spins.
func push_scaled(at: Vector2, rot: float, sc: Vector2) -> void:
	_stack.append([_m, _k])
	_m = _m * Transform2D(rot, sc, 0.0, at)
	_k *= sqrt(absf(sc.x * sc.y))


func pop() -> void:
	var top: Array = _stack.pop_back()
	_m = top[0]
	_k = top[1]


## A point in pixels.
func px(v: Vector2) -> Vector2:
	return _m * v


func pxs(pts: PackedVector2Array) -> PackedVector2Array:
	return _m * pts


## Pixels per unit in the current frame.
func k() -> float:
	return _k


# --- shapes (in units) ---------------------------------------------------------

static func circle(c: Vector2, rad: float, n := 36) -> PackedVector2Array:
	return Transform2D(0.0, Vector2(rad, rad), 0.0, c) * _unit_circle(n)


static func ellipse(c: Vector2, rx: float, ry: float, rot := 0.0, n := 36) -> PackedVector2Array:
	return Transform2D(rot, Vector2(rx, ry), 0.0, c) * _unit_circle(n)


static var _circles := {}


## A unit circle of n points (cached: icons redraw often).
static func _unit_circle(n: int) -> PackedVector2Array:
	if not _circles.has(n):
		var out := PackedVector2Array()
		for i in n:
			out.append(Vector2(cos(TAU * i / n), sin(TAU * i / n)))
		_circles[n] = out
	return _circles[n]


static func rect(c: Vector2, half: Vector2, corner := 0.0, rot := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	if corner <= 0.0:
		for v in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			out.append(c + (half * v).rotated(rot))
		return out
	var rr := minf(corner, minf(half.x, half.y))
	for q in 4:
		var sgn: Vector2 = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][q]
		var cc := (half - Vector2(rr, rr)) * sgn
		for i in 6:
			var a := PI * 0.5 * q + PI * 0.5 * i / 5.0
			out.append(c + (cc + Vector2(cos(a), sin(a)) * rr).rotated(rot))
	return out


static func star_pts(c: Vector2, rad: float, points := 5, inner := 0.45, rot := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points * 2:
		var a := -PI * 0.5 + rot + PI * i / points
		out.append(c + Vector2(cos(a), sin(a)) * (rad if i % 2 == 0 else rad * inner))
	return out


static func heart_pts(c: Vector2, rad: float, rot := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		var v := Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)))
		out.append(c + (v / 16.0 * rad + Vector2(0, -rad * 0.1)).rotated(rot))
	return out


## A wavy ribbon of width `w` along `path` (a band, for streamers and trails).
static func band(path: PackedVector2Array, w0: float, w1 := -1.0) -> PackedVector2Array:
	if w1 < 0.0:
		w1 = w0
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := path.size()
	for i in n:
		var a := path[maxi(i - 1, 0)]
		var b := path[mini(i + 1, n - 1)]
		var nrm := (b - a).normalized().orthogonal()
		var w := lerpf(w0, w1, float(i) / maxf(n - 1, 1)) * 0.5
		left.append(path[i] + nrm * w)
		right.append(path[i] - nrm * w)
	right.reverse()
	return left + right


# --- body pass -------------------------------------------------------------------

## A gradient fill from `c0` to `c1` along `dir`; no outline.
func fill(pts: PackedVector2Array, c0: Color, c1 := Color(0, 0, 0, -1), dir := Vector2.DOWN) -> void:
	if light or pts.size() < 3:
		return
	if c1.a < 0.0:
		c1 = c0
	var d := (_m.basis_xform(dir)).normalized()
	var whole := pxs(pts)
	var span := _span(whole, d)
	for p: PackedVector2Array in _valid(whole):
		_grad(p, d, span, c0, c1)
		# A hairline in the fill's colours smooths the polygon's stepped edge.
		var ring := p.duplicate()
		ring.append(p[0])
		ci.draw_polyline(ring, c0.lerp(c1, 0.5), 1.0, true)


## The extent of `p` along `d` (min, max), from up to 16 of its points.
static func _span(p: PackedVector2Array, d: Vector2) -> Vector2:
	var lo := INF
	var hi := -INF
	var step := maxi(1, p.size() / 16)
	for i in range(0, p.size(), step):
		var x := p[i].dot(d)
		lo = minf(lo, x)
		hi = maxf(hi, x)
	return Vector2(lo, hi)


## Fills `p` (pixels) with a linear gradient from c0 to c1 along `d` over `span`,
## with native calls only where the colours allow it (icons redraw often).
func _grad(p: PackedVector2Array, d: Vector2, span: Vector2, c0: Color, c1: Color) -> void:
	var w := maxf(span.y - span.x, 0.001)
	if c0.is_equal_approx(c1):
		ci.draw_colored_polygon(p, c0)
		return
	var same_rgb := is_equal_approx(c0.r, c1.r) and is_equal_approx(c0.g, c1.g) and is_equal_approx(c0.b, c1.b)
	if same_rgb or (c0.a >= 0.999 and c1.a >= 0.999):
		# u runs 0 at c0 to 1 at c1; the ramp texture's alpha is 1 - u'.
		var a0 := 1.0
		var a1 := 0.0
		var tint := c0
		if same_rgb:
			var top := maxf(c0.a, c1.a)
			if top <= 0.001:
				return
			a0 = c0.a / top
			a1 = c1.a / top
			tint = Color(c0, top)
		else:
			ci.draw_colored_polygon(p, c1)
		# texture alpha(v) = 1 - v; want alpha = a0 + (a1 - a0) u, so v = (1 - a0) + (a0 - a1) u.
		var k := (a0 - a1) / w
		var xf := Transform2D(Vector2(d.x * k, 0.0), Vector2(d.y * k, 0.0), Vector2((1.0 - a0) - span.x * k, 0.5))
		ci.draw_polygon(p, PackedColorArray([tint]), xf * p, ramp_texture())
		return
	var cols := PackedColorArray()
	for v in p:
		cols.append(c0.lerp(c1, clampf((v.dot(d) - span.x) / w, 0.0, 1.0)))
	ci.draw_polygon(p, cols)


## `p` as polygons that triangulate: a self-crossing outline is untangled,
## a speck is dropped.
static func _valid(p: PackedVector2Array) -> Array:
	if _speck(p):
		return []
	if not Geometry2D.triangulate_polygon(p).is_empty():
		return [p]
	var out := []
	for part in Geometry2D.offset_polygon(p, 0.01):
		if part.size() >= 3 and not _speck(part) and not Geometry2D.triangulate_polygon(part).is_empty():
			out.append(part)
	return out


## True for a polygon under a pixel or two across: nothing to see, and too
## small to triangulate reliably.
static func _speck(p: PackedVector2Array) -> bool:
	var sx := _span(p, Vector2.RIGHT)
	var sy := _span(p, Vector2.DOWN)
	return sx.y - sx.x < 1.5 or sy.y - sy.x < 1.5


## An outline line along `pts` (closed with `closed`).
func stroke(pts: PackedVector2Array, col: Color, w: float, closed := false) -> void:
	if light or pts.size() < 2:
		return
	var p := pxs(pts)
	if closed:
		p.append(p[0])
	ci.draw_polyline(p, col, maxf(w * _k, 1.0), true)


## A soft dark ellipse on the ground below a thing.
func ground(c: Vector2, rx: float, ry: float, a := 0.5) -> void:
	if light:
		return
	var p := px(c)
	var s := Vector2(rx, ry) * _k * 2.0
	ci.draw_texture_rect(soft_texture(), Rect2(p - s, s * 2.0), false, Color(INK, a))


## A soft glow behind things (normal blending): halos and backdrops.
func bloom(c: Vector2, rad: float, col: Color, a := 0.5) -> void:
	if light:
		return
	var p := px(c)
	var s := rad * _k
	ci.draw_texture_rect(glow_texture(), Rect2(p - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(col, col.a * a))


## A glossy, outlined shape: a drop shadow, a body gradient lit from the top
## left, a specular highlight across its upper part and a dark outline.
## `gloss` scales the highlight (0 = matte).
func shape(pts: PackedVector2Array, col: Color, gloss := 1.0, outline := 1.0, shadow := 1.0) -> void:
	if light or pts.size() < 3:
		return
	var whole := pxs(pts)
	for p: PackedVector2Array in _valid(whole):
		_shape_part(p, whole, col, gloss, outline, shadow)


func _shape_part(p: PackedVector2Array, whole: PackedVector2Array, col: Color, gloss: float, outline: float, shadow: float) -> void:
	var ow := maxf(OUTLINE * _k * outline, 1.2) if outline > 0.0 else 0.0
	if shadow > 0.0:
		ci.draw_colored_polygon(Transform2D(0.0, Vector2(0.05, 0.11) * unit) * p, Color(INK, 0.38 * shadow))
	var d := -LIGHT_DIR.normalized()
	_grad(p, d, _span(whole, d), col.lightened(0.3), col.darkened(0.35))
	if gloss > 0.0 and p.size() > 3:
		_gloss(p, gloss)
	var ring := p.duplicate()
	ring.append(p[0])
	if ow > 0.0:
		ring.append(p[1])
		ci.draw_polyline(ring, INK, ow, true)
	else:
		ci.draw_polyline(ring, col, 1.0, true)


## The white sheen over the upper left of shape `p` (pixels).
func _gloss(p: PackedVector2Array, amount: float) -> void:
	var box := Rect2(p[0], Vector2.ZERO)
	var step := maxi(1, p.size() / 16)
	for i in range(0, p.size(), step):
		box = box.expand(p[i])
	if box.size.x < 7.0 or box.size.y < 7.0:
		return
	# The shape shrunk toward its middle keeps the sheen off the outline.
	var mid := box.get_center()
	var inner := Transform2D(0.0, Vector2(0.84, 0.84), 0.0, mid * 0.16) * p
	var lens := ellipse(box.position + box.size * Vector2(0.38, 0.2), box.size.x * 0.52, box.size.y * 0.36, -0.25, 28)
	for part in Geometry2D.intersect_polygons(inner, lens):
		if part.size() < 3 or Geometry2D.triangulate_polygon(part).is_empty():
			continue
		_grad(part, Vector2.DOWN, _span(part, Vector2.DOWN), Color(1, 1, 1, 0.62 * amount), Color(1, 1, 1, 0.04 * amount))


## A glossy ball: shadowed sphere shading, a specular spot and a rim of
## bounced light.
func ball(c: Vector2, rad: float, col: Color, gloss := 1.0, outline := 1.0, shadow := 1.0) -> void:
	if light:
		return
	if rad * _k < 2.5:
		# Too small to shade: a plain dot.
		ci.draw_circle(px(c), maxf(rad * _k, 0.8), col.lightened(0.2), true, -1.0, true)
		return
	shape(circle(c, rad, 40), col, 0.0, outline, shadow)
	var p := px(c)
	var s := rad * _k
	# The sphere's shading, mapped onto the disc (the texture's corners stay off it).
	var disc := pxs(circle(c, rad, 40))
	var to_uv := Transform2D(0.0, Vector2.ONE / (2.0 * s), 0.0, Vector2(0.5, 0.5) - p / (2.0 * s))
	ci.draw_polygon(disc, PackedColorArray([Color(1, 1, 1, 0.85)]), to_uv * disc, sphere_texture())
	if gloss > 0.0:
		var hl := ellipse(c + Vector2(-0.36, -0.42) * rad, rad * 0.34, rad * 0.2, -0.65, 20)
		fill(hl, Color(1, 1, 1, 0.85 * gloss), Color(1, 1, 1, 0.35 * gloss))
		ci.draw_circle(px(c + Vector2(0.42, 0.42) * rad), maxf(s * 0.1, 1.0), Color(col.lightened(0.6), 0.55 * gloss), true, -1.0, true)
	if outline > 0.0:
		stroke(circle(c, rad, 40), INK, OUTLINE * outline, true)


## Text centred on `c` (units), `size` units high, with a dark outline and a
## lighter top half.
func text(s: String, c: Vector2, size: float, col: Color, edge := INK, rot := 0.0) -> void:
	if light:
		return
	var font := UiKit.display_font()
	var fs := maxi(int(size * _k), 8)
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var asc := font.get_ascent(fs) * 0.72
	var base := px(c)
	var xf := Transform2D(_m.get_rotation() + rot, base)
	ci.draw_set_transform_matrix(xf)
	var at := Vector2(-w * 0.5, asc * 0.5)
	var ow := maxi(int(fs * 0.22), 2)
	ci.draw_string_outline(font, at + Vector2(fs * 0.04, fs * 0.08), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ow, Color(INK, 0.7))
	ci.draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ow, edge)
	ci.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.darkened(0.12))
	ci.draw_string(font, at + Vector2(0, -fs * 0.05), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col.lightened(0.35), 0.55))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Tapered speed lines behind something moving along `dir`.
func speed_lines(c: Vector2, dir: Vector2, n: int, spread: float, length: float, col := Color(1, 1, 1, 0.55), w := 0.05) -> void:
	if light:
		return
	var d := dir.normalized()
	var side := d.orthogonal()
	for i in n:
		var f := (i - (n - 1) * 0.5) / maxf(n - 1, 1)
		var start := c + side * f * spread * 2.0 - d * (0.1 + absf(f) * 0.25)
		var l := length * (0.75 + 0.25 * cos(i * 2.3))
		var a := px(start)
		var b := px(start - d * l)
		ci.draw_polyline_colors(PackedVector2Array([a, b]), PackedColorArray([col, Color(col, 0.0)]), maxf(w * _k, 1.0), true)


# --- light pass ------------------------------------------------------------------

## An additive glow.
func glow(c: Vector2, rad: float, col: Color, a := 1.0) -> void:
	if not light:
		return
	var p := px(c)
	var s := rad * _k
	ci.draw_texture_rect(glow_texture(), Rect2(p - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(col, a))


## A four-pointed sparkle with a glow: the shine on glossy things.
func flare(c: Vector2, rad: float, col := Color.WHITE, rot := 0.0, a := 1.0) -> void:
	if not light or a <= 0.01:
		return
	glow(c, rad * 0.7, col, 0.55 * a)
	var p := px(c)
	var s := rad * _k
	if s < 3.0:
		return
	for k2 in 2:
		var ang := rot + PI * 0.5 * k2
		var along := Vector2(cos(ang), sin(ang))
		var across := along.orthogonal() * s * 0.09
		var pts := PackedVector2Array([p - along * s, p - across, p + along * s, p + across])
		ci.draw_polygon(pts, PackedColorArray([Color(col, 0.0), Color(col, a), Color(col, 0.0), Color(col, a)]))
	ci.draw_circle(p, maxf(s * 0.1, 1.0), Color(1, 1, 1, a), true, -1.0, true)


## A filled light shape fading from `c0` to `c1` along `dir` (beams, flashes).
func beam(pts: PackedVector2Array, c0: Color, c1: Color, dir := Vector2.DOWN) -> void:
	if not light or pts.size() < 3:
		return
	var whole := pxs(pts)
	var d := (_m.basis_xform(dir)).normalized()
	var span := _span(whole, d)
	for p: PackedVector2Array in _valid(whole):
		_grad(p, d, span, c0, c1)


## Rays from `c` (light): n wedges of length `rad`, turned by `rot`.
func rays(c: Vector2, rad: float, col: Color, n: int, rot := 0.0, width := 0.14) -> void:
	if not light:
		return
	var p := px(c)
	for i in n:
		var a := rot + TAU * i / n
		var tip := p + Vector2(cos(a), sin(a)) * rad * _k
		var side := Vector2(-sin(a), cos(a)) * rad * _k * width
		ci.draw_polygon(PackedVector2Array([p, tip + side, tip - side]), PackedColorArray([col, Color(col, 0.0), Color(col, 0.0)]))


## Rays from `c` drawn behind what follows (body pass, normal blending).
func back_rays(c: Vector2, rad: float, col: Color, n: int, rot := 0.0, width := 0.14) -> void:
	if light:
		return
	var p := px(c)
	for i in n:
		var a := rot + TAU * i / n
		var tip := p + Vector2(cos(a), sin(a)) * rad * _k
		var side := Vector2(-sin(a), cos(a)) * rad * _k * width
		ci.draw_polygon(PackedVector2Array([p, tip + side, tip - side]), PackedColorArray([col, Color(col, 0.0), Color(col, 0.0)]))


## An additive line.
func line(pts: PackedVector2Array, col: Color, w: float) -> void:
	if not light or pts.size() < 2:
		return
	ci.draw_polyline(pxs(pts), col, maxf(w * _k, 1.0), true)


## A glowing tube: a soft wide stroke under a bright core (light pass).
func neon(pts: PackedVector2Array, col: Color, w: float, closed := false) -> void:
	if not light or pts.size() < 2:
		return
	var p := pxs(pts)
	if closed:
		p.append(p[0])
	ci.draw_polyline(p, Color(col, 0.18), maxf(w * 3.2 * _k, 2.0), true)
	ci.draw_polyline(p, Color(col, 0.35), maxf(w * 1.8 * _k, 1.5), true)
	ci.draw_polyline(p, col.lerp(Color.WHITE, 0.55), maxf(w * 0.7 * _k, 1.0), true)


# --- textures --------------------------------------------------------------------

## A white radial glow, bright in the middle and fading out smoothly.
static func glow_texture() -> Texture2D:
	return _radial("glow", [0.0, 0.12, 0.35, 0.65, 1.0], [1.0, 0.62, 0.26, 0.07, 0.0], Color.WHITE, Vector2(0.5, 0.5))


## A horizontal alpha ramp, opaque white at the left to clear at the right.
static func ramp_texture() -> Texture2D:
	if _textures.has("ramp"):
		return _textures["ramp"]
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256
	tex.height = 1
	_textures["ramp"] = tex
	return tex


## A soft radial shadow.
static func soft_texture() -> Texture2D:
	return _radial("soft", [0.0, 0.45, 1.0], [1.0, 0.55, 0.0], Color.WHITE, Vector2(0.5, 0.5))


## The shading of a sphere lit from the top left: clear in the lit area,
## darkening to the far rim.
static func sphere_texture() -> Texture2D:
	if _textures.has("sphere"):
		return _textures["sphere"]
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 0.82, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.22), Color(0, 0, 0, 0.0), Color(0.04, 0.0, 0.12, 0.35), Color(0.04, 0.0, 0.12, 0.6)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.36, 0.32)
	tex.fill_to = Vector2(1.0, 0.98)
	tex.width = 128
	tex.height = 128
	_textures["sphere"] = tex
	return tex


static func _radial(key: String, offs: Array, alphas: Array, col: Color, from: Vector2) -> Texture2D:
	if _textures.has(key):
		return _textures[key]
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offs)
	var cols := PackedColorArray()
	for a in alphas:
		cols.append(Color(col, a))
	g.colors = cols
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = from
	tex.fill_to = Vector2(from.x, 0.0)
	tex.width = 128
	tex.height = 128
	_textures[key] = tex
	return tex
