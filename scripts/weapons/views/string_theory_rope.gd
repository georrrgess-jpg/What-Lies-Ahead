class_name StringTheoryRope
extends RefCounted
## The String Theory's cable (scripts/weapons/views/string_theory_view.gd):
## SEGMENTS + 1 points in the view's space (view units: metres at real size,
## x right, y up, z towards the eye) that follow a guide, the shape the cable
## is asked to take this frame:
##
##   lay_coil   the coils hanging from the handle's hook at rest
##   lay_roll   a lash: the cable trails back behind the hand and a loop
##              rolls out along it; when the loop runs off the end the cable
##              lies in one arc from the hand over on to the target, tip first
##   lay_whirl  the heavy's wind-up, whirled on a cone over the head
##   lay_slack  let go: down from the hand and out along the ground
##   lay_points any shape a trick gives
##
## follow() moves the points towards the guide in fixed STEP steps, the near
## end quicker than the far end, so the cable trails, settles and sways the
## same at any frame rate; a guide followed fast enough (the contact of a
## lash) is taken exactly. at() and tangent() read the smooth curve through
## the points for the cable's pieces and lamps.

const LENGTH := 3.2
const SEGMENTS := 32
const SEG := LENGTH / SEGMENTS
## The tinsel cracker beyond the last point: a lash lands its far end on the target.
const CRACKER := 0.13
const TOTAL := LENGTH + CRACKER
const STEP := 1.0 / 120.0
const MAX_STEPS := 8
## Nothing comes nearer the eye than this.
const EYE_CLEAR := 0.3
## The rest coil: the cable from the gland to the hook, the coils'
## circumferences and their fan about the hang line (degrees), a coil's width
## against its height and how sharply it pinches at the hook
## (art/blender/build_weapons_string_theory.py lays the model out the same).
const LEAD := 0.12
const LOOPS := [0.98, 0.92, 0.86]
const LOOP_FAN := [-26.0, 0.0, 26.0]
const LOOP_RATIO := 0.6
const LOOP_PINCH := 0.5
const LOOP_STEPS := 48
## A lash: the share of the cable the rolling loop covers.
const ROLL_WIDTH := 0.4

## The points now, and the guide they are following.
var p := PackedVector3Array()
var goal := PackedVector3Array()
var _from := PackedVector3Array()
## A unit coil: [arc lengths, across, down] samples (scaled by its circumference).
var _loop: Array = []


func _init() -> void:
	p.resize(SEGMENTS + 1)
	goal.resize(SEGMENTS + 1)
	_from.resize(SEGMENTS + 1)
	var across := PackedFloat32Array()
	var down := PackedFloat32Array()
	var along := PackedFloat32Array([0.0])
	for i in LOOP_STEPS + 1:
		var th := TAU * i / LOOP_STEPS
		across.append(0.5 * LOOP_RATIO * sin(th) * pow(sin(th * 0.5), LOOP_PINCH))
		down.append((1.0 - cos(th)) * 0.5)
		if i > 0:
			along.append(along[i - 1] + Vector2(across[i] - across[i - 1], down[i] - down[i - 1]).length())
	var total := along[LOOP_STEPS]
	for i in LOOP_STEPS + 1:
		along[i] /= total
		across[i] /= total
		down[i] /= total
	_loop = [along, across, down]


## Puts the cable on its guide at once (the first frame, a cut).
func snap() -> void:
	for i in SEGMENTS + 1:
		p[i] = goal[i]
		_from[i] = goal[i]


## Moves the points towards the guide for `delta` seconds: `near` and `far`
## are how fast (1/s) the first and the last point follow. `each` is called
## after every step with its length (the lamps' ribbons sample there).
func follow(delta: float, near: float, far: float, each := Callable()) -> void:
	var steps := clampi(ceili(delta / STEP), 1, MAX_STEPS)
	var dt := delta / steps
	for step in steps:
		var k := float(step + 1) / steps
		for i in SEGMENTS + 1:
			var target := _from[i].lerp(goal[i], k)
			var rate := lerpf(near, far, float(i) / SEGMENTS)
			var q := p[i].lerp(target, 1.0 - exp(-rate * dt))
			if i > 0 and q.length() < EYE_CLEAR:
				q = (q.normalized() if q.length() > 0.001 else Vector3.DOWN) * EYE_CLEAR
			p[i] = q
		p[0] = goal[0]
		if each.is_valid():
			each.call(dt)
	for i in SEGMENTS + 1:
		_from[i] = goal[i]


## The point `s` metres along the cable (a smooth curve through the points).
func at(s: float) -> Vector3:
	var f := clampf(s / SEG, 0.0, float(SEGMENTS))
	var i := mini(int(f), SEGMENTS - 1)
	var u := f - i
	var p0 := p[maxi(i - 1, 0)]
	var p1 := p[i]
	var p2 := p[i + 1]
	var p3 := p[mini(i + 2, SEGMENTS)]
	var u2 := u * u
	return 0.5 * (2.0 * p1 + (p2 - p0) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * u2 * u)


## The cable's direction `s` metres along it (unit, towards the tip).
func tangent(s: float) -> Vector3:
	var d := at(minf(LENGTH, s + 0.03)) - at(maxf(0.0, s - 0.03))
	return d.normalized() if d.length() > 1e-6 else Vector3.FORWARD


## The end of the cable, and its direction there.
func end() -> Vector3:
	return p[SEGMENTS]


# --- guides -----------------------------------------------------------------------------

## The coils at rest: from `anchor` (the gland) into `hook`, three coils
## hanging along `down` in planes that face along `across` (fanned), and the
## tail. `bulge` pushes the lead out, clear of the handle. A trick hangs the
## coils somewhere else: `lead` metres of cable reach it, the coils `shrink`.
func lay_coil(anchor: Vector3, hook: Vector3, down: Vector3, across: Vector3, bulge: Vector3, lead := LEAD, shrink := 1.0) -> void:
	var out := down.cross(across)
	for i in SEGMENTS + 1:
		var s := i * SEG
		if s <= lead:
			var t := s / lead
			var mid := (anchor + hook) * 0.5 + bulge
			goal[i] = anchor * (1.0 - t) * (1.0 - t) + mid * 2.0 * t * (1.0 - t) + hook * t * t
			continue
		s -= lead
		var placed := false
		for k in LOOPS.size():
			var c: float = LOOPS[k] * shrink
			if s <= c:
				var a := deg_to_rad(float(LOOP_FAN[k]))
				var side := across * cos(a) + out * sin(a)
				var xy := _on_loop(s / c)
				goal[i] = hook + down * (xy.y * c) + side * (xy.x * c)
				placed = true
				break
			s -= c
		if not placed:
			goal[i] = hook + down * s + across * (0.014 * sin(s * 11.0))


## (across, down) of a unit coil `u` of the way round it.
func _on_loop(u: float) -> Vector2:
	var along: PackedFloat32Array = _loop[0]
	var f := clampf(u, 0.0, 1.0)
	for i in range(1, along.size()):
		if f <= along[i]:
			var k := (f - along[i - 1]) / maxf(1e-6, along[i] - along[i - 1])
			return Vector2(lerpf(_loop[1][i - 1], _loop[1][i], k), lerpf(_loop[2][i - 1], _loop[2][i], k))
	return Vector2.ZERO


## A lash from `anchor` at `tip`, in the plane through both that holds `up`.
## The cable trails back at `back` (radians from the throw) until the rolling
## loop reaches it: `front` runs from 0 (all of it trailing) to 1 +
## ROLL_WIDTH (the loop has run off the end: one arc over on to `tip`).
func lay_roll(anchor: Vector3, tip: Vector3, up: Vector3, front: float, back: float) -> void:
	var chord := tip - anchor
	var d := chord.normalized()
	var w := up - d * up.dot(d)
	w = w.normalized() if w.length() > 0.01 else Vector3.UP
	var phi := arc_angle(chord.length() / TOTAL)
	var at := anchor
	goal[0] = at
	for i in SEGMENTS:
		var s := (i + 0.5) / SEGMENTS
		var landed := phi * (1.0 - 2.0 * (i + 0.5) * SEG / TOTAL)
		var k := smoothstep(0.0, 1.0, (front - s) / ROLL_WIDTH)
		var a := lerpf(back, landed, k)
		at += (d * cos(a) + w * sin(a)) * SEG
		goal[i + 1] = at


## The half turn (radians) of a circular arc whose chord is `ratio` of its length.
static func arc_angle(ratio: float) -> float:
	var r := clampf(ratio, 0.05, 0.9995)
	var lo := 0.0
	var hi := 2.8
	for i in 22:
		var mid := (lo + hi) * 0.5
		if sin(mid) / mid > r:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


## The whirl: the cable swept round `axis` on a cone `cone` radians wide, the
## hand's end at `angle` and the far end `lag` radians behind it.
func lay_whirl(anchor: Vector3, axis: Vector3, angle: float, cone: float, lag: float) -> void:
	var e1 := axis.cross(Vector3.BACK)
	e1 = e1.normalized() if e1.length() > 0.01 else Vector3.RIGHT
	var e2 := axis.cross(e1)
	var at := anchor
	goal[0] = at
	for i in SEGMENTS:
		var s := (i + 0.5) / SEGMENTS
		var a := angle - lag * s
		var c := cone * (0.3 + 0.7 * minf(1.0, s * 3.5))
		at += (axis * cos(c) + (e1 * cos(a) + e2 * sin(a)) * sin(c)) * SEG
		goal[i + 1] = at


## A corkscrew: the cable wound `radius` wide round a line along `axis`,
## turned to `phase` (radians), moving `pitch` metres along the axis for
## every metre of cable; it leaves the hand along the axis and opens out.
func lay_helix(anchor: Vector3, axis: Vector3, phase: float, radius: float, pitch: float) -> void:
	var e1 := axis.cross(Vector3.UP)
	e1 = e1.normalized() if e1.length() > 0.01 else Vector3.RIGHT
	var e2 := axis.cross(e1)
	var round := sqrt(maxf(0.0, 1.0 - pitch * pitch))
	var at := anchor
	goal[0] = at
	for i in SEGMENTS:
		var s := (i + 0.5) * SEG
		var open := smoothstep(0.0, 0.45, s)
		var a := phase - round / radius * s
		at += (axis * lerpf(1.0, pitch, open) + (e2 * cos(a) - e1 * sin(a)) * round * open).normalized() * SEG
		goal[i + 1] = at


## A skipping rope: an arc from `anchor` round to `far`, bowed out towards
## `angle` (radians about the line between them: 0 ahead, a quarter turn
## below), its middle `lag` radians behind its ends.
func lay_skip(anchor: Vector3, far: Vector3, angle: float, lag: float) -> void:
	var chord := far - anchor
	var d := chord.normalized()
	var e1 := d.cross(Vector3.UP)
	e1 = e1.normalized() if e1.length() > 0.01 else Vector3.FORWARD
	var e2 := d.cross(e1)
	var phi := arc_angle(chord.length() / LENGTH)
	var at := anchor
	goal[0] = at
	for i in SEGMENTS:
		var s := (i + 0.5) / SEGMENTS
		var a := angle - lag * sin(PI * s)
		var turn := phi * (1.0 - 2.0 * s)
		at += (d * cos(turn) + (e1 * cos(a) + e2 * sin(a)) * sin(turn)) * SEG
		goal[i + 1] = at


## Let go: the cable drops from `anchor` along `down` to the ground `drop`
## metres below and lies out along `ahead` (unit, level), snaking a little to `side`.
func lay_slack(anchor: Vector3, down: Vector3, ahead: Vector3, side: Vector3, drop: float) -> void:
	var at := anchor
	goal[0] = at
	for i in SEGMENTS:
		var s := (i + 0.5) * SEG
		var k := smoothstep(0.0, 1.0, (s - (drop - 0.45)) / 0.6)
		var dir := (down + ahead * 0.22).lerp(ahead + side * (0.32 * sin(s * 2.4)), k).normalized()
		at += dir * SEG
		var below := (at - anchor).dot(down) - drop
		if below > 0.0:
			at -= down * below
		goal[i + 1] = at


## Any shape: `points` (SEGMENTS + 1 of them) in the view's space.
func lay_points(points: PackedVector3Array) -> void:
	for i in mini(points.size(), SEGMENTS + 1):
		goal[i] = points[i]
