class_name LoopDeLoopView
extends RefCounted
## Loop-de-Loop viewmodel motion (WeaponData.view_script):
##   train     the carts (Cart0..15, four rounds each) sit on the track path
##             (path(), mirrored from art/blender/build_weapons_loop_de_loop.py):
##             as the magazine empties the train rolls on round the loop and
##             into the tunnel over the chamber, cart by cart, sliding
##             smoothly and jolting forward a touch with each shot
##   bulbs     the 32 chaser bulbs round the loop run a slow chase at rest,
##             chasing faster with the lift (LoopDeLoopMode.lift); at the
##             crest they run in pairs, and a Loop Round flashes them all
##   track     the loop rattles on its hinge with the rate of fire
##   shots     muzzle sparks, and little cart-shaped casings from the
##             ejection port (magenta and yellow)
## Inspect: the gun turns its left flank to the player; the bulbs run a show
## and the train rocks on its brakes. Rarely (RARE_CHANCE) a tiny cart with a
## rider rolls out of the station behind the train and the whole train rides
## one full lap of the loop, then the rider rolls home.
## The static helpers are shared with the reload
## (scripts/weapons/reloads/loop_de_loop_reload.gd), which poses the same parts.

const CARTS := 16
const BULBS := 32
## Rounds a cart carries.
const ROUNDS_PER_CART := 4
## The path (Blender space, the model's constants): loop centre (y, z) and
## radius, rail height on the straights, the drift along the barrel over the
## loop, the bends' radius and centres, the track's length before and after
## the loop, carts' spacing and lift, the Track node's hinge.
const LOOP_Y := -0.008
const LOOP_R := 0.06
const TRACK_Z := 0.064
const LOOP_Z := TRACK_Z + LOOP_R
const YS := 0.012
const BEND_R := 0.022
const BEND_LEN := BEND_R * PI / 2.0
const BEND_IN_Y := LOOP_Y - YS - BEND_R
const BEND_OUT_Y := LOOP_Y + YS + BEND_R
const ENTRY_LEN := 0.11
const EXIT_LEN := 0.1
const CART_GAP := 0.024
const CART_LIFT := 0.0095
const HINGE := Vector3(-0.03, -0.008, 0.054)
## Where the tunnel swallows a cart (metres before the end of the exit straight).
const FEED_BACK := 0.012
## How fast the shown train catches up with the magazine (1/s), and the jolt a shot gives.
const TRAIN_FOLLOW := 16.0
const JOLT := 0.18
## Bulb chase speed (bulbs a second) at the foot of the hill and at the crest.
const CHASE := Vector2(4.0, 34.0)
## The track's rattle at the crest (degrees).
const RATTLE := 0.5
const CASINGS := [Color(1.0, 0.18, 0.6), Color(1.0, 0.84, 0.24)]
const SPARKS := [Color(0.3, 0.95, 1.0), Color(1.0, 1.0, 1.0), Color(1.0, 0.4, 0.8)]
## Inspect: length and poses (the left flank toward the player).
const INSPECT_LENGTH := 3.4
const INSPECT_POSES := [
	[0.0, Vector3(0.14, -0.15, -0.62), Vector3(2.0, 12.0, -4.0)],
	[0.13, Vector3(0.05, -0.14, -0.58), Vector3(10.0, 66.0, -4.0)],
	[0.55, Vector3(0.04, -0.14, -0.57), Vector3(8.0, 74.0, -2.0)],
	[0.75, Vector3(0.05, -0.15, -0.58), Vector3(12.0, 68.0, 2.0)],
	[0.88, Vector3(0.09, -0.15, -0.6), Vector3(6.0, 32.0, 2.0)],
	[1.0, Vector3(0.14, -0.16, -0.62), Vector3(2.0, 6.0, 0.0)],
]
## The rare ride: its chance, when the rider rolls out, the lap and the trip home (seconds).
const RARE_CHANCE := 0.12
const RIDE_OUT := Vector2(0.45, 0.95)
const RIDE_LAP := Vector2(1.0, 2.3)
const RIDE_HOME := Vector2(2.4, 2.9)

var _q := 0.0
var _jolt := 0.0
var _chase := 0.0
var _rattle := 0.0
var _time := 0.0
var _rare := false
var _lap := 0.0
var _cheered := false
var _eject := Vector3.ZERO
var _muzzle := Vector3.ZERO


func setup(v: WeaponView) -> void:
	register(v)
	var rider := v.part("RiderCart")
	if rider:
		rider.visible = false
	_eject = _empty(v, "EjectPoint")
	_muzzle = _empty(v, "Muzzle")
	var w := weapons_of(v)
	_q = fed(w.magazine() if w else v.data.magazine_size, v.data)
	pose_train(v, _q, 0.0)


func fired(v: WeaponView) -> void:
	_jolt = 1.0
	v.spark_burst(_eject, Vector3(1.0, 0.5, 0.25), CASINGS, 1, 1.4, 0.55, 0.0075)
	v.spark_burst(_muzzle, Vector3(0.0, 0.1, -1.0), SPARKS, 3, 2.4, 0.12, 0.004)


func event(_v: WeaponView, _event_name: StringName) -> void:
	pass


func update(v: WeaponView, delta: float) -> void:
	_time += delta
	if v.is_reloading():
		return
	var w := weapons_of(v)
	var mode := w.mode as LoopDeLoopMode if w else null
	var lift := mode.lift if mode else 0.0
	_q = lerpf(fed(w.magazine() if w else v.data.magazine_size, v.data), _q, exp(-TRAIN_FOLLOW * delta))
	_jolt = maxf(0.0, _jolt - delta * 9.0)
	_chase += delta * lerpf(CHASE.x, CHASE.y, lift)
	var flash := mode != null and mode.since_loop < 0.12
	pose_bulbs(v, _chase, lift >= 1.0, flash)
	_rattle = sin(_time * 71.0) * RATTLE * lift * (0.4 + 0.6 * _jolt)
	var track := v.part("Track")
	if track and not v.is_inspecting():
		track.transform = Transform3D(v.rest_transform("Track").basis * Basis(Vector3.BACK, deg_to_rad(_rattle)), v.rest_transform("Track").origin)
	if not v.is_inspecting():
		pose_train(v, _q, _jolt * JOLT * minf(1.0, lift + 0.4))


func inspect_length() -> float:
	return INSPECT_LENGTH


func inspect_poses() -> Array:
	return INSPECT_POSES


func inspect_start(v: WeaponView) -> void:
	_rare = v.inspect_rare(RARE_CHANCE)
	_lap = 0.0
	_cheered = false


func inspect(v: WeaponView, t: float) -> void:
	# The bulbs run a show: a fast double chase that sweeps round and back.
	_chase += 0.016 * (30.0 if int(t * 2.0) % 2 == 0 else -22.0)
	pose_bulbs(v, _chase, int(t * 3.0) % 3 == 1, false)
	if not _rare:
		# The train rocks on its brakes: back and forward, settling.
		var rock := sin(t * 7.0) * 0.35 * exp(-maxf(0.0, t - 1.0) * 1.4) * WeaponInspect.window(t, 0.4, 3.0)
		pose_train(v, _q, rock)
		return
	var home := -ENTRY_LEN - CART_GAP
	var park := tail_s(_q) - CART_GAP * 1.05
	var out := _ease(RIDE_OUT.x, RIDE_OUT.y, t) * (1.0 - _ease(RIDE_HOME.x, RIDE_HOME.y, t))
	_lap = _ease(RIDE_LAP.x, RIDE_LAP.y, t) * loop_len()
	if not _cheered and t >= RIDE_LAP.x:
		_cheered = true
		Sfx.play(&"ld_ride", -6.0)
	pose_train(v, _q, 0.0, _lap)
	var rider := v.part("RiderCart")
	if rider:
		var s := lerpf(home, park, out)
		if s >= 0.0:
			s = fposmod(s + _lap, loop_len())
		rider.visible = s > -ENTRY_LEN + 0.004 and t < RIDE_HOME.y
		rider.transform = cart_transform(s)


func inspect_end(v: WeaponView) -> void:
	var rider := v.part("RiderCart")
	if rider:
		rider.visible = false
	_rare = false
	pose_train(v, _q, 0.0)


static func _empty(v: WeaponView, node_name: String) -> Vector3:
	var n := v.model.find_child(node_name, true, false) as Node3D
	return n.position if n else Vector3.ZERO


## Smootherstep of t between a and b.
static func _ease(a: float, b: float, t: float) -> float:
	var k := clampf((t - a) / (b - a), 0.0, 1.0)
	return k * k * k * (k * (k * 6.0 - 15.0) + 10.0)


# --- shared with the reload ---------------------------------------------------------

static func register(v: WeaponView) -> void:
	v.register_part("Track")
	v.register_part("RiderCart")
	for i in CARTS:
		v.register_part("Cart%d" % i)
	for i in BULBS:
		v.register_part("Bulb%d" % i)


## The held weapon's controller when the view shows that weapon (null in previews).
static func weapons_of(v: WeaponView) -> WeaponController:
	if v.player and v.player.weapons and v.player.weapons.current == v.data:
		return v.player.weapons
	return null


## Carts fed into the chamber so far (fractional) with `mag` rounds left.
static func fed(mag: int, data: WeaponData) -> float:
	return float(data.magazine_size - mag) / ROUNDS_PER_CART


## The loop's length along the rails.
static func loop_len() -> float:
	return TAU * LOOP_R


## Where the tunnel swallows a cart (s along the path).
static func feed_s() -> float:
	return loop_len() + EXIT_LEN - FEED_BACK


## Where the train's last cart sits with `q` carts fed.
static func tail_s(q: float) -> float:
	return feed_s() - CARTS * CART_GAP + q * CART_GAP


## A point `s` along the rails' centre line in Blender space, its tangent and
## up: the straight from the station, the bend into the loop's foot, the loop
## across the barrel, the bend out and the straight into the tunnel.
static func path(s: float) -> Array:
	var length := loop_len()
	if s < -BEND_LEN:
		return [Vector3(-BEND_R, BEND_IN_Y + s + BEND_LEN, TRACK_Z), Vector3(0, 1, 0), Vector3(0, 0, 1)]
	if s < 0.0:
		var f := (s + BEND_LEN) / BEND_R
		return [Vector3(-BEND_R * cos(f), BEND_IN_Y + BEND_R * sin(f), TRACK_Z), Vector3(sin(f), cos(f), 0), Vector3(0, 0, 1)]
	if s <= length:
		var a := s / LOOP_R
		var p := Vector3(LOOP_R * sin(a), LOOP_Y - YS + 2.0 * YS * a / TAU, LOOP_Z - LOOP_R * cos(a))
		return [p, Vector3(cos(a), 0, sin(a)), Vector3(-sin(a), 0, cos(a))]
	if s < length + BEND_LEN:
		var g := (s - length) / BEND_R
		return [Vector3(BEND_R * sin(g), BEND_OUT_Y - BEND_R * cos(g), TRACK_Z), Vector3(cos(g), sin(g), 0), Vector3(0, 0, 1)]
	return [Vector3(BEND_R, BEND_OUT_Y + s - length - BEND_LEN, TRACK_Z), Vector3(0, 1, 0), Vector3(0, 0, 1)]


## A cart's transform in the Track node's space at `s` along the path.
static func cart_transform(s: float) -> Transform3D:
	var f := path(s)
	var c: Vector3 = f[0] + f[2] * CART_LIFT - HINGE
	var side: Vector3 = (f[1] as Vector3).cross(f[2]).normalized()
	return Transform3D(Basis(_godot(side), _godot(f[2]), -_godot(f[1])), _godot(c))


static func _godot(b: Vector3) -> Vector3:
	return Vector3(b.x, b.z, -b.y)


## Poses the train with `q` carts fed, nudged `nudge` of a gap forward;
## `lap` metres of a ride round the loop for the carts on it (the rare inspect).
static func pose_train(v: WeaponView, q: float, nudge: float, lap := 0.0) -> void:
	var feed := feed_s()
	for j in CARTS:
		var node := v.part("Cart%d" % j)
		if node == null:
			continue
		var s := feed - (j + 1) * CART_GAP + (q + nudge) * CART_GAP
		if lap > 0.0 and s >= 0.0 and s <= loop_len():
			s = fposmod(s + lap, loop_len())
		node.visible = s < feed and s > -ENTRY_LEN + 0.004
		if node.visible:
			node.transform = cart_transform(s)


## Lights the chaser bulbs: a run of two lit, one dark, `phase` bulbs round;
## `pairs` (the crest) lights every other pair; `all_on` lights them all.
static func pose_bulbs(v: WeaponView, phase: float, pairs: bool, all_on: bool) -> void:
	var p := int(floor(phase))
	for i in BULBS:
		var b := v.part("Bulb%d" % i)
		if b == null:
			continue
		var k := posmod(i - p, 4 if pairs else 3)
		b.visible = all_on or (k < 2 if pairs else k != 0)
