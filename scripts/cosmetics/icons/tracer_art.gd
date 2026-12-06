class_name TracerArt
extends RefCounted
## The Locker / Shop pictures of the tracers (CosmeticIcon), drawn with
## IconPaint: one shot crossing the card on a slight upward diagonal, its
## pattern fading in from the tail, a bright head and an impact spark where it
## lands. `p.t` makes Epic and Legendary patterns flow (0 = still).

## The shot runs along local x from TAIL to HEAD, turned by ANGLE.
const TAIL := -1.95
const HEAD := 1.0
const ANGLE := -0.3


## Draws tracer `style` in colours c0 / c1 (one pass of `p`); `flakes` swaps
## the sparkle tracer's stars for snowflakes.
static func draw(p: IconPaint, style: String, c0: Color, c1: Color, flakes := false) -> void:
	p.push(Vector2(-0.05, 0.08), ANGLE, 1.0)
	var flow := p.t * 0.6
	match style:
		"helix": _helix(p, c0, c1, flow)
		"lightning": _lightning(p, c0, c1)
		"rainbow": _rainbow(p)
		"comet": _comet(p, c0, c1, flow)
		"ribbon": _ribbon(p, c0, c1, flow)
		"morse": _morse(p, c0, c1, flow)
		"heartbeat": _heartbeat(p, c0, flow)
		"fence": _fence(p, c0, c1, flow)
		"bubbles": _bubbles(p, c0, c1, flow)
		"neon": _neon(p, c0)
		"tickets": _tickets(p, c0, c1, flow)
		"chevrons": _chevrons(p, c0, c1, flow)
		"candy": _candy(p, c0, c1, flow)
		"pixels": _pixels(p, c0, c1, flow)
		"gold_seam": _gold_seam(p, c0, c1)
		"koi": _koi(p, c0, c1, flow)
		"film": _film(p, c0, c1, flow)
		"zigzag": _zigzag(p, c0, c1, flow)
		"synthwave": _synthwave(p, c0, c1, flow)
		"stars": _stars(p, c0, c1, flow)
		"fireflies": _fireflies(p, c0, c1, flow)
		"bunting": _bunting(p, c0, c1, flow)
		"sparkle": _sparkle(p, c0, c1, flow, flakes)
		"standard": _plain(p, Color(0.3, 0.95, 1.0))
		_: _plain(p, c0)
	p.pop()


# --- shared pieces ---------------------------------------------------------------

## How far in from the tail `x` is (0 at the tail, 1 at the head).
static func along(x: float) -> float:
	return clampf((x - TAIL) / (HEAD - TAIL), 0.0, 1.0)


## A tapered glowing streak from the tail to the head, `w` wide at the head.
static func streak(p: IconPaint, col: Color, w: float, core := true) -> void:
	var band := PackedVector2Array([Vector2(TAIL, 0), Vector2(HEAD, -w * 0.5), Vector2(HEAD + w * 0.3, 0), Vector2(HEAD, w * 0.5)])
	p.fill(band, Color(col, 0.0), Color(col, 0.55), Vector2.RIGHT)
	p.beam(band, Color(col, 0.0), Color(col, 0.6), Vector2.RIGHT)
	if core:
		var thin := PackedVector2Array([Vector2(TAIL + 0.5, 0), Vector2(HEAD, -w * 0.16), Vector2(HEAD + w * 0.1, 0), Vector2(HEAD, w * 0.16)])
		p.beam(thin, Color(1, 1, 1, 0.0), Color(col.lerp(Color.WHITE, 0.7), 1.0), Vector2.RIGHT)


## The bright head of the shot and the spark of its impact.
static func head(p: IconPaint, col: Color, size := 1.0) -> void:
	var at := Vector2(HEAD, 0)
	p.bloom(at, 0.75 * size, col, 0.6)
	p.glow(at, 0.65 * size, col, 0.9)
	p.glow(at, 0.3 * size, Color.WHITE, 0.9)
	var pulse := 1.0 if p.t == 0.0 else 0.85 + 0.15 * sin(p.t * 9.0)
	p.flare(at + Vector2(0.06, 0), 0.55 * size * pulse, col.lerp(Color.WHITE, 0.6), 0.0)
	# The impact: tapered spikes thrown forward and out, a soft shock arc.
	for i in 7:
		var a := -1.2 + i * 0.4 + (0.05 * sin(p.t * 7.0 + i) if p.t > 0.0 else 0.0)
		var d := Vector2(cos(a), sin(a))
		var n := d.orthogonal() * 0.035 * size
		var l := (0.3 + 0.16 * float(i % 2) - 0.08 * absf(i - 3) / 3.0) * size
		var base := at + d * 0.1 * size
		p.beam(PackedVector2Array([base + n, base + d * l, base - n]), Color(col.lerp(Color.WHITE, 0.6), 0.95), Color(col, 0.0), d)
	var arc := PackedVector2Array()
	for i in 13:
		var a2 := -1.1 + 2.2 * i / 12.0
		arc.append(at + Vector2(cos(a2) * 0.2, sin(a2) * 0.5) * size)
	p.line(arc, Color(col, 0.35), 0.04)


## A faint track line under a pattern.
static func track(p: IconPaint, col: Color, w := 0.04) -> void:
	p.beam(PackedVector2Array([Vector2(TAIL, -w), Vector2(HEAD, -w), Vector2(HEAD, w), Vector2(TAIL, w)]), Color(col, 0.0), Color(col, 0.7), Vector2.RIGHT)


## Points of y = f(x) along the shot (a Callable taking x and returning y).
static func curve(f: Callable, n := 48, x0 := TAIL, x1 := HEAD) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		out.append(Vector2(x, f.call(x)))
	return out


## A glowing line along `pts`, fading in from the tail, `w` wide (body and light).
static func glow_line(p: IconPaint, pts: PackedVector2Array, col: Color, w: float, dark := true) -> void:
	if dark:
		_fade_stroke(p, pts, col.darkened(0.55), w * 1.6)
	_fade_stroke(p, pts, col, w)
	_fade_stroke(p, pts, col.lerp(Color.WHITE, 0.6), w * 0.4)
	if p.light:
		for i in pts.size() - 1:
			var f := along(pts[i].x)
			p.line(PackedVector2Array([pts[i], pts[i + 1]]), Color(col, 0.28 * f), w * 2.2)


## A body stroke whose alpha rises from the tail to the head.
static func _fade_stroke(p: IconPaint, pts: PackedVector2Array, col: Color, w: float) -> void:
	if p.light or pts.size() < 2:
		return
	var px := p.pxs(pts)
	var cols := PackedColorArray()
	for v in pts:
		cols.append(Color(col, col.a * pow(along(v.x), 0.7)))
	p.ci.draw_polyline_colors(px, cols, maxf(w * p.k(), 1.0), true)


## The tail-to-head fade for a piece at x.
static func fade(x: float) -> float:
	return pow(along(x), 0.8)


# --- the tracers -----------------------------------------------------------------

static func _plain(p: IconPaint, col: Color) -> void:
	streak(p, col, 0.42)
	head(p, col)


static func _neon(p: IconPaint, col: Color) -> void:
	var line := PackedVector2Array([Vector2(TAIL, 0), Vector2(HEAD, 0)])
	_fade_stroke(p, line, Color(0.1, 0.05, 0.15), 0.34)
	glow_line(p, line, col, 0.2, false)
	p.beam(PackedVector2Array([Vector2(TAIL, -0.35), Vector2(HEAD, -0.35), Vector2(HEAD, 0.35), Vector2(TAIL, 0.35)]), Color(col, 0.0), Color(col, 0.35), Vector2.RIGHT)
	head(p, col)


static func _helix(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	streak(p, c0.lerp(c1, 0.5), 0.2, false)
	for strand in 2:
		var ph := strand * PI
		var pts := curve(func(x): return sin(x * 3.2 - flow * 6.0 + ph) * 0.3 * (0.4 + 0.6 * along(x)), 64)
		glow_line(p, pts, c0 if strand == 0 else c1, 0.11)
	head(p, c0.lerp(c1, 0.5))


static func _lightning(p: IconPaint, c0: Color, c1: Color) -> void:
	var jag := PackedVector2Array()
	var n := 11
	for i in n + 1:
		var x := lerpf(TAIL, HEAD, float(i) / n)
		var off := 0.0 if i == 0 or i == n else (0.24 if i % 2 else -0.22) * (0.6 + 0.4 * sin(i * 3.7 + floorf(p.t * 8.0)))
		jag.append(Vector2(x, off))
	glow_line(p, jag, c0, 0.14)
	for b in [3, 6, 8]:
		var start := jag[b]
		var fork := PackedVector2Array([start, start + Vector2(0.2, 0.25 if b % 2 else -0.25), start + Vector2(0.32, 0.45 if b % 2 else -0.45)])
		glow_line(p, fork, c0, 0.06)
	p.beam(PackedVector2Array([Vector2(TAIL, -0.45), Vector2(HEAD, -0.45), Vector2(HEAD, 0.45), Vector2(TAIL, 0.45)]), Color(c0, 0.0), Color(c0, 0.22), Vector2.RIGHT)
	head(p, c1.lerp(c0, 0.3))


static func _rainbow(p: IconPaint) -> void:
	var shift := p.t * 0.25
	var n := 6
	for k in n:
		var y0 := -0.3 + k * 0.1
		var band := PackedVector2Array([Vector2(TAIL, y0 * 0.2), Vector2(HEAD, y0), Vector2(HEAD, y0 + 0.1), Vector2(TAIL, (y0 + 0.1) * 0.2)])
		var col := Color.from_hsv(fmod(k / 6.5 + shift, 1.0), 0.75, 1.0)
		p.fill(band, Color(col, 0.0), col, Vector2.RIGHT)
	p.fill(PackedVector2Array([Vector2(TAIL, -0.06), Vector2(HEAD, -0.3), Vector2(HEAD, -0.18), Vector2(TAIL, -0.04)]), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.45), Vector2.RIGHT)
	p.beam(PackedVector2Array([Vector2(TAIL, 0), Vector2(HEAD, -0.36), Vector2(HEAD, 0.36)]), Color(1, 1, 1, 0.0), Color(1, 0.9, 1.0, 0.3), Vector2.RIGHT)
	head(p, Color.from_hsv(fmod(shift + 0.55, 1.0), 0.5, 1.0))


static func _comet(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	var tail := PackedVector2Array()
	for i in 21:
		var f := i / 20.0
		tail.append(Vector2(lerpf(TAIL + 0.4, HEAD, f), -0.48 * f * f))
	for i in range(20, -1, -1):
		var f2 := i / 20.0
		tail.append(Vector2(lerpf(TAIL + 0.4, HEAD, f2), 0.48 * f2 * f2))
	p.fill(tail, Color(c0, 0.0), Color(c0, 0.85), Vector2.RIGHT)
	p.beam(tail, Color(c0, 0.0), Color(c1, 0.7), Vector2.RIGHT)
	for i in 7:
		var x := lerpf(TAIL + 0.6, HEAD - 0.3, fmod(i / 7.0 + flow * 0.4, 1.0))
		var y := sin(i * 2.7) * 0.25 * along(x)
		p.flare(Vector2(x, y), 0.1 + 0.08 * along(x), c1.lerp(Color.WHITE, 0.5), 0.0, along(x))
	p.ball(Vector2(HEAD - 0.08, 0), 0.3, c1)
	head(p, c0, 1.1)


static func _ribbon(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	var n := 40
	var w := func(x): return cos(x * 2.6 - flow * 5.0) * 0.26 * (0.35 + 0.65 * along(x))
	for i in n:
		var xa := lerpf(TAIL, HEAD, float(i) / n)
		var xb := lerpf(TAIL, HEAD, float(i + 1) / n)
		var wa: float = w.call(xa)
		var wb: float = w.call(xb)
		var col := c0 if wa > 0.0 else c1
		var shade := 0.55 + 0.45 * absf(wa) / 0.26
		var quad := PackedVector2Array([Vector2(xa, -wa), Vector2(xb, -wb), Vector2(xb, wb), Vector2(xa, wa)])
		p.fill(quad, Color(col.lightened(0.2) * shade, fade(xa)), Color(col.darkened(0.2) * shade, fade(xa)))
	p.stroke(curve(func(x): return -absf(w.call(x)), 40), Color(1, 1, 1, 0.5), 0.03)
	head(p, c0)


static func _morse(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	streak(p, c0, 0.22, false)
	var runs := [1, 3, 0, 1, 1, 0, 3, 1, 3, 0, 1, 3]
	var x := TAIL + 0.15 + fmod(flow * 0.5, 0.3)
	for run in runs:
		if run == 0:
			x += 0.16
			continue
		var l := 0.1 if run == 1 else 0.36
		if x + l > HEAD - 0.1:
			break
		var f := fade(x)
		var cap := IconPaint.rect(Vector2(x + l * 0.5, 0), Vector2(l * 0.5 + 0.05, 0.09), 0.09)
		p.shape(cap, Color(c0, f), 0.9 * f, 0.6 * f, 0.4 * f)
		p.glow(Vector2(x + l * 0.5, 0), 0.22, c0, 0.6 * f)
		x += l + 0.12
	head(p, c0.lerp(c1, 0.3))


static func _heartbeat(p: IconPaint, col: Color, flow: float) -> void:
	var pts := PackedVector2Array()
	var beats := [[0.0, 0.0], [0.3, 0.0], [0.36, -0.06], [0.42, 0.0], [0.5, 0.07], [0.56, -0.42], [0.63, 0.22], [0.7, 0.0], [0.82, -0.08], [0.9, 0.0]]
	var span := (HEAD - TAIL) / 2.0
	for k in 2:
		for v in beats:
			pts.append(Vector2(TAIL + span * (k + v[0]), v[1] * (0.7 + 0.3 * k)))
	pts.append(Vector2(HEAD, 0))
	glow_line(p, pts, col, 0.08)
	if p.t > 0.0:
		var x := lerpf(TAIL, HEAD, fmod(flow * 0.5, 1.0))
		p.glow(Vector2(x, 0), 0.35, col, 0.6)
	head(p, col, 0.9)


static func _fence(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	for side in [-1.0, 1.0]:
		glow_line(p, PackedVector2Array([Vector2(TAIL, side * 0.17), Vector2(HEAD, side * 0.17)]), c0, 0.06)
	for i in 10:
		var x := lerpf(TAIL + 0.15, HEAD - 0.1, fmod((i + 0.5) / 10.0 + flow * 0.1, 1.0))
		glow_line(p, PackedVector2Array([Vector2(x, -0.17), Vector2(x, 0.17)]), c1, 0.05, false)
	head(p, c0)


static func _bubbles(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	streak(p, c0, 0.18, false)
	for i in 9:
		var x := lerpf(TAIL + 0.3, HEAD - 0.2, fmod((i + 0.5) / 9.0 + flow * 0.15, 1.0))
		var y := -0.05 - 0.22 * float(i % 3) * along(x) + sin(i * 2.0) * 0.06
		KillEffectArt.bubble(p, Vector2(x, y), (0.05 + 0.03 * float(i % 2)) * (0.6 + 0.8 * along(x)), c1 if i % 2 else c0)
	head(p, c0)


static func _tickets(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	track(p, c0, 0.03)
	for i in 4:
		var x := lerpf(TAIL + 0.5, HEAD - 0.3, (i + 0.5) / 4.0)
		var flutter := sin(flow * 4.0 + i) * 0.12 if p.t > 0.0 else 0.0
		p.push(Vector2(x, 0), flutter + (0.12 if i % 2 else -0.12), 0.8 + 0.45 * along(x))
		KillEffectArt.ticket(p, Vector2.ZERO, 0.62, 0.0, c0 if i % 2 == 0 else c0.lerp(c1, 0.4))
		p.pop()
	head(p, c0)


static func _chevrons(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	streak(p, c0, 0.3, false)
	for i in 6:
		var x := lerpf(TAIL + 0.25, HEAD - 0.15, fmod((i + 0.5) / 6.0 + flow * 0.2, 1.0))
		var s := 0.12 + 0.12 * along(x)
		var chev := PackedVector2Array([Vector2(x - s, -s * 1.3), Vector2(x - s * 0.25, -s * 1.3), Vector2(x + s * 0.55, 0), Vector2(x - s * 0.25, s * 1.3), Vector2(x - s, s * 1.3), Vector2(x - s * 0.2, 0)])
		var f := fade(x)
		p.shape(chev, Color(c0 if i % 2 == 0 else c1, f), f, 0.7 * f, 0.5 * f)
	head(p, c0)


static func _candy(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	var w := 0.13
	var band := PackedVector2Array([Vector2(TAIL + 0.3, -w * 0.4), Vector2(HEAD, -w), Vector2(HEAD, w), Vector2(TAIL + 0.3, w * 0.4)])
	p.fill(band, Color(c1, 0.0), c1, Vector2.RIGHT)
	var x := TAIL + 0.1 - fmod(flow * 0.6, 0.3)
	while x < HEAD:
		var stripe := PackedVector2Array([Vector2(x, w), Vector2(x + 0.12, w), Vector2(x + 0.27, -w), Vector2(x + 0.15, -w)])
		for part in Geometry2D.intersect_polygons(band, stripe):
			p.fill(part, Color(c0.lightened(0.15), fade(x)), Color(c0.darkened(0.15), fade(x)))
		x += 0.3
	p.fill(PackedVector2Array([Vector2(TAIL + 0.3, -w * 0.25), Vector2(HEAD, -w * 0.7), Vector2(HEAD, -w * 0.3), Vector2(TAIL + 0.3, -w * 0.1)]), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.6), Vector2.RIGHT)
	_fade_stroke(p, PackedVector2Array([Vector2(TAIL + 0.3, -w * 0.4), Vector2(HEAD, -w)]), IconPaint.INK, 0.04)
	_fade_stroke(p, PackedVector2Array([Vector2(TAIL + 0.3, w * 0.4), Vector2(HEAD, w)]), IconPaint.INK, 0.04)
	head(p, c0)


static func _pixels(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	streak(p, c0.lerp(c1, 0.5), 0.4, false)
	var s := 0.17
	var n := int((HEAD - TAIL) / s)
	for i in n:
		for row in 3:
			var keep := row == 1 and (i + int(flow * 6.0)) % 7 != 3 or row != 1 and (i * 5 + row * 3 + int(flow * 4.0)) % 7 < 2
			if not keep:
				continue
			var x := TAIL + (i + 0.5) * s
			var f := fade(x)
			if f < 0.08:
				continue
			var c := Vector2(x, (row - 1) * s)
			KillEffectArt.tile(p, c, s * 0.42 * (0.6 + 0.4 * f), Color(c0 if (i + row) % 3 else c1, f))
			if f > 0.6 and (i + row) % 4 == 0:
				p.glow(c, 0.2, c0 if (i + row) % 3 else c1, 0.5 * f)
	head(p, c0.lerp(c1, 0.5))


static func _gold_seam(p: IconPaint, c0: Color, c1: Color) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var x := lerpf(TAIL, HEAD, i / 12.0)
		pts.append(Vector2(x, (0.13 if i % 2 else -0.11) * (0.4 + 0.6 * float(i % 3) / 2.0)))
	_fade_stroke(p, pts, c1.darkened(0.4), 0.2)
	_fade_stroke(p, pts, c0, 0.12)
	_fade_stroke(p, pts, Color(1.0, 0.97, 0.85), 0.04)
	for b in [4, 8]:
		var fork := PackedVector2Array([pts[b], pts[b] + Vector2(0.18, -0.22 if b == 4 else 0.22), pts[b] + Vector2(0.24, -0.34 if b == 4 else 0.34)])
		_fade_stroke(p, fork, c0, 0.06)
	for i in 3:
		var at := pts[5 + i * 3 if 5 + i * 3 < pts.size() else pts.size() - 1]
		var tw := 1.0 if p.t == 0.0 else 0.4 + 0.6 * absf(sin(p.t * 2.0 + i * 2.0))
		p.flare(at, 0.22, Color(1, 0.95, 0.7), 0.0, tw)
	head(p, c0)


static func _koi(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	var sway := func(x): return sin(x * 2.2 - flow * 5.0) * 0.12 * (1.0 - along(x) * 0.4)
	# A water wake behind the fish.
	for k in 3:
		var pts := curve(func(x): return sway.call(x) + (k - 1) * 0.16, 32, TAIL, HEAD - 0.6)
		_fade_stroke(p, pts, Color(0.6, 0.9, 1.0, 0.45), 0.03)
	for i in 5:
		var x := lerpf(TAIL + 0.4, HEAD - 0.9, i / 4.0)
		KillEffectArt.bubble(p, Vector2(x, sway.call(x) - 0.2 + float(i % 2) * 0.4), 0.04 + 0.02 * along(x), Color(0.7, 0.9, 1.0))
	# The koi: a tapered body, tail fins, side fins, spots.
	streak(p, c0, 0.3, false)
	p.push(Vector2(0.25, 0), 0.0, 1.3)
	var hx := HEAD - 0.25
	var body := PackedVector2Array()
	for i in 13:
		var f := i / 12.0
		var x := lerpf(hx - 0.95, hx, f)
		body.append(Vector2(x, sway.call(x) * 0.4 - 0.2 * sin(PI * pow(f, 0.7)) - 0.01))
	for i in range(12, -1, -1):
		var f2 := i / 12.0
		var x2 := lerpf(hx - 0.95, hx, f2)
		body.append(Vector2(x2, sway.call(x2) * 0.4 + 0.2 * sin(PI * pow(f2, 0.7)) + 0.01))
	var tail_at := Vector2(hx - 0.95, sway.call(hx - 0.95) * 0.4)
	p.shape(PackedVector2Array([tail_at + Vector2(0.06, 0), tail_at + Vector2(-0.3, -0.26), tail_at + Vector2(-0.18, 0), tail_at + Vector2(-0.3, 0.26)]), c0, 0.6, 0.8)
	for side in [-1.0, 1.0]:
		p.shape(IconPaint.ellipse(Vector2(hx - 0.32, side * 0.2), 0.14, 0.06, side * 0.6), c1, 0.4, 0.7, 0.0)
	p.shape(body, c1, 1.0)
	for sp in [[Vector2(hx - 0.25, -0.05), 0.1], [Vector2(hx - 0.55, 0.04), 0.09], [Vector2(hx - 0.75, -0.03), 0.06]]:
		p.fill(IconPaint.ellipse(sp[0], sp[1], (sp[1] as float) * 0.75), c0.lightened(0.1), c0.darkened(0.2))
	p.fill(IconPaint.circle(Vector2(hx - 0.1, -0.06), 0.03), IconPaint.INK)
	p.glow(Vector2(hx - 0.4, 0), 0.5, c0, 0.35)
	p.pop()


static func _film(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	var h := 0.22
	var strip := PackedVector2Array([Vector2(TAIL + 0.35, -h), Vector2(HEAD, -h), Vector2(HEAD, h), Vector2(TAIL + 0.35, h)])
	p.shape(strip, c0.darkened(0.2), 0.6, 0.8, 0.6)
	var fw := 0.36
	var x := TAIL + 0.42 - fmod(flow * 0.5, fw)
	var k := 0
	while x < HEAD - fw:
		if x > TAIL + 0.36:
			var frame := IconPaint.rect(Vector2(x + fw * 0.5, 0), Vector2(fw * 0.42, h * 0.55), 0.02)
			var f := fade(x)
			p.fill(frame, Color(c1.lightened(0.2), f), Color(c1.lerp(c0, 0.4), f))
			p.glow(Vector2(x + fw * 0.5, 0), 0.25, c1, 0.4 * f)
		x += fw
		k += 1
	var hole := TAIL + 0.42 - fmod(flow * 0.5, 0.12)
	while hole < HEAD - 0.05:
		for side in [-1.0, 1.0]:
			if hole > TAIL + 0.38:
				p.fill(IconPaint.rect(Vector2(hole, side * h * 0.8), Vector2(0.025, 0.025), 0.01), Color(1, 1, 1, 0.85 * fade(hole)))
		hole += 0.12
	head(p, c1, 0.9)


static func _zigzag(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	var pts := PackedVector2Array()
	var n := 12
	for i in n + 1:
		pts.append(Vector2(lerpf(TAIL, HEAD, float(i) / n), (0.2 if (i + int(flow * 4.0)) % 2 else -0.2) * (0.4 + 0.6 * along(lerpf(TAIL, HEAD, float(i) / n)))))
	for i in n:
		glow_line(p, PackedVector2Array([pts[i], pts[i + 1]]), c0 if i % 2 == 0 else c1, 0.1)
	head(p, c0)


static func _synthwave(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	for i in 6:
		var x := lerpf(TAIL + 0.3, HEAD, i / 5.0)
		_fade_stroke(p, PackedVector2Array([Vector2(x - 0.15, 0.42), Vector2(x + 0.05, -0.42)]), Color(c1, 0.25), 0.02)
	var pts := curve(func(x): return sin(x * 3.6 - flow * 6.0) * 0.26 * along(x), 64)
	glow_line(p, pts, c0, 0.12)
	glow_line(p, curve(func(x): return sin(x * 3.6 - flow * 6.0) * 0.26 * along(x) + 0.1, 64), c1, 0.04, false)
	head(p, c0.lerp(c1, 0.3))


static func _stars(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	streak(p, c0, 0.2, false)
	for i in 6:
		var x := lerpf(TAIL + 0.35, HEAD - 0.2, (i + 0.5) / 6.0)
		var f := fade(x)
		var s := 0.11 + 0.15 * along(x)
		p.shape(IconPaint.star_pts(Vector2(x, 0), s, 5, 0.45, flow * 2.0 + i), Color(c0 if i % 2 == 0 else c1, f), f, 0.6 * f, 0.5 * f)
		p.glow(Vector2(x, 0), s * 2.0, c0, 0.4 * f)
	head(p, c0)


static func _fireflies(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	var pts := curve(func(x): return sin(x * 2.5 + 1.0) * 0.18 * along(x), 40)
	_fade_stroke(p, pts, Color(c0, 0.35), 0.025)
	for i in 9:
		var x := lerpf(TAIL + 0.3, HEAD - 0.15, fmod((i + 0.5) / 9.0 + flow * 0.1, 1.0))
		var at := Vector2(x, sin(x * 2.5 + 1.0) * 0.18 * along(x) + sin(i * 2.3) * 0.16)
		var blink := 1.0 if p.t == 0.0 else 0.3 + 0.7 * absf(sin(p.t * 2.0 + i * 1.7))
		p.glow(at, 0.28, c0, 0.8 * fade(x) * blink)
		p.ball(at, 0.04 + 0.02 * along(x), c1.lerp(Color.WHITE, 0.3), 0.8, 0.0, 0.0)
	head(p, c0, 0.85)


static func _bunting(p: IconPaint, c0: Color, c1: Color, flow: float) -> void:
	var sag := func(x): return -0.25 + 0.1 * sin((x - TAIL) / (HEAD - TAIL) * PI * 2.0)
	var line := curve(sag, 32)
	_fade_stroke(p, line, Color(0.95, 0.92, 0.85), 0.03)
	var cols := [c0, c1, Color(1, 0.97, 0.9)]
	for i in 8:
		var xa := lerpf(TAIL + 0.3, HEAD - 0.05, i / 8.0)
		var xb := xa + (HEAD - TAIL - 0.35) / 8.0 * 0.85
		var flap := sin(flow * 5.0 + i) * 0.04 if p.t > 0.0 else 0.0
		var f := fade(xa)
		var flag := PackedVector2Array([Vector2(xa, sag.call(xa)), Vector2(xb, sag.call(xb)), Vector2((xa + xb) * 0.5 + flap, sag.call((xa + xb) * 0.5) + 0.42 * (0.6 + 0.4 * along(xa)))])
		p.shape(flag, Color((cols[i % 3] as Color).lightened(0.1), f), 0.8 * f, 0.6 * f, 0.5 * f)
	streak(p, c1, 0.16)
	head(p, c0, 0.9)


static func _sparkle(p: IconPaint, c0: Color, c1: Color, flow: float, flakes: bool) -> void:
	streak(p, c0, 0.3)
	for i in 8:
		var x := lerpf(TAIL + 0.3, HEAD - 0.15, fmod((i + 0.5) / 8.0 + flow * 0.12, 1.0))
		var y := (0.22 if i % 2 else -0.18) * (0.5 + 0.5 * along(x))
		var f := fade(x)
		if flakes:
			for arm in 3:
				var d := Vector2(cos(PI * arm / 3.0), sin(PI * arm / 3.0)) * (0.06 + 0.06 * along(x))
				p.line(PackedVector2Array([Vector2(x, y) - d, Vector2(x, y) + d]), Color(c1, f), 0.025)
			p.glow(Vector2(x, y), 0.15, c0, 0.5 * f)
		else:
			var tw := 1.0 if p.t == 0.0 else 0.4 + 0.6 * absf(sin(p.t * 3.0 + i))
			p.flare(Vector2(x, y), 0.1 + 0.08 * along(x), c1 if i % 2 else Color.WHITE, 0.0, f * tw)
	head(p, c0)
