class_name KillEffectArt
extends RefCounted
## The Locker / Shop pictures of the kill effects (CosmeticIcon), drawn with
## IconPaint: each effect's signature moment caught mid-pop around one glossy
## focal prop. `p.t` moves Epic and Legendary pictures (0 = still).

const CREAM := Color(1.0, 0.97, 0.9)
const GOLD := Color(1.0, 0.8, 0.25)


## Draws `effect` in colours `cols` (one pass of `p`).
static func draw(p: IconPaint, effect: String, cols: Array) -> void:
	var c0: Color = cols[0]
	var c1: Color = cols[1 % cols.size()]
	match effect:
		"confetti": _confetti_pop(p, cols)
		"pixel": _pixel(p, cols)
		"hearts": _hearts(p, cols)
		"bubbles": _bubbles(p, cols)
		"snow": _snow(p, cols)
		"starburst": _starburst(p, cols)
		"firework": _firework(p, cols)
		"coins": _coins(p, cols)
		"neon_ring": _neon_ring(p, cols)
		"balloon": _balloon(p, cols)
		"disco": _disco(p, cols)
		"jackpot": _jackpot(p, c0)
		"voxel": _voxel(p, cols)
		"ghost": _ghost(p, c0, c1)
		"snow_globe": _snow_globe(p, cols)
		"black_hole": _black_hole(p, cols)
		"tickets": _tickets(p, cols)
		"pinata": _pinata(p, cols)
		"party_popper": _party_popper(p, cols)
		"popcorn": _popcorn(p, cols)
		"scuffle": _scuffle(p, cols)
		"brain_freeze": _brain_freeze(p, cols)
		"strike": _strike(p, cols)
		"ko": _ko(p, cols)
		"balloon_lift": _balloon_lift(p, cols)
		"thunder": _thunder(p, cols)
		"rainbow": _rainbow(p, cols)
		"ufo": _ufo(p, cols)
		"magic_trick": _magic_trick(p, cols)
		"gumballs": _gumballs(p, cols)
		"fireflies": _fireflies(p, cols)
		"card_burst": _card_burst(p, cols)
		"ring_toss": _ring_toss(p, cols)
		"soda_fizz": _soda_fizz(p, cols)
		_: _confetti_pop(p, cols)


# --- shared pieces ---------------------------------------------------------------

## A curled scrap of confetti: a short glossy band.
static func confetto(p: IconPaint, at: Vector2, s: float, rot: float, col: Color) -> void:
	var path := PackedVector2Array()
	for i in 5:
		var f := i / 4.0 - 0.5
		path.append(at + Vector2(f * s * 2.0, sin(f * 3.0) * s * 0.35).rotated(rot))
	p.shape(IconPaint.band(path, s * 0.7), col, 0.8, 0.6, 0.6)


## The flash at the heart of a pop: a comic burst behind, light on top.
static func pop_flash(p: IconPaint, at: Vector2, rad: float, col: Color, points := 12) -> void:
	p.bloom(at, rad * 1.6, col, 0.45)
	p.shape(IconPaint.star_pts(at, rad, points, 0.62, 0.13), Color(1.0, 0.98, 0.88), 0.0, 0.7, 0.0)
	p.fill(IconPaint.star_pts(at, rad * 0.72, points, 0.6, 0.13), col.lerp(Color.WHITE, 0.55))
	p.glow(at, rad * 1.4, col.lerp(Color.WHITE, 0.4), 0.7)


## Twinkles that move when the icon is alive.
static func twinkles(p: IconPaint, spots: Array, rad: float, col := Color.WHITE) -> void:
	for i in spots.size():
		var a := 1.0 if p.t == 0.0 else 0.35 + 0.65 * absf(sin(p.t * 2.2 + i * 1.7))
		p.flare(spots[i], rad * (0.7 + 0.3 * float(i % 2)) * (0.8 + 0.2 * a), col, 0.0, a)


## A point `d` out from the middle on angle `a` (y squashed by `sq`).
static func polar(a: float, d: float, sq := 1.0) -> Vector2:
	return Vector2(cos(a), sin(a) * sq) * d


# --- the effects -----------------------------------------------------------------

static func _confetti_pop(p: IconPaint, cols: Array) -> void:
	var palette := [Color(1.0, 0.85, 0.25), Color(1.0, 0.4, 0.75), Color(0.3, 0.9, 1.0), Color(0.55, 1.0, 0.4)]
	pop_flash(p, Vector2.ZERO, 0.42, Color(1.0, 0.85, 0.4))
	for i in 12:
		var a := TAU * i / 12.0 + 0.2
		var d := 0.82 + 0.32 * float(i % 3) / 2.0
		p.speed_lines(polar(a, d), polar(a, 1.0), 1, 0.0, 0.32, Color(1, 1, 1, 0.35), 0.04)
		confetto(p, polar(a, d), 0.14, a + 1.2 + i, palette[i % 4])
	for i in 3:
		var a := -0.6 + i * 2.1
		var path := PackedVector2Array()
		for j in 9:
			var f := j / 8.0
			path.append(polar(a, 0.45 + f * 0.85) + polar(a + PI * 0.5, sin(f * 9.0) * 0.1))
		p.shape(IconPaint.band(path, 0.1, 0.05), palette[(i + 1) % 4], 0.6, 0.6, 0.6)
	twinkles(p, [Vector2(-0.95, -0.75), Vector2(1.05, 0.55), Vector2(0.35, -1.1)], 0.22)


static func _pixel(p: IconPaint, cols: Array) -> void:
	p.bloom(Vector2.ZERO, 1.4, cols[0], 0.35)
	var s := 0.2
	for gy in range(-5, 6):
		for gx in range(-6, 7):
			var c := Vector2(gx, gy) * s
			var ring := maxi(absi(gx), absi(gy))
			var keep := (gx * 7 + gy * 13 + 40) % 5 != 0 and ring >= 2 and ring <= 5 and (ring <= 3 or (gx * 3 + gy * 5 + 30) % 3 == 0)
			if not keep:
				continue
			var col: Color = cols[(absi(gx) + absi(gy)) % cols.size()]
			var hop := 1.0 + float(ring) * 0.06
			_tile(p, c * hop, s * 0.44, col)
	_tile(p, Vector2.ZERO, s * 0.95, Color(1.0, 1.0, 0.92))
	p.glow(Vector2.ZERO, 0.75, Color(1, 1, 0.85), 0.8)
	twinkles(p, [Vector2(-1.25, -0.9), Vector2(1.2, 0.95)], 0.2)


## A glossy square pixel with a bevel.
static func _tile(p: IconPaint, c: Vector2, h: float, col: Color) -> void:
	p.shape(IconPaint.rect(c, Vector2(h, h)), col, 0.0, 0.55, 0.5)
	p.fill(PackedVector2Array([c + Vector2(-h, -h), c + Vector2(h, -h), c + Vector2(h * 0.55, -h * 0.55), c + Vector2(-h * 0.55, -h * 0.55)]), Color(1, 1, 1, 0.55))
	p.fill(PackedVector2Array([c + Vector2(-h, -h), c + Vector2(-h * 0.55, -h * 0.55), c + Vector2(-h * 0.55, h * 0.55), c + Vector2(-h, h)]), Color(1, 1, 1, 0.3))
	p.fill(PackedVector2Array([c + Vector2(h, h), c + Vector2(-h, h), c + Vector2(-h * 0.55, h * 0.55), c + Vector2(h * 0.55, h * 0.55)]), Color(0, 0, 0.1, 0.3))


static func _hearts(p: IconPaint, cols: Array) -> void:
	var main: Color = cols[0]
	p.bloom(Vector2.ZERO, 1.5, main, 0.4)
	for i in 8:
		var a := TAU * i / 8.0 - 0.3
		var d := 1.05 + 0.15 * float(i % 2)
		p.speed_lines(polar(a, d), polar(a, 1.0), 1, 0.0, 0.3, Color(1, 0.8, 0.9, 0.35), 0.04)
		p.shape(IconPaint.heart_pts(polar(a, d), 0.2 + 0.05 * float(i % 3), a + PI * 0.5 + 0.2 * sin(i)), cols[(i + 1) % cols.size()], 1.0, 0.7)
	var beat := 1.0 + (0.06 * sin(p.t * 6.0) if p.t > 0.0 else 0.0)
	p.push(Vector2(0, 0.05), 0.0, beat)
	p.shape(IconPaint.heart_pts(Vector2.ZERO, 0.72), main, 1.2)
	p.pop()
	twinkles(p, [Vector2(-0.38, -0.42), Vector2(0.9, -0.85)], 0.25)


static func _bubbles(p: IconPaint, cols: Array) -> void:
	var spots := [[Vector2(-0.15, 0.05), 0.62], [Vector2(0.8, -0.55), 0.36], [Vector2(-0.95, -0.6), 0.3], [Vector2(0.95, 0.6), 0.26], [Vector2(-0.85, 0.75), 0.2], [Vector2(0.35, -1.05), 0.17]]
	for i in spots.size():
		var c: Vector2 = spots[i][0]
		var rr: float = spots[i][1]
		if p.t > 0.0:
			c.y += sin(p.t * 1.5 + i) * 0.05
		_bubble(p, c, rr, cols[i % cols.size()])
	# One bursting: a broken rim with droplets.
	var b := Vector2(0.45, 0.85)
	for k in 6:
		var a := TAU * k / 6.0
		p.stroke(PackedVector2Array([b + polar(a, 0.16), b + polar(a + 0.5, 0.16)]), Color(1, 1, 1, 0.8), 0.04)
		p.ball(b + polar(a + 0.25, 0.3), 0.045, cols[k % cols.size()], 1.0, 0.0, 0.0)


## A soap bubble: clear body, an iridescent rim and a window highlight.
static func _bubble(p: IconPaint, c: Vector2, rr: float, col: Color) -> void:
	p.fill(IconPaint.circle(c, rr), Color(col, 0.12), Color(col, 0.32), Vector2(0.6, 1))
	p.stroke(IconPaint.circle(c, rr), Color(col.lerp(Color.WHITE, 0.4), 0.95), 0.06, true)
	var arc := PackedVector2Array()
	for i in 12:
		arc.append(c + polar(0.4 + i * 0.12, rr * 0.86))
	p.stroke(arc, Color(Color.from_hsv(fmod(col.h + 0.35, 1.0), 0.6, 1.0), 0.7), 0.05)
	p.fill(IconPaint.ellipse(c + Vector2(-0.38, -0.42) * rr, rr * 0.26, rr * 0.14, -0.7, 16), Color(1, 1, 1, 0.9))
	p.glow(c + Vector2(-0.38, -0.42) * rr, rr * 0.4, Color.WHITE, 0.35)


static func _snow(p: IconPaint, cols: Array) -> void:
	var ice: Color = cols[2 % cols.size()]
	p.bloom(Vector2.ZERO, 1.4, ice, 0.45)
	var spin := p.t * 0.4
	p.bloom(Vector2.ZERO, 1.0, Color(0.6, 0.9, 1.0), 0.6)
	_flake(p, Vector2.ZERO, 0.95, spin, Color(0.82, 0.95, 1.0))
	for i in 7:
		var a := TAU * i / 7.0 + 0.5
		var c := polar(a, 1.2, 0.85) + Vector2(0, fmod(p.t * 0.2 + i * 0.13, 0.3) if p.t > 0.0 else 0.0)
		for arm in 3:
			var d := polar(a + PI * arm / 3.0, 0.15)
			p.stroke(PackedVector2Array([c - d, c + d]), Color(1, 1, 1, 0.95), 0.045)
		p.glow(c, 0.3, cols[(i + 1) % cols.size()], 0.6)
	twinkles(p, [Vector2(0.35, -0.55), Vector2(-0.7, 0.4)], 0.24)


## A six-armed ice crystal with branches.
static func _flake(p: IconPaint, c: Vector2, rr: float, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for arm in 6:
		var a := rot + TAU * arm / 6.0 - PI * 0.5
		var d := Vector2(cos(a), sin(a))
		var n := d.orthogonal()
		var w := rr * 0.15
		pts.append_array([c + n * w * 0.9 + d * w * 0.5, c + d * rr * 0.45 + n * w * 0.7, c + d * rr * 0.42 + (n * 1.4 + d * 0.9).normalized() * rr * 0.3,
			c + d * rr * 0.55 + n * w * 0.6, c + d * rr * 0.72 + n * w * 0.55, c + d * rr * 0.72 + (n + d).normalized() * rr * 0.2,
			c + d * rr * 0.82 + n * w * 0.4, c + d * rr, c + d * rr * 0.82 - n * w * 0.4,
			c + d * rr * 0.72 - (n - d).normalized() * rr * 0.2, c + d * rr * 0.72 - n * w * 0.55, c + d * rr * 0.55 - n * w * 0.6,
			c + d * rr * 0.42 - (n * 1.4 - d * 0.9).normalized() * rr * 0.3, c + d * rr * 0.45 - n * w * 0.7])
	p.shape(pts, col.lightened(0.2), 0.9, 0.55, 0.8)
	if rr > 0.3:
		p.fill(IconPaint.star_pts(c, rr * 0.22, 6, 0.75, rot), Color(1, 1, 1, 0.85))
		p.glow(c, rr * 0.5, Color(0.8, 0.95, 1.0), 0.5)


static func _starburst(p: IconPaint, cols: Array) -> void:
	var gold: Color = cols[0]
	p.bloom(Vector2.ZERO, 1.5, gold, 0.45)
	p.back_rays(Vector2.ZERO, 1.6, Color(gold, 0.3), 12, p.t * 0.3)
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		var d := 1.1 + 0.12 * float(i % 2)
		p.speed_lines(polar(a, d), polar(a, 1.0), 1, 0.0, 0.35, Color(1, 0.95, 0.7, 0.4), 0.05)
		p.shape(IconPaint.star_pts(polar(a, d), 0.16 + 0.04 * float(i % 2), 5, 0.45, a), cols[i % cols.size()], 1.0, 0.6)
	var spin := sin(p.t * 1.5) * 0.12
	p.shape(IconPaint.star_pts(Vector2(0, 0.04), 0.78, 5, 0.47, spin), gold, 1.3)
	p.fill(IconPaint.star_pts(Vector2(0, 0.04), 0.4, 5, 0.47, spin), Color(1, 1, 0.85, 0.45))
	twinkles(p, [Vector2(-0.3, -0.42), Vector2(1.1, -0.95)], 0.26)


static func _firework(p: IconPaint, cols: Array) -> void:
	var grow := 1.0 if p.t == 0.0 else 0.7 + 0.3 * fmod(p.t * 0.6, 1.0)
	p.bloom(Vector2.ZERO, 1.5, cols[0], 0.35)
	for i in 16:
		var a := TAU * i / 16.0
		var col: Color = cols[i % cols.size()]
		var d := (1.15 if i % 2 == 0 else 0.85) * grow
		var path := PackedVector2Array()
		for j in 7:
			path.append(polar(a, d * (0.25 + 0.75 * j / 6.0)) + Vector2(0, (j / 6.0) * (j / 6.0) * 0.12))
		p.neon(path, col, 0.05)
		p.stroke(path, Color(col, 0.5), 0.05)
		p.ball(path[6], 0.07, col.lerp(Color.WHITE, 0.3), 1.0, 0.0, 0.0)
		p.glow(path[6], 0.25, col, 0.9)
	p.glow(Vector2.ZERO, 0.7, Color(1, 0.95, 0.85), 0.9)
	p.flare(Vector2.ZERO, 0.6, Color.WHITE)
	# The shell's trail rising from below.
	p.neon(PackedVector2Array([Vector2(0.1, 1.45), Vector2(0.04, 0.9), Vector2(0, 0.35)]), Color(1.0, 0.8, 0.5), 0.04)


static func _coins(p: IconPaint, cols: Array) -> void:
	var gold: Color = cols[0]
	p.bloom(Vector2.ZERO, 1.6, gold, 0.45)
	p.back_rays(Vector2(0, 0.1), 1.7, Color(gold, 0.28), 14, p.t * 0.25, 0.1)
	var spots := [[Vector2(-0.9, -0.55), 0.3, 0.5], [Vector2(0.95, -0.7), 0.27, 1.2], [Vector2(-1.05, 0.65), 0.24, 2.2], [Vector2(1.0, 0.55), 0.3, 0.2], [Vector2(0.15, -1.05), 0.22, 2.8]]
	for i in spots.size():
		var s: Array = spots[i]
		p.speed_lines(s[0], (s[0] as Vector2), 2, 0.12, 0.35, Color(1, 0.92, 0.6, 0.4), 0.04)
		_coin(p, s[0], s[1], s[2] + p.t * 2.5, gold)
	_coin(p, Vector2(0, 0.12), 0.68, 0.3 + sin(p.t * 1.4) * 0.45, gold)
	twinkles(p, [Vector2(-0.22, -0.2), Vector2(0.62, -0.1), Vector2(-1.3, -0.1)], 0.3)


## A gold coin turning about its upright axis (`spin` radians).
static func _coin(p: IconPaint, c: Vector2, rr: float, spin: float, gold: Color) -> void:
	var w := maxf(absf(cos(spin)), 0.18)
	p.push_scaled(c, 0.0, Vector2(w, 1.0))
	p.shape(IconPaint.circle(Vector2(0.09 * signf(cos(spin)), 0), rr, 32), gold.darkened(0.35), 0.0, 1.0)
	p.shape(IconPaint.circle(Vector2.ZERO, rr, 32), gold, 1.1, 1.0, 0.0)
	p.stroke(IconPaint.circle(Vector2.ZERO, rr * 0.76, 32), Color(gold.darkened(0.3), 0.9), 0.06 * rr / 0.5, true)
	if w > 0.4:
		p.shape(IconPaint.star_pts(Vector2.ZERO, rr * 0.45, 5, 0.45), gold.lightened(0.25), 0.6, 0.5, 0.0)
	p.pop()


static func _neon_ring(p: IconPaint, cols: Array) -> void:
	var c0: Color = cols[0]
	var c1: Color = cols[1 % cols.size()]
	var pulse := 0.0 if p.t == 0.0 else fmod(p.t * 0.5, 1.0) * 0.2
	p.bloom(Vector2.ZERO, 1.4, c0, 0.35)
	for k in 3:
		var rr := 0.42 + k * 0.38 + pulse
		var ring := IconPaint.circle(Vector2.ZERO, rr, 48)
		p.stroke(ring, Color(0.12, 0.08, 0.22), 0.13, true)
		p.neon(ring, c0 if k % 2 == 0 else c1, 0.07, true)
	for i in 10:
		var a := TAU * i / 10.0 + 0.3
		p.neon(PackedVector2Array([polar(a, 1.2), polar(a, 1.45)]), c1 if i % 2 else c0, 0.05)
	p.glow(Vector2.ZERO, 0.6, c0.lerp(Color.WHITE, 0.5), 0.9)
	p.flare(Vector2.ZERO, 0.45, Color.WHITE)


static func _balloon(p: IconPaint, cols: Array) -> void:
	var c0: Color = cols[0]
	p.bloom(Vector2.ZERO, 1.4, c0, 0.4)
	# A twisted-balloon poodle: sausages joined at twists.
	var segs := [[Vector2(-0.6, 0.15), Vector2(0.35, 0.15)], [Vector2(0.42, 0.1), Vector2(0.62, -0.42)], [Vector2(0.62, -0.5), Vector2(1.05, -0.45)],
		[Vector2(0.32, 0.25), Vector2(0.4, 0.85)], [Vector2(-0.52, 0.25), Vector2(-0.6, 0.85)], [Vector2(-0.68, 0.05), Vector2(-0.95, -0.42)]]
	for s in segs:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var path := PackedVector2Array()
		for i in 9:
			path.append(a.lerp(b, i / 8.0))
		var poly := PackedVector2Array()
		var n := (b - a).normalized().orthogonal()
		for i in 9:
			poly.append(path[i] + n * 0.17 * sin(PI * (0.12 + 0.76 * i / 8.0)))
		for i in range(8, -1, -1):
			poly.append(path[i] - n * 0.17 * sin(PI * (0.12 + 0.76 * i / 8.0)))
		p.shape(poly, c0, 1.2)
	p.ball(Vector2(0.62, -0.5), 0.2, c0)
	# The tail mid-pop.
	pop_flash(p, Vector2(-1.0, -0.55), 0.3, cols[1 % cols.size()], 9)
	for k in 5:
		confetto(p, Vector2(-1.0, -0.55) + polar(-2.4 + k * 0.7, 0.45), 0.08, k * 1.3, cols[(k + 1) % cols.size()])
	twinkles(p, [Vector2(0.0, -0.05), Vector2(1.15, 0.6)], 0.22)


static func _disco(p: IconPaint, cols: Array) -> void:
	var spin := p.t * 0.8
	p.bloom(Vector2.ZERO, 1.6, cols[3 % cols.size()], 0.4)
	for k in 7:
		var a := 0.35 + k * 0.9 + spin * 0.4
		var tip := polar(a, 2.0)
		var side := polar(a + PI * 0.5, 0.3)
		var bc: Color = cols[k % cols.size()]
		p.fill(PackedVector2Array([Vector2.ZERO, tip + side, tip - side]), Color(bc.lerp(Color.WHITE, 0.3), 0.7), Color(bc, 0.0), polar(a, 1.0))
		p.glow(tip * 0.55, 0.25, bc, 0.5)
	p.stroke(PackedVector2Array([Vector2(0, -1.5), Vector2(0, -0.7)]), Color(0.75, 0.75, 0.85), 0.05)
	p.ball(Vector2.ZERO, 0.72, Color(0.12, 0.1, 0.22), 0.0)
	# Mirror tiles: a latitude / longitude grid on the sphere, each lit by its facing.
	var sun := Vector3(-0.5, -0.65, 0.6).normalized()
	var rad := 0.72
	for row in 8:
		var la0 := -PI * 0.5 + PI * row / 8.0
		var la1 := la0 + PI / 8.0
		for col in 12:
			var lo0 := -PI * 0.5 + PI * col / 12.0 + fmod(spin, PI / 12.0) - PI / 12.0
			var lo1 := lo0 + PI / 12.0
			if lo1 <= -PI * 0.5 or lo0 >= PI * 0.5:
				continue
			lo0 = maxf(lo0, -PI * 0.5)
			lo1 = minf(lo1, PI * 0.5)
			var quad := PackedVector2Array()
			for v in [[lo0, la0], [lo1, la0], [lo1, la1], [lo0, la1]]:
				quad.append(Vector2(sin(v[0]) * cos(v[1]), sin(v[1])) * rad)
			var mid_pt := (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25
			for q in 4:
				quad[q] = quad[q].lerp(mid_pt, 0.2)
			var lm := (lo0 + lo1) * 0.5
			var am := (la0 + la1) * 0.5
			var nrm := Vector3(sin(lm) * cos(am), sin(am), cos(lm) * cos(am))
			var lit := clampf(nrm.dot(sun), 0.0, 1.0)
			var tile_col := Color(0.3, 0.3, 0.48).lerp(Color(0.95, 0.97, 1.0), pow(lit, 1.2))
			var k2 := (row * 5 + col * 7 + int(spin * 6.0)) % 11
			if k2 == 0 or k2 == 6:
				tile_col = (cols[(row + col) % cols.size()] as Color).lerp(Color.WHITE, 0.25)
			p.fill(quad, tile_col.lightened(0.15), tile_col.darkened(0.1))
			if lit > 0.93:
				p.glow(mid_pt, 0.22, Color.WHITE, 0.9)
	p.ball(Vector2.ZERO, 0.72, Color(0.5, 0.5, 0.65, 0.0), 1.0, 1.0, 0.0)
	twinkles(p, [Vector2(-0.3, -0.35), Vector2(0.3, 0.1), Vector2(-0.1, 0.45)], 0.3)


static func _jackpot(p: IconPaint, c0: Color) -> void:
	p.bloom(Vector2.ZERO, 1.6, GOLD, 0.4)
	p.back_rays(Vector2.ZERO, 1.8, Color(GOLD, 0.25), 12, p.t * 0.3, 0.1)
	var frame := IconPaint.rect(Vector2(0, 0.05), Vector2(1.38, 0.7), 0.22)
	p.shape(frame, GOLD, 1.0)
	p.fill(IconPaint.rect(Vector2(0, 0.05), Vector2(1.2, 0.52), 0.12), Color(0.35, 0.05, 0.15), Color(0.15, 0.02, 0.1))
	for k in 3:
		var c := Vector2((k - 1) * 0.8, 0.05)
		p.fill(IconPaint.rect(c, Vector2(0.36, 0.48), 0.08), Color(1, 1, 1), Color(0.78, 0.76, 0.85))
		p.text("7", c + Vector2(0, 0.02), 0.82, Color(0.95, 0.15, 0.25))
	p.fill(IconPaint.rect(Vector2(0, -0.22), Vector2(1.2, 0.08)), Color(1, 1, 1, 0.35))
	for k in 9:
		for row in [-1.0, 1.0]:
			var on := p.t == 0.0 and k % 2 == 0 or p.t > 0.0 and (k + int(p.t * 6.0)) % 2 == 0
			var b := Vector2(-1.2 + k * 0.3, 0.05 + row * 0.62)
			p.ball(b, 0.06, Color(1, 1, 0.85) if on else Color(0.8, 0.55, 0.2), 0.8, 0.0, 0.0)
			if on:
				p.glow(b, 0.2, Color(1, 0.9, 0.5), 0.8)
	twinkles(p, [Vector2(1.3, -0.75), Vector2(-1.25, 0.8)], 0.26)
	_coin(p, Vector2(1.25, 0.8), 0.2, 0.6 + p.t * 3.0, c0)
	_coin(p, Vector2(-1.3, -0.72), 0.17, 1.9 + p.t * 3.0, c0)


static func _voxel(p: IconPaint, cols: Array) -> void:
	p.bloom(Vector2.ZERO, 1.4, cols[0], 0.4)
	# A figure's head and shoulders in cubes, the top rising away as it derezzes.
	var cubes := []
	for y in 7:
		var row_w := 2 if y < 3 else 4
		for x in row_w:
			var at := Vector2((x - (row_w - 1) * 0.5) * 0.3, (y - 3.0) * 0.28 + 0.2)
			cubes.append([at, y])
	for c in cubes:
		var at: Vector2 = c[0]
		var y: int = c[1]
		var lift := maxf(0.0, 2.5 - y) * 0.2
		if y < 3:
			at += Vector2(sin(at.x * 9.0 + y) * lift, -lift * 1.4 - (fmod(p.t * 0.3, 0.3) if p.t > 0.0 else 0.0))
		_cube(p, at, 0.13 * (1.0 - lift * 0.5), cols[(y + int(at.x * 10.0) + 10) % cols.size()], 1.0 - lift * 0.6)
	for i in 6:
		var at2 := Vector2(-0.8 + i * 0.32, -1.1 + sin(i * 2.0) * 0.2)
		_cube(p, at2, 0.06, cols[i % cols.size()], 0.7)
		p.glow(at2, 0.18, cols[i % cols.size()], 0.6)


## An isometric cube: a light top, a mid left and a dark right face.
static func _cube(p: IconPaint, c: Vector2, s: float, col: Color, a := 1.0) -> void:
	var top := c + Vector2(0, -s)
	var pts := PackedVector2Array([top + Vector2(0, -s * 0.5), top + Vector2(s, 0), c + Vector2(s, s * 0.5) + Vector2(0, s * 0.5), c + Vector2(0, s * 1.5), c + Vector2(-s, s), top + Vector2(-s, 0)])
	p.shape(pts, Color(col, a), 0.0, 0.5, 0.4)
	p.fill(PackedVector2Array([top + Vector2(0, -s * 0.5), top + Vector2(s, 0), top + Vector2(0, s * 0.5), top + Vector2(-s, 0)]), Color(col.lightened(0.45), a))
	p.fill(PackedVector2Array([top + Vector2(0, s * 0.5), top + Vector2(s, 0), c + Vector2(s, s), c + Vector2(0, s * 1.5)]), Color(col.darkened(0.3), a))


static func _ghost(p: IconPaint, c0: Color, c1: Color) -> void:
	p.bloom(Vector2.ZERO, 1.4, c1, 0.45)
	var bob := sin(p.t * 2.0) * 0.06 if p.t > 0.0 else 0.0
	var body := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		body.append(Vector2(cos(a) * 0.62, sin(a) * 0.68 - 0.1))
	for i in 13:
		var x := 0.62 - 1.24 * i / 12.0
		body.append(Vector2(x + sin(i * 1.3) * 0.04, 0.62 + 0.12 * sin(i * PI * 0.5 + p.t * 3.0) + absf(x) * 0.15))
	# Fading after-images trail it up the card.
	for k in 2:
		p.push(Vector2(-0.3 - k * 0.32, 0.38 + k * 0.32 + bob), -0.15, 0.85 - k * 0.15)
		p.fill(body, Color(c1, 0.25 - k * 0.1), Color(c1, 0.0))
		p.pop()
	p.push(Vector2(0.15, -0.05 + bob), 0.12, 1.0)
	p.shape(body, c0, 1.0)
	for side in [-1.0, 1.0]:
		p.fill(IconPaint.ellipse(Vector2(side * 0.22, -0.18), 0.1, 0.15), UiKit.INK)
		p.fill(IconPaint.circle(Vector2(side * 0.22 - 0.03, -0.24), 0.035), Color.WHITE)
		p.fill(IconPaint.ellipse(Vector2(side * 0.36, 0.06), 0.1, 0.06), Color(1.0, 0.5, 0.7, 0.6))
	p.fill(IconPaint.ellipse(Vector2(0, 0.08), 0.09, 0.07), UiKit.INK)
	p.pop()
	twinkles(p, [Vector2(0.9, -0.95), Vector2(-1.0, -0.5)], 0.22, Color(0.9, 0.9, 1.0))


static func _snow_globe(p: IconPaint, cols: Array) -> void:
	var glass: Color = cols[1 % cols.size()]
	p.ground(Vector2(0, 1.02), 0.95, 0.18)
	var base := PackedVector2Array([Vector2(-0.72, 0.62), Vector2(0.72, 0.62), Vector2(0.88, 1.0), Vector2(-0.88, 1.0)])
	p.shape(base, Color(0.85, 0.3, 0.38), 0.9)
	p.fill(IconPaint.rect(Vector2(0, 0.78), Vector2(0.78, 0.05)), GOLD)
	var globe := IconPaint.circle(Vector2(0, -0.12), 0.82, 48)
	p.fill(globe, Color(0.12, 0.22, 0.45), Color(0.3, 0.55, 0.8))
	p.fill(IconPaint.ellipse(Vector2(0, 0.52), 0.6, 0.14), Color.WHITE, Color(0.8, 0.88, 1.0))
	# A little pine in the globe.
	for k in 3:
		var y := 0.38 - k * 0.28
		p.shape(PackedVector2Array([Vector2(0, y - 0.42), Vector2(0.34 - k * 0.06, y), Vector2(-0.34 + k * 0.06, y)]), Color(0.2, 0.72, 0.42), 0.4, 0.6, 0.0)
	p.shape(IconPaint.star_pts(Vector2(0, -0.5), 0.13, 5, 0.45), GOLD, 0.6, 0.5, 0.0)
	p.glow(Vector2(0, -0.5), 0.3, GOLD, 0.7)
	for i in 14:
		var a := i * 2.4
		var d := 0.2 + fmod(i * 0.37, 0.6)
		var c := Vector2(0, -0.12) + polar(a + p.t * 0.6, d)
		p.ball(c, 0.035 + 0.015 * float(i % 2), Color.WHITE, 0.0, 0.0, 0.0)
	# The glass: a rim and two reflections.
	p.stroke(globe, Color(glass.lerp(Color.WHITE, 0.6), 0.9), 0.06, true)
	var arc := PackedVector2Array()
	for i in 10:
		arc.append(Vector2(0, -0.12) + polar(-2.75 + i * 0.1, 0.68))
	p.stroke(arc, Color(1, 1, 1, 0.85), 0.09)
	p.fill(IconPaint.ellipse(Vector2(0.45, 0.15), 0.06, 0.16, 0.5), Color(1, 1, 1, 0.35))
	p.glow(Vector2(-0.42, -0.6), 0.4, Color.WHITE, 0.4)
	twinkles(p, [Vector2(0.8, -0.85), Vector2(-1.0, 0.1)], 0.2)


static func _black_hole(p: IconPaint, cols: Array) -> void:
	var c0: Color = cols[0]
	var c1: Color = cols[1 % cols.size()]
	var c2: Color = cols[2 % cols.size()]
	var spin := p.t * 0.9
	var tilt := -0.22
	p.bloom(Vector2.ZERO, 1.8, c0, 0.55)
	# The far half of the accretion disc, the hole with its photon ring, then the near half.
	_disc(p, cols, tilt, spin, true)
	p.bloom(Vector2.ZERO, 0.95, c2, 0.8)
	p.shape(IconPaint.circle(Vector2.ZERO, 0.5, 44), Color(0.03, 0.0, 0.07), 0.0, 1.0, 0.0)
	p.stroke(IconPaint.circle(Vector2.ZERO, 0.53, 44), Color(c2.lerp(Color.WHITE, 0.3), 0.95), 0.05, true)
	p.glow(Vector2(-0.2, -0.38), 0.4, c2, 0.5)
	_disc(p, cols, tilt, spin, false)
	# Debris spiralling in.
	for i in 8:
		var a3 := i * 0.8 + spin
		var d := 1.45 - fmod(i * 0.13 + p.t * 0.15, 0.9)
		var c := Vector2(cos(a3) * d * 1.05, sin(a3) * d * 0.4).rotated(tilt)
		p.shape(IconPaint.star_pts(c, 0.08, 4, 0.4, a3), (cols[i % cols.size()] as Color).lightened(0.3), 0.0, 0.5, 0.0)
		p.glow(c, 0.18, cols[i % cols.size()], 0.6)
	p.flare(Vector2(1.0, -0.3), 0.32, Color.WHITE)
	p.flare(Vector2(-0.55, -0.55), 0.2, c1.lerp(Color.WHITE, 0.5))


## Half the accretion disc: banded rings of light (the far half with `far`).
static func _disc(p: IconPaint, cols: Array, tilt: float, spin: float, far: bool) -> void:
	for k in 6:
		var rr := 0.62 + k * 0.15
		var arc := PackedVector2Array()
		for i in 29:
			var a := (PI if far else 0.0) + PI * i / 28.0
			arc.append(Vector2(cos(a) * rr * 1.55, sin(a) * rr * 0.36).rotated(tilt))
		var col: Color = (cols[0] as Color).lerp(cols[1 % cols.size()], k / 5.0)
		var bright := 0.75 + 0.25 * sin(spin * 2.0 + k * 1.3)
		p.stroke(arc, col.darkened(0.45 if far else 0.25), 0.11)
		p.stroke(arc, Color(col.lightened(0.25), bright), 0.05)
		p.line(arc, Color(col, 0.35 * bright), 0.05)

static func _tickets(p: IconPaint, cols: Array) -> void:
	p.bloom(Vector2.ZERO, 1.4, cols[0], 0.35)
	var flutter := sin(p.t * 2.5) * 0.08 if p.t > 0.0 else 0.0
	for k in 4:
		var c := Vector2(-0.75 + k * 0.5, 0.45 - k * 0.32)
		_ticket(p, c, 0.95, -0.5 + k * 0.32 + flutter * (1.0 if k % 2 else -1.0), cols[k % cols.size()])
	p.speed_lines(Vector2(-0.95, 0.75), Vector2(1, -0.6), 3, 0.18, 0.45, Color(1, 1, 1, 0.4))
	twinkles(p, [Vector2(1.05, -0.95), Vector2(-1.1, -0.35)], 0.22)


## A carnival ticket: notched ends, a printed border and a star.
static func _ticket(p: IconPaint, c: Vector2, w: float, rot: float, col: Color) -> void:
	p.push(c, rot, 1.0)
	var hw := w * 0.5
	var hh := w * 0.27
	var pts := PackedVector2Array()
	for v in [Vector2(-hw, -hh), Vector2(hw, -hh)]:
		pts.append(v)
	for i in 7:
		var a := -PI * 0.5 + PI * i / 6.0
		pts.append(Vector2(hw, 0) + Vector2(-cos(a), sin(a)) * hh * 0.32)
	pts.append(Vector2(hw, hh))
	pts.append(Vector2(-hw, hh))
	for i in 7:
		var a := PI * 0.5 - PI * i / 6.0
		pts.append(Vector2(-hw, 0) + Vector2(cos(a), sin(a)) * hh * 0.32)
	p.shape(pts, col, 0.9)
	p.stroke(IconPaint.rect(Vector2.ZERO, Vector2(hw * 0.7, hh * 0.62), 0.04), Color(col.darkened(0.4), 0.8), 0.035, true)
	p.stroke(PackedVector2Array([Vector2(hw * 0.42, -hh * 0.62), Vector2(hw * 0.42, hh * 0.62)]), Color(col.darkened(0.45), 0.7), 0.025)
	p.shape(IconPaint.star_pts(Vector2(-hw * 0.12, 0), hh * 0.42, 5, 0.45), Color(1, 0.98, 0.9), 0.4, 0.4, 0.0)
	p.pop()


static func _pinata(p: IconPaint, cols: Array) -> void:
	pop_flash(p, Vector2(0.05, 0.05), 0.45, Color(1.0, 0.9, 0.5), 10)
	# The burro split down its middle, both halves flying apart.
	for side in [-1.0, 1.0]:
		p.push(Vector2(side * 0.42, -0.05 + (0.0 if side < 0 else 0.05)), side * 0.28, 1.0)
		_pinata_half(p, cols, side)
		p.pop()
	# Candy spilling out.
	for i in 9:
		var a := -PI * 0.5 + (i - 4) * 0.42
		var c := Vector2(0.05, 0.05) + polar(a, 0.65 + 0.2 * float(i % 2)) + Vector2(0, 0.35)
		if i % 3 == 0:
			_candy(p, c, 0.13, a, cols[i % cols.size()])
		else:
			p.ball(c, 0.09, cols[(i + 2) % cols.size()], 1.0, 0.7, 0.6)
	twinkles(p, [Vector2(0.0, -0.95), Vector2(1.2, 0.85)], 0.22)


## Half a pinata burro (side -1 the head end, +1 the tail end), fringed in stripes.
static func _pinata_half(p: IconPaint, cols: Array, side: float) -> void:
	var body := PackedVector2Array()
	if side < 0.0:
		body = PackedVector2Array([Vector2(0.15, -0.35), Vector2(-0.45, -0.35), Vector2(-0.55, -0.95), Vector2(-0.95, -0.95), Vector2(-0.95, -0.7), Vector2(-0.8, -0.6),
			Vector2(-0.8, 0.2), Vector2(-0.7, 0.2), Vector2(-0.7, 0.62), Vector2(-0.48, 0.62), Vector2(-0.48, 0.25), Vector2(0.05, 0.25), Vector2(-0.05, 0.05), Vector2(0.12, -0.12)])
	else:
		body = PackedVector2Array([Vector2(-0.15, -0.35), Vector2(0.62, -0.35), Vector2(0.75, -0.15), Vector2(0.95, -0.35), Vector2(0.9, 0.0), Vector2(0.72, 0.15),
			Vector2(0.72, 0.62), Vector2(0.5, 0.62), Vector2(0.5, 0.25), Vector2(-0.05, 0.25), Vector2(0.05, 0.08), Vector2(-0.1, -0.12)])
	p.shape(body, cols[0], 0.0)
	for k in 6:
		var y := -1.0 + k * 0.28
		var stripe := PackedVector2Array([Vector2(-1.2, y), Vector2(1.2, y), Vector2(1.2, y + 0.14), Vector2(-1.2, y + 0.14)])
		for part in Geometry2D.intersect_polygons(body, stripe):
			p.fill(part, (cols[(k + 1) % cols.size()] as Color).lightened(0.15), (cols[(k + 1) % cols.size()] as Color).darkened(0.1))
	for part in Geometry2D.intersect_polygons(body, IconPaint.ellipse(Vector2(side * 0.1, -0.6), 0.9, 0.35)):
		p.fill(part, Color(1, 1, 1, 0.38), Color(1, 1, 1, 0.0))
	p.stroke(body, UiKit.INK, IconPaint.OUTLINE, true)
	if side < 0.0:
		p.fill(IconPaint.circle(Vector2(-0.72, -0.78), 0.06), UiKit.INK)


## A wrapped sweet: a glossy ball with twisted ends.
static func _candy(p: IconPaint, c: Vector2, rr: float, rot: float, col: Color) -> void:
	var d := Vector2(cos(rot), sin(rot))
	var n := d.orthogonal()
	for s in [-1.0, 1.0]:
		p.shape(PackedVector2Array([c + d * s * rr * 0.8, c + d * s * rr * 1.7 + n * rr * 0.6, c + d * s * rr * 1.7 - n * rr * 0.6]), col.lightened(0.2), 0.3, 0.6, 0.5)
	p.ball(c, rr, col, 1.0, 0.7, 0.5)


static func _party_popper(p: IconPaint, cols: Array) -> void:
	var mouth := Vector2(-0.15, 0.12)
	# Streamers and confetti erupting up and right.
	for i in 6:
		var a := -1.95 + i * 0.3
		var path := PackedVector2Array()
		for j in 10:
			var f := j / 9.0
			path.append(mouth + polar(a, 0.2 + f * 1.25) + polar(a + PI * 0.5, sin(f * 8.0 + i + p.t * 4.0) * 0.08 * f))
		p.shape(IconPaint.band(path, 0.09, 0.05), cols[i % cols.size()], 0.6, 0.6, 0.5)
	for i in 9:
		var a2 := -2.2 + i * 0.27
		confetto(p, mouth + polar(a2, 1.0 + 0.3 * float(i % 3)), 0.09, a2 * 3.0, cols[(i + 1) % cols.size()])
	p.glow(mouth, 0.55, Color(1, 0.95, 0.7), 0.9)
	p.flare(mouth + Vector2(0.05, -0.05), 0.45, Color.WHITE, 0.3)
	# The cone, pointing down-left, banded.
	var cone := PackedVector2Array([Vector2(-1.15, 1.05), mouth + Vector2(-0.32, -0.18), mouth + Vector2(0.22, 0.3)])
	p.shape(cone, cols[0], 1.0)
	for k in 2:
		var f := 0.35 + k * 0.3
		var band_pts := PackedVector2Array([cone[0].lerp(cone[1], f), cone[0].lerp(cone[1], f + 0.12), cone[0].lerp(cone[2], f + 0.12), cone[0].lerp(cone[2], f)])
		p.fill(band_pts, (cols[1 % cols.size()] as Color).lightened(0.1), (cols[1 % cols.size()] as Color).darkened(0.15))
	p.shape(IconPaint.ellipse(mouth + Vector2(-0.05, 0.06), 0.33, 0.13, 0.83), GOLD, 0.8, 1.0, 0.0)
	p.fill(IconPaint.ellipse(mouth + Vector2(-0.05, 0.06), 0.24, 0.07, 0.83), Color(0.35, 0.15, 0.1))


static func _popcorn(p: IconPaint, cols: Array) -> void:
	p.bloom(Vector2(0, -0.2), 1.3, Color(1.0, 0.85, 0.45), 0.45)
	# Kernels bursting over the bucket.
	var spots := [Vector2(-0.4, -0.45), Vector2(0.05, -0.62), Vector2(0.45, -0.42), Vector2(-0.15, -0.3), Vector2(0.25, -0.28),
		Vector2(-0.95, -0.95), Vector2(0.95, -1.0), Vector2(0.15, -1.15), Vector2(-0.5, -1.1), Vector2(1.1, -0.35)]
	for i in spots.size():
		var c: Vector2 = spots[i]
		if i >= 5:
			p.speed_lines(c, c - Vector2(0, -0.4), 1, 0.0, 0.28, Color(1, 1, 1, 0.35), 0.04)
		_kernel(p, c, 0.2 if i < 5 else 0.15, i * 1.1, cols)
	var bucket := PackedVector2Array([Vector2(-0.62, -0.18), Vector2(0.62, -0.18), Vector2(0.46, 1.08), Vector2(-0.46, 1.08)])
	p.shape(bucket, Color(0.95, 0.15, 0.25), 0.0)
	for k in 3:
		var x := -0.42 + k * 0.42
		var stripe := PackedVector2Array([Vector2(x - 0.1, -0.18), Vector2(x + 0.1, -0.18), Vector2(x * 0.75 + 0.08, 1.08), Vector2(x * 0.75 - 0.08, 1.08)])
		p.fill(stripe, Color(1, 0.98, 0.94), Color(0.85, 0.8, 0.82))
	for part in Geometry2D.intersect_polygons(bucket, IconPaint.ellipse(Vector2(-0.3, 0.2), 0.25, 0.8)):
		p.fill(part, Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.0))
	p.stroke(bucket, UiKit.INK, IconPaint.OUTLINE, true)
	p.shape(IconPaint.rect(Vector2(0, -0.18), Vector2(0.68, 0.08), 0.05), Color(0.95, 0.15, 0.25), 0.6, 1.0, 0.0)
	twinkles(p, [Vector2(-1.15, -0.25), Vector2(0.75, -0.75)], 0.2)


## A popped kernel: a knot of cream puffs with a golden heart.
static func _kernel(p: IconPaint, c: Vector2, s: float, rot: float, cols: Array) -> void:
	var puff: PackedVector2Array = IconPaint.circle(c, s * 0.5, 20)
	for i in 4:
		var m := Geometry2D.merge_polygons(puff, IconPaint.circle(c + polar(rot + i * 1.6, s * 0.45), s * (0.42 + 0.08 * float(i % 2)), 20))
		if not m.is_empty():
			puff = m[0]
	p.shape(puff, cols[0], 0.9, 0.7, 0.6)
	p.fill(IconPaint.circle(c + polar(rot + 2.4, s * 0.25), s * 0.2), (cols[2 % cols.size()] as Color), (cols[2 % cols.size()] as Color).darkened(0.25))

static func _scuffle(p: IconPaint, cols: Array) -> void:
	var cloud: Color = cols[0]
	var shake := Vector2(sin(p.t * 17.0), cos(p.t * 13.0)) * 0.025 if p.t > 0.0 else Vector2.ZERO
	for i in 6:
		var a := TAU * i / 6.0 + 0.4
		p.speed_lines(polar(a, 1.25, 0.8), polar(a, 1.0), 1, 0.0, 0.3, Color(1, 1, 1, 0.5), 0.05)
	var puffs := []
	for k in 9:
		var a2 := TAU * k / 9.0
		puffs.append([polar(a2, 0.55, 0.72) + shake, 0.38 + 0.06 * float(k % 2)])
	puffs.append([shake, 0.55])
	var outline := PackedVector2Array()
	var merged: Array = [IconPaint.circle(puffs[0][0], puffs[0][1], 24)]
	for k in range(1, puffs.size()):
		var next := Geometry2D.merge_polygons(merged[0], IconPaint.circle(puffs[k][0], puffs[k][1], 24))
		if not next.is_empty():
			merged = [next[0]]
	outline = merged[0]
	p.shape(outline, cloud, 0.0)
	for k in puffs.size():
		p.fill(IconPaint.circle((puffs[k][0] as Vector2) + Vector2(-0.06, -0.08), (puffs[k][1] as float) * 0.6, 20), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0))
	p.stroke(outline, UiKit.INK, IconPaint.OUTLINE, true)
	# A sneaker and a fist poking out of the dust.
	p.ball(Vector2(-0.95, 0.35) + shake, 0.2, Color(1.0, 0.85, 0.7), 0.8)
	p.shape(IconPaint.rect(Vector2(1.0, 0.45) + shake, Vector2(0.26, 0.12), 0.1, -0.3), Color(1.0, 0.3, 0.35), 0.8)
	var gold: Color = cols[3 % cols.size()]
	for k in 4:
		var a3 := -2.6 + k * 0.6
		p.shape(IconPaint.star_pts(polar(a3, 1.05, 0.95), 0.15, 5, 0.45, a3 + p.t), gold, 1.0, 0.6)
	twinkles(p, [Vector2(0.6, -0.95)], 0.22)


static func _brain_freeze(p: IconPaint, cols: Array) -> void:
	var ice: Color = cols[0]
	var deep: Color = cols[1 % cols.size()]
	p.bloom(Vector2.ZERO, 1.5, deep, 0.45)
	for i in 10:
		var a := TAU * i / 10.0 + 0.2
		var c := polar(a, 1.15 + 0.12 * float(i % 2))
		p.shape(PackedVector2Array([c + polar(a, 0.22), c + polar(a + 1.8, 0.07), c + polar(a - 1.8, 0.07)]), ice.lightened(0.2), 0.6, 0.5, 0.4)
	# A glassy ice block, seen from slightly above.
	var front := IconPaint.rect(Vector2(-0.08, 0.15), Vector2(0.62, 0.6), 0.1)
	var top := PackedVector2Array([Vector2(-0.7, -0.45), Vector2(0.54, -0.45), Vector2(0.8, -0.72), Vector2(-0.44, -0.72)])
	var side := PackedVector2Array([Vector2(0.54, -0.45), Vector2(0.8, -0.72), Vector2(0.8, 0.5), Vector2(0.54, 0.75)])
	p.shape(top + PackedVector2Array([Vector2(0.8, 0.5), Vector2(0.54, 0.75), Vector2(-0.7, 0.75)]), deep, 0.0, 1.0, 1.0)
	p.fill(front, Color(ice, 0.75), Color(deep, 0.9))
	p.fill(top, Color(1, 1, 1, 0.9), Color(ice, 0.9))
	p.fill(side, deep.darkened(0.15), deep.darkened(0.4))
	# A frozen zombie brain inside.
	p.shape(IconPaint.ellipse(Vector2(-0.08, 0.2), 0.36, 0.28), Color(1.0, 0.6, 0.72), 0.6, 0.7, 0.0)
	p.stroke(PackedVector2Array([Vector2(-0.08, -0.06), Vector2(-0.12, 0.1), Vector2(-0.04, 0.25), Vector2(-0.08, 0.46)]), Color(0.7, 0.25, 0.4, 0.8), 0.04)
	p.stroke(PackedVector2Array([Vector2(-0.35, 0.12), Vector2(-0.2, 0.22), Vector2(-0.32, 0.34)]), Color(0.7, 0.25, 0.4, 0.8), 0.035)
	p.stroke(PackedVector2Array([Vector2(0.2, 0.08), Vector2(0.08, 0.2), Vector2(0.2, 0.32)]), Color(0.7, 0.25, 0.4, 0.8), 0.035)
	p.fill(front, Color(ice.lightened(0.4), 0.35), Color(ice, 0.15))
	p.fill(PackedVector2Array([Vector2(-0.58, 0.55), Vector2(-0.46, 0.55), Vector2(-0.05, -0.38), Vector2(-0.17, -0.38)]), Color(1, 1, 1, 0.55))
	p.fill(PackedVector2Array([Vector2(-0.35, 0.62), Vector2(-0.3, 0.62), Vector2(0.06, -0.2), Vector2(0.01, -0.2)]), Color(1, 1, 1, 0.35))
	p.stroke(top + PackedVector2Array([Vector2(0.8, 0.5), Vector2(0.54, 0.75), Vector2(-0.7, 0.75)]), UiKit.INK, IconPaint.OUTLINE, true)
	p.stroke(PackedVector2Array([Vector2(-0.7, -0.45), Vector2(0.54, -0.45), Vector2(0.54, 0.75)]), Color(1, 1, 1, 0.7), 0.035)
	twinkles(p, [Vector2(0.7, -0.68), Vector2(-0.62, -0.42), Vector2(1.0, 0.85)], 0.25, Color(0.85, 0.97, 1.0))


static func _strike(p: IconPaint, cols: Array) -> void:
	var flash: Color = cols[0]
	pop_flash(p, Vector2(0.1, -0.05), 0.55, flash, 12)
	var pins := [[Vector2(-0.6, -0.1), -0.7], [Vector2(0.75, -0.25), 0.8], [Vector2(0.25, -0.55), 0.35], [Vector2(-0.15, 0.25), -0.25]]
	for pn in pins:
		var tumble: float = pn[1] + (p.t * 1.5 * signf(pn[1]) if p.t > 0.0 else 0.0)
		_pin(p, pn[0], 0.95, tumble)
	p.speed_lines(Vector2(-0.55, 0.75), Vector2(1, -0.12), 3, 0.15, 0.6, Color(1, 1, 1, 0.5))
	p.ball(Vector2(-0.6, 0.78), 0.4, Color(0.2, 0.3, 0.8))
	for k in 3:
		p.fill(IconPaint.circle(Vector2(-0.62 + k * 0.1, 0.62 + (k % 2) * 0.08), 0.045), UiKit.INK)
	twinkles(p, [Vector2(1.15, 0.55), Vector2(-1.1, -0.75)], 0.22)


## A bowling pin, `h` tall, tumbling by `rot`.
static func _pin(p: IconPaint, c: Vector2, h: float, rot: float) -> void:
	p.push(c, rot, h)
	var pts := PackedVector2Array()
	var prof := [[-0.5, 0.0], [-0.46, 0.08], [-0.38, 0.11], [-0.28, 0.08], [-0.18, 0.06], [-0.05, 0.11], [0.12, 0.17], [0.3, 0.15], [0.45, 0.09], [0.5, 0.0]]
	for v in prof:
		pts.append(Vector2(v[1], v[0]))
	for i in range(prof.size() - 1, -1, -1):
		pts.append(Vector2(-prof[i][1], prof[i][0]))
	p.shape(pts, CREAM, 1.0, 1.0 / h)
	for y in [-0.2, -0.13]:
		p.fill(IconPaint.rect(Vector2(0, y), Vector2(0.075, 0.022)), Color(0.92, 0.12, 0.2))
	p.pop()


static func _ko(p: IconPaint, cols: Array) -> void:
	var c0: Color = cols[0]
	var c1: Color = cols[1 % cols.size()]
	var c2: Color = cols[2 % cols.size()]
	var throb := 1.0 + (0.05 * sin(p.t * 7.0) if p.t > 0.0 else 0.0)
	p.back_rays(Vector2.ZERO, 1.8, Color(c0, 0.35), 16, p.t * 0.4, 0.09)
	p.push(Vector2.ZERO, 0.0, throb)
	var burst := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		burst.append(Vector2(cos(a) * 1.45, sin(a) * 0.95) * (1.0 if i % 2 == 0 else 0.72 + 0.08 * sin(i * 3.1)))
	p.shape(burst, c2, 0.5)
	p.fill(IconPaint.star_pts(Vector2.ZERO, 0.75, 12, 0.7, 0.13), c1.lightened(0.15), c1)
	p.text("K.O.!", Vector2(0, 0.02), 0.82, c0, UiKit.INK, -0.12)
	p.pop()
	twinkles(p, [Vector2(-1.2, -0.75), Vector2(1.15, 0.8)], 0.24)


static func _balloon_lift(p: IconPaint, cols: Array) -> void:
	var bob := sin(p.t * 1.6) * 0.07 if p.t > 0.0 else 0.0
	p.bloom(Vector2(0, -0.3), 1.4, cols[2 % cols.size()], 0.35)
	var hand := Vector2(0, 0.5 + bob)
	var tops := [Vector2(-0.62, -0.62), Vector2(0.05, -0.92), Vector2(0.68, -0.55)]
	for k in 3:
		var b: Vector2 = tops[k] + Vector2(0, bob)
		var sway := sin(p.t * 2.0 + k) * 0.04 if p.t > 0.0 else 0.0
		var string := PackedVector2Array()
		for i in 7:
			var f := i / 6.0
			string.append(hand.lerp(b + Vector2(0, 0.42), f) + Vector2(sin(f * 6.0 + k) * 0.03 + sway * f, 0))
		p.stroke(string, Color(1, 1, 1, 0.8), 0.025)
		p.push(b + Vector2(sway, 0), sway, 1.0)
		var shape := PackedVector2Array()
		for i in 36:
			var a := TAU * i / 36.0
			shape.append(Vector2(cos(a) * 0.34, sin(a) * 0.42 + (0.05 * pow(maxf(sin(a), 0.0), 4.0))))
		p.shape(shape, cols[k % cols.size()], 1.3)
		p.shape(PackedVector2Array([Vector2(0, 0.42), Vector2(0.07, 0.52), Vector2(-0.07, 0.52)]), cols[k % cols.size()], 0.0, 0.6, 0.0)
		p.pop()
	# A little zombie head along for the ride.
	var head := hand + Vector2(0, 0.28)
	p.shape(IconPaint.ellipse(head, 0.3, 0.26), Color(0.55, 0.85, 0.4), 1.0)
	for side in [-1.0, 1.0]:
		p.ball(head + Vector2(side * 0.11, -0.04), 0.075, Color.WHITE, 0.6, 0.5, 0.0)
		p.fill(IconPaint.circle(head + Vector2(side * 0.11 + 0.02, -0.03), 0.03), UiKit.INK)
	p.stroke(PackedVector2Array([head + Vector2(-0.1, 0.12), head + Vector2(0.0, 0.15), head + Vector2(0.1, 0.11)]), UiKit.INK, 0.035)
	twinkles(p, [Vector2(1.15, -1.0), Vector2(-1.15, 0.2)], 0.2)


static func _thunder(p: IconPaint, cols: Array) -> void:
	var bolt_col: Color = cols[0]
	var sky: Color = cols[2 % cols.size()]
	var strike := 1.0 if p.t == 0.0 else (1.0 if fmod(p.t, 1.6) < 0.9 or fmod(p.t * 7.0, 1.0) < 0.5 else 0.35)
	p.bloom(Vector2(0, 0.2), 1.5, cols[1 % cols.size()], 0.45 * strike)
	# The cloud.
	var cloud: PackedVector2Array = IconPaint.circle(Vector2(-0.45, -0.6), 0.4, 24)
	for pf in [[Vector2(0.05, -0.82), 0.48], [Vector2(0.55, -0.55), 0.38], [Vector2(0, -0.45), 0.42], [Vector2(-0.85, -0.42), 0.28], [Vector2(0.9, -0.38), 0.26]]:
		var m := Geometry2D.merge_polygons(cloud, IconPaint.circle(pf[0], pf[1], 24))
		if not m.is_empty():
			cloud = m[0]
	var bolt := PackedVector2Array([Vector2(0.1, -0.45), Vector2(-0.38, 0.38), Vector2(-0.02, 0.36), Vector2(-0.3, 1.25), Vector2(0.48, 0.12), Vector2(0.1, 0.14), Vector2(0.42, -0.45)])
	p.glow(Vector2(0.05, 0.4), 1.0, bolt_col, 0.7 * strike)
	p.shape(bolt, bolt_col.lerp(Color.WHITE, 0.2 * strike), 1.2)
	p.beam(bolt, Color(1, 1, 1, 0.55 * strike), Color(bolt_col, 0.0))
	p.shape(cloud, sky.darkened(0.35), 0.0)
	for pf in [[Vector2(0.05, -0.9), 0.32], [Vector2(-0.48, -0.7), 0.26], [Vector2(0.55, -0.65), 0.24]]:
		p.fill(IconPaint.circle(pf[0], pf[1], 20), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.0))
	p.stroke(cloud, UiKit.INK, IconPaint.OUTLINE, true)
	for i in 5:
		var x := -1.0 + i * 0.5
		p.stroke(PackedVector2Array([Vector2(x, 0.0), Vector2(x - 0.1, 0.35)]), Color(sky.lightened(0.4), 0.6), 0.04)
	twinkles(p, [Vector2(-0.3, 1.15), Vector2(0.45, 0.15)], 0.3, bolt_col.lerp(Color.WHITE, 0.6))


static func _rainbow(p: IconPaint, cols: Array) -> void:
	var shimmer := p.t * 0.5
	p.bloom(Vector2(0, 0.2), 1.6, Color(1, 0.85, 0.6), 0.35)
	var n := cols.size()
	for k in n:
		var outer := 1.25 - k * 0.13
		var inner := outer - 0.13
		var pts := PackedVector2Array()
		for i in 33:
			var a := PI + PI * i / 32.0
			pts.append(Vector2(cos(a), sin(a)) * outer + Vector2(0, 0.45))
		for i in range(32, -1, -1):
			var a := PI + PI * i / 32.0
			pts.append(Vector2(cos(a), sin(a)) * inner + Vector2(0, 0.45))
		var col: Color = cols[k]
		p.fill(pts, col.lightened(0.2), col.darkened(0.1))
	var whole := PackedVector2Array()
	for i in 33:
		var a2 := PI + PI * i / 32.0
		whole.append(Vector2(cos(a2), sin(a2)) * 1.25 + Vector2(0, 0.45))
	var low := 1.25 - n * 0.13
	for i in range(32, -1, -1):
		var a2 := PI + PI * i / 32.0
		whole.append(Vector2(cos(a2), sin(a2)) * low + Vector2(0, 0.45))
	var sheen := PackedVector2Array()
	for i in 33:
		var a3 := PI + PI * i / 32.0
		sheen.append(Vector2(cos(a3), sin(a3)) * 1.17 + Vector2(0, 0.45))
	p.stroke(sheen, Color(1, 1, 1, 0.45), 0.05)
	p.stroke(whole, UiKit.INK, IconPaint.OUTLINE, true)
	for side in [-1.0, 1.0]:
		var cloud: PackedVector2Array = IconPaint.circle(Vector2(side * 1.0, 0.52), 0.26, 20)
		for pf in [[Vector2(side * 0.72, 0.6), 0.22], [Vector2(side * 1.28, 0.62), 0.2], [Vector2(side * 0.98, 0.7), 0.24]]:
			var m := Geometry2D.merge_polygons(cloud, IconPaint.circle(pf[0], pf[1], 20))
			if not m.is_empty():
				cloud = m[0]
		p.shape(cloud, Color.WHITE, 1.0)
	var spots := []
	for i in 5:
		spots.append(Vector2(cos(PI + PI * (i + 0.5) / 5.0 + shimmer * 0.0), sin(PI + PI * (i + 0.5) / 5.0)) * (0.95 + 0.25 * float(i % 2)) + Vector2(0, 0.45))
	twinkles(p, spots, 0.22)


static func _ufo(p: IconPaint, cols: Array) -> void:
	var beam_col: Color = cols[0]
	var hover := sin(p.t * 1.8) * 0.05 if p.t > 0.0 else 0.0
	var top := Vector2(0, -0.45 + hover)
	p.bloom(Vector2(0, 0.3), 1.5, beam_col, 0.35)
	p.ground(Vector2(0, 1.12), 0.75, 0.16, 0.6)
	# The tractor beam with rising rings, lifting a zombie.
	p.beam(PackedVector2Array([top + Vector2(-0.32, 0.15), top + Vector2(0.32, 0.15), Vector2(0.85, 1.15), Vector2(-0.85, 1.15)]), Color(beam_col, 0.6), Color(beam_col, 0.12))
	var lift := fmod(p.t * 0.35, 1.0) * 0.25 if p.t > 0.0 else 0.1
	_zombie_lifted(p, Vector2(0.0, 0.72 - lift), lift * 2.0 - 0.15)
	for k in 3:
		var y := 1.05 - fmod(k * 0.35 + p.t * 0.4, 1.05)
		var w := lerpf(0.32, 0.85, (y - top.y - 0.15) / (1.15 - top.y - 0.15))
		p.neon(IconPaint.ellipse(Vector2(0, y), w * 0.95, 0.07, 0.0, 28), beam_col, 0.025, true)
	# The saucer.
	p.shape(IconPaint.ellipse(top + Vector2(0, -0.18), 0.4, 0.36, 0.0, 32), Color(0.55, 0.9, 1.0, 1.0), 1.4, 1.0, 0.0)
	var disc := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		disc.append(top + Vector2(cos(a) * 1.05, sin(a) * 0.26 + (0.06 if sin(a) > 0.0 else 0.0)))
	p.shape(disc, Color(0.78, 0.8, 0.92), 0.9)
	p.stroke(IconPaint.ellipse(top + Vector2(0, 0.02), 0.95, 0.16, 0.0, 40), Color(0.35, 0.35, 0.5, 0.7), 0.03, true)
	for k in 7:
		var x := (k - 3) * 0.27
		var y2 := top.y + 0.08 + 0.12 * (1.0 - pow(absf(x) / 0.95, 2.0))
		var on := p.t == 0.0 or (k + int(p.t * 5.0)) % 3 != 0
		var bulb: Color = cols[(k % 2) + 1 if cols.size() > 2 else 0]
		p.ball(Vector2(x, y2), 0.065, bulb if on else bulb.darkened(0.5), 0.8, 0.5, 0.0)
		if on:
			p.glow(Vector2(x, y2), 0.22, bulb, 0.9)
	twinkles(p, [Vector2(-1.15, -0.95), Vector2(1.2, -0.65), Vector2(-0.95, 0.4)], 0.2)


## A zombie silhouette tumbling up a tractor beam.
static func _zombie_lifted(p: IconPaint, c: Vector2, rot: float) -> void:
	p.push(c, rot, 0.85)
	var green := Color(0.5, 0.82, 0.38)
	p.shape(IconPaint.rect(Vector2(0, 0.12), Vector2(0.15, 0.2), 0.06), Color(0.45, 0.35, 0.7), 0.5, 0.8, 0.0)
	for side in [-1.0, 1.0]:
		p.shape(IconPaint.rect(Vector2(side * 0.24, 0.0), Vector2(0.18, 0.05), 0.04, side * -0.6), green, 0.3, 0.8, 0.0)
		p.shape(IconPaint.rect(Vector2(side * 0.08, 0.42), Vector2(0.05, 0.14), 0.04, side * 0.3), Color(0.35, 0.3, 0.55), 0.3, 0.8, 0.0)
	p.shape(IconPaint.circle(Vector2(0, -0.22), 0.17), green, 0.8, 0.8, 0.0)
	p.pop()


static func _magic_trick(p: IconPaint, cols: Array) -> void:
	var c0: Color = cols[0]
	var c2: Color = cols[2 % cols.size()]
	p.bloom(Vector2(0, -0.5), 1.4, c2, 0.5)
	p.back_rays(Vector2(0, -0.1), 1.7, Color(c0, 0.3), 9, -PI * 0.5 - 0.9 + p.t * 0.0, 0.12)
	# Stars and sparkles fountaining out of the hat.
	for i in 7:
		var a := -PI * 0.5 + (i - 3) * 0.36
		var d := 0.75 + 0.3 * float(i % 2) + (fmod(p.t * 0.5 + i * 0.3, 0.3) if p.t > 0.0 else 0.0)
		var c := Vector2(0, -0.05) + polar(a, d)
		p.shape(IconPaint.star_pts(c, 0.16 + 0.04 * float(i % 2), 5, 0.45, a), c0 if i % 2 == 0 else c2.lightened(0.3), 1.0, 0.6)
	# The hat, tipped open toward us.
	var felt := Color(0.2, 0.16, 0.3)
	p.shape(IconPaint.ellipse(Vector2(0, 0.92), 0.82, 0.2), felt, 0.6)
	var crown := PackedVector2Array([Vector2(-0.5, 0.1), Vector2(0.5, 0.1), Vector2(0.44, 0.9), Vector2(-0.44, 0.9)])
	p.shape(crown, felt, 0.8)
	p.fill(IconPaint.rect(Vector2(0, 0.7), Vector2(0.455, 0.09)), Color(0.9, 0.15, 0.25), Color(0.65, 0.08, 0.18))
	p.shape(IconPaint.ellipse(Vector2(0, 0.1), 0.5, 0.15), felt.lightened(0.15), 0.0, 1.0, 0.0)
	p.fill(IconPaint.ellipse(Vector2(0, 0.11), 0.42, 0.1), Color(0.03, 0.02, 0.06))
	p.glow(Vector2(0, 0.05), 0.6, c2.lerp(Color.WHITE, 0.4), 0.9)
	# The wand, tipped white, with a spark.
	p.push(Vector2(0.85, 0.35), 0.75, 1.0)
	p.shape(IconPaint.rect(Vector2.ZERO, Vector2(0.06, 0.48), 0.03), UiKit.INK.lightened(0.1), 0.8, 0.8)
	p.shape(IconPaint.rect(Vector2(0, -0.4), Vector2(0.065, 0.09), 0.03), Color.WHITE, 0.6, 0.8, 0.0)
	p.pop()
	twinkles(p, [Vector2(0.62, -0.05), Vector2(-0.85, -0.85), Vector2(0.3, -1.15)], 0.28)


static func _gumballs(p: IconPaint, cols: Array) -> void:
	p.bloom(Vector2.ZERO, 1.4, cols[1 % cols.size()], 0.35)
	var spots := [[Vector2(-0.35, 0.25), 0.38], [Vector2(0.4, 0.35), 0.34], [Vector2(0.0, -0.32), 0.32], [Vector2(-0.95, -0.35), 0.24],
		[Vector2(0.95, -0.45), 0.26], [Vector2(-0.95, 0.75), 0.2], [Vector2(1.05, 0.82), 0.18], [Vector2(0.45, -0.98), 0.17]]
	for i in spots.size():
		var c: Vector2 = spots[i][0]
		var rr: float = spots[i][1]
		var hop := absf(sin(p.t * 3.0 + i * 1.3)) * 0.12 if p.t > 0.0 and i >= 3 else 0.0
		if i >= 3:
			p.speed_lines(c, c, 1, 0.0, 0.32, Color(1, 1, 1, 0.4), 0.05)
		p.ball(c + Vector2(0, -hop), rr, cols[i % cols.size()], 1.2)
	twinkles(p, [Vector2(-0.5, 0.08), Vector2(0.28, 0.2)], 0.22)


static func _fireflies(p: IconPaint, cols: Array) -> void:
	var lamp: Color = cols[0]
	p.bloom(Vector2(0, -0.2), 1.6, Color(0.2, 0.45, 0.25), 0.8)
	p.ground(Vector2(0.0, 1.12), 0.6, 0.12)
	# An open jar, its lid tipped off, fireflies spiralling up out of it.
	var jar := IconPaint.rect(Vector2(0.0, 0.62), Vector2(0.42, 0.5), 0.16)
	p.glow(Vector2(0, 0.6), 0.75, lamp, 0.55)
	p.fill(jar, Color(0.75, 0.95, 1.0, 0.18), Color(0.4, 0.7, 0.6, 0.35))
	for i in 3:
		var c := Vector2(-0.18 + i * 0.18, 0.75 - float(i % 2) * 0.22)
		p.glow(c, 0.3, lamp, 0.8)
		_firefly(p, c, 0.09, 1.0 + i, lamp, 1.0)
	p.stroke(jar, Color(0.85, 1.0, 1.0, 0.85), 0.05, true)
	p.fill(IconPaint.rect(Vector2(-0.26, 0.6), Vector2(0.05, 0.36), 0.05), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.1))
	p.shape(IconPaint.rect(Vector2(0, 0.12), Vector2(0.36, 0.07), 0.04), Color(0.75, 0.8, 0.9), 0.6, 0.8, 0.0)
	p.push(Vector2(0.78, 0.25), 0.9, 1.0)
	p.shape(IconPaint.rect(Vector2.ZERO, Vector2(0.38, 0.09), 0.05), Color(0.95, 0.75, 0.3), 0.8, 1.0, 0.6)
	p.pop()
	for i in 8:
		var f := i / 7.0
		var a := f * 5.0 + p.t * 0.6
		var c := Vector2(sin(a) * (0.25 + f * 0.75), 0.0 - f * 1.15)
		var blink := 1.0 if p.t == 0.0 else 0.35 + 0.65 * absf(sin(p.t * 2.0 + i * 1.9))
		var trail := PackedVector2Array()
		for j in 6:
			var g := maxf(f - j * 0.025, 0.0)
			var a2 := g * 5.0 + p.t * 0.6
			trail.append(Vector2(sin(a2) * (0.25 + g * 0.75), 0.0 - g * 1.15))
		p.line(trail, Color(lamp, 0.3 * blink), 0.035)
		p.glow(c, 0.42, lamp, 0.9 * blink)
		_firefly(p, c, 0.11 + 0.03 * float(i % 3), a, lamp, blink)
	twinkles(p, [Vector2(-1.1, -0.85), Vector2(1.15, -0.95)], 0.18, lamp.lerp(Color.WHITE, 0.5))


## A firefly: dark wings and head over a glowing tail.
static func _firefly(p: IconPaint, c: Vector2, s: float, rot: float, lamp: Color, lit: float) -> void:
	p.push(c, rot, s)
	for side in [-1.0, 1.0]:
		p.fill(IconPaint.ellipse(Vector2(-0.2, side * 0.55), 0.55, 0.3, side * 0.5), Color(0.85, 0.95, 1.0, 0.45))
	p.ball(Vector2(0.55, 0), 0.32, Color(0.25, 0.2, 0.3), 0.8, 0.6, 0.0)
	p.ball(Vector2(-0.35, 0), 0.62, lamp.lerp(Color.WHITE, 0.2 * lit), 1.0, 0.6, 0.0)
	p.pop()


static func _card_burst(p: IconPaint, cols: Array) -> void:
	var red: Color = cols[1 % cols.size()]
	var gold: Color = cols[2 % cols.size()]
	var spread := 1.0 + (0.12 * sin(p.t * 2.0) if p.t > 0.0 else 0.0)
	p.bloom(Vector2(0, -0.2), 1.5, gold, 0.4)
	p.back_rays(Vector2(0, 0.55), 1.9, Color(gold, 0.25), 11, -PI * 0.5 - 1.2, 0.08)
	for i in 5:
		var a := (i - 2) * 0.36 * spread
		p.push(Vector2(0, 0.62), a, 1.0)
		var face := IconPaint.rect(Vector2(0, -0.78), Vector2(0.33, 0.47), 0.07)
		p.shape(face, Color(1, 0.99, 0.96), 0.7)
		var ink := red if i % 2 == 0 else UiKit.INK
		var pip := Vector2(0, -0.78)
		match i % 4:
			0: p.shape(IconPaint.heart_pts(pip, 0.15), ink, 0.8, 0.5, 0.0)
			1: p.shape(PackedVector2Array([pip + Vector2(0, -0.17), pip + Vector2(0.12, 0), pip + Vector2(0, 0.17), pip + Vector2(-0.12, 0)]), ink, 0.8, 0.5, 0.0)
			2: p.shape(IconPaint.star_pts(pip, 0.16, 5, 0.45), ink, 0.8, 0.5, 0.0)
			_: p.shape(IconPaint.heart_pts(pip, 0.15, PI), ink, 0.8, 0.5, 0.0)
		p.text("A", Vector2(-0.2, -1.1), 0.18, ink, Color(1, 1, 1, 0))
		p.pop()
	twinkles(p, [Vector2(-1.1, -0.9), Vector2(1.15, -0.85), Vector2(0, -1.3)], 0.22)


static func _ring_toss(p: IconPaint, cols: Array) -> void:
	p.bloom(Vector2.ZERO, 1.4, cols[2 % cols.size()], 0.35)
	p.ground(Vector2(0, 1.12), 0.6, 0.12)
	# A soda bottle with a ring landing round its neck.
	var bottle := PackedVector2Array([Vector2(-0.09, -0.62), Vector2(0.09, -0.62), Vector2(0.1, -0.25), Vector2(0.3, 0.1), Vector2(0.3, 1.08), Vector2(-0.3, 1.08), Vector2(-0.3, 0.1), Vector2(-0.1, -0.25)])
	p.shape(bottle, Color(0.3, 0.75, 0.55, 1.0), 1.2)
	p.fill(IconPaint.rect(Vector2(0, 0.55), Vector2(0.29, 0.16)), Color(1, 0.95, 0.85), Color(0.85, 0.8, 0.7))
	var ring_y := -0.15 + (absf(sin(p.t * 2.0)) * -0.25 if p.t > 0.0 else 0.0)
	_toss_ring(p, Vector2(0, ring_y), 0.36, cols[0], true)
	var flying := [[Vector2(-0.95, -0.65), cols[1 % cols.size()], -0.4], [Vector2(0.95, -0.35), cols[2 % cols.size()], 0.5], [Vector2(-0.8, 0.55), cols[3 % cols.size()], 0.2]]
	for f in flying:
		var spin: float = f[2] + p.t * 1.5
		p.speed_lines(f[0], (f[0] as Vector2) * Vector2(1, 0.3), 2, 0.1, 0.4, Color(1, 1, 1, 0.4))
		_toss_ring(p, f[0], 0.3, f[1], false, spin)
	twinkles(p, [Vector2(0.55, -0.6), Vector2(-0.4, 0.95)], 0.22)


## A plastic toss ring seen at a slant (around a bottle neck with `around`).
static func _toss_ring(p: IconPaint, c: Vector2, rr: float, col: Color, around: bool, rot := 0.0) -> void:
	var sq := 0.42 if around else 0.5 + 0.3 * sin(rot)
	p.push_scaled(c, 0.0 if around else rot * 0.3, Vector2(1.0, sq))
	var outer := IconPaint.circle(Vector2.ZERO, rr, 36)
	var inner := IconPaint.circle(Vector2.ZERO, rr * 0.68, 36)
	var donut := Geometry2D.clip_polygons(outer, inner)
	if around:
		# Back half behind the neck, front half over it: draw the ring then re-draw the neck's front.
		pass
	for part in donut:
		if not Geometry2D.is_polygon_clockwise(part):
			p.shape(part, col, 1.0, 1.0, 0.6)
	p.stroke(inner, UiKit.INK, IconPaint.OUTLINE, true)
	p.stroke(outer, UiKit.INK, IconPaint.OUTLINE, true)
	p.pop()


static func _soda_fizz(p: IconPaint, cols: Array) -> void:
	var soda: Color = cols[0]
	var foam: Color = cols[1 % cols.size()]
	p.bloom(Vector2(0, -0.3), 1.4, soda, 0.4)
	p.ground(Vector2(0, 1.1), 0.6, 0.14)
	# The geyser of foam and bubbles.
	for i in 14:
		var f := fmod(i * 0.071 + (p.t * 0.35 if p.t > 0.0 else 0.0), 1.0)
		var c := Vector2(sin(i * 2.3) * 0.2 * (0.3 + f * 1.6), -0.25 - f * 1.15)
		var rr := 0.05 + 0.06 * (1.0 - f) + 0.03 * float(i % 3)
		_bubble(p, c, rr, foam.lerp(soda, 0.3))
	var spray := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		spray.append(Vector2(0, -0.52) + Vector2(cos(a) * 0.4, sin(a) * 0.26) * (1.0 + 0.18 * sin(a * 5.0 + p.t * 3.0)))
	p.shape(spray, foam, 0.9, 0.8, 0.0)
	# The can.
	var can := IconPaint.rect(Vector2(0, 0.42), Vector2(0.42, 0.66), 0.12)
	p.shape(can, soda, 0.0)
	p.fill(IconPaint.rect(Vector2(0, 0.45), Vector2(0.42, 0.18)), (cols[2 % cols.size()] as Color), (cols[2 % cols.size()] as Color).darkened(0.25))
	p.fill(IconPaint.rect(Vector2(-0.2, 0.42), Vector2(0.07, 0.6)), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.1))
	p.fill(IconPaint.rect(Vector2(0.3, 0.42), Vector2(0.06, 0.6)), Color(0, 0, 0, 0.2))
	p.stroke(can, UiKit.INK, IconPaint.OUTLINE, true)
	p.shape(IconPaint.ellipse(Vector2(0, -0.22), 0.42, 0.1), Color(0.8, 0.82, 0.9), 0.8, 1.0, 0.0)
	p.shape(PackedVector2Array([Vector2(-0.05, -0.32), Vector2(0.38, -0.55), Vector2(0.42, -0.46), Vector2(0.02, -0.24)]), Color(0.8, 0.82, 0.9), 0.6, 0.8, 0.0)
	twinkles(p, [Vector2(-0.75, -0.95), Vector2(0.85, -0.55)], 0.22)
