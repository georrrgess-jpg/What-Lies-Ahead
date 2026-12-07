extends RefCounted
## Loop-de-Loop "new train": the gun tips to show its loop; whatever carts are
## left whoosh on into the tunnel; the empty track unlatches and rolls out to
## the left on its hinge; the support hand leaves the foregrip and reaches
## back to the station, where a new train is hooked on; the track rolls home
## and latches; the hand gives the train a push and it whooshes out of the
## station, round the loop once, the bulbs racing with it, and brakes into
## place with a clack and a burst of sparks at the tunnel; the hand returns.
##
## Every part is posed each frame from one timeline (WeaponView.drive) on
## smootherstep curves (render a strip with tools/weapon_sheet.gd --mode=reload).

const ROOT_POS := Vector3(-0.02, 0.035, 0.02)
const ROOT_ROT := Vector3(4.0, 22.0, 14.0)
## The track's roll out on its hinge (degrees about the barrel axis).
const TRACK_ROLL := 34.0
## The support hand: its reach back to the station and the push forward
## (model space offsets from its rest on the foregrip), and its turn.
const REACH := Vector3(-0.16, 0.13, 0.16)
const PUSH := Vector3(0.0, 0.0, -0.05)
const HAND_ROT := Vector3(14.0, -24.0, 20.0)
## How far below the foregrip the hand comes home from.
const HOME_DROP := 0.05
## The new train starts this far back along the track (in carts) and rides it home.
const START_CARTS := 22.0
const SPARKS := [Color(0.3, 0.95, 1.0), Color(1.0, 1.0, 1.0), Color(1.0, 0.3, 0.75), Color(1.0, 0.85, 0.3)]
## [timeline point, sound, volume, pitch]
const SOUNDS := [[0.04, &"ld_whoosh", -9.0, 1.25], [0.2, &"ld_unlatch", -5.0, 1.0], [0.4, &"ld_hook", -4.0, 1.0],
	[0.53, &"ld_latch", -3.0, 1.0], [0.6, &"ld_whoosh", -4.0, 1.0], [0.86, &"ld_brake", -4.0, 1.0]]
const LOCK_AT := 0.86

var _v: WeaponView
var _d := 1.0
var _s := 0.0
var _q0 := 0.0
var _locked := false
var _chase := 0.0


func play(v: WeaponView, d: float) -> void:
	_v = v
	_d = d
	LoopDeLoopView.register(v)
	var w := LoopDeLoopView.weapons_of(v)
	_q0 = LoopDeLoopView.fed(w.magazine() if w else 0, v.data)
	v.glow_ramp(0.04, 0.2, d, 1.0, 0.4)
	v.glow_ramp(LOCK_AT, LOCK_AT + 0.08, d, 3.0, 1.0)
	v.drive(d, _step)


func _step(k: float) -> void:
	if _v == null or not is_instance_valid(_v.model):
		return
	for snd in SOUNDS:
		if _s < float(snd[0]) and k >= float(snd[0]):
			Sfx.play(snd[1], snd[2], snd[3])
	if not _locked and k >= LOCK_AT:
		_lock()
	var dk := maxf(0.0, k - _s)
	_s = k
	_pose(k, dk)


func _pose(s: float, dk: float) -> void:
	var v := _v
	var show := _e(0.0, 0.12, s) * (1.0 - _e(0.88, 1.0, s))
	_place(v.part("Root"), v.rest_transform("Root"), ROOT_POS * show, ROOT_ROT * show)
	var roll := _e(0.18, 0.3, s) * (1.0 - _latch(s))
	_place(v.part("Track"), v.rest_transform("Track"), Vector3.ZERO, Vector3(0.0, 0.0, TRACK_ROLL * roll))
	# The old carts run on into the tunnel; the new train rides in from the station and brakes.
	var full := float(v.data.magazine_size) / LoopDeLoopView.ROUNDS_PER_CART
	var q: float
	if s < 0.4:
		q = lerpf(_q0, full + 0.5, _e(0.03, 0.17, s))
	else:
		q = -START_CARTS * (1.0 - _ride(s))
	LoopDeLoopView.pose_train(v, q, 0.0)
	var speed := 0.0 if s < 0.6 or s > LOCK_AT else sin(PI * (s - 0.6) / (LOCK_AT - 0.6))
	_chase += dk * _d * lerpf(6.0, 60.0, speed)
	LoopDeLoopView.pose_bulbs(v, _chase, speed > 0.5, false)
	_pose_hand(s)


## The support hand: off the foregrip and back to the station, the hook, the
## push that sends the train off, and back to the grip.
func _pose_hand(s: float) -> void:
	var arm := _v.part("ArmL")
	if arm == null:
		return
	var reach := _e(0.22, 0.38, s)
	var push := _e(0.55, 0.61, s)
	var home := _e(0.66, 0.84, s)
	var pos := (REACH * reach + PUSH * push) * (1.0 - home) + Vector3.DOWN * HOME_DROP * home * (1.0 - _e(0.82, 0.92, s))
	var rot := HAND_ROT * reach * (1.0 - home)
	_place(arm, _v.rest_transform("ArmL"), pos, rot)


func _lock() -> void:
	_locked = true
	var p := _v.owner as Player
	if p:
		p.add_shake(0.04)
	var feed := _v.model.find_child("FeedPoint", true, false) as Node3D
	if feed:
		_v.spark_burst(feed.position, Vector3(0.2, 0.6, -1.0), SPARKS, 14, 0.9, 0.35, 0.006)


## The track's latch home: it speeds up as it closes (no ease at the end: it lands).
static func _latch(s: float) -> float:
	var u := clampf((s - 0.45) / 0.08, 0.0, 1.0)
	return u * u * (2.0 - u) if u < 1.0 else 1.0


## The new train's ride: off the push, a fast run round the loop, braking into place.
static func _ride(s: float) -> float:
	var u := clampf((s - 0.6) / (LOCK_AT - 0.6), 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 2.4) if u < 1.0 else 1.0


## Smootherstep of s between a and b (zero speed and acceleration at both ends).
static func _e(a: float, b: float, s: float) -> float:
	var t := clampf((s - a) / (b - a), 0.0, 1.0)
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


static func _place(node: Node3D, rest: Transform3D, offset: Vector3, rot_deg: Vector3) -> void:
	if node:
		node.transform = Transform3D(rest.basis * Basis.from_euler(rot_deg * (PI / 180.0)), rest.origin + offset)
