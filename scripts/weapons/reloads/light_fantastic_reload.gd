extends RefCounted
## Light Fantastic "ball swap" (2.3 s): the rifle rolls its belly to you and
## the lamps go out; the cage's lower half-ring unlatches and swings down on
## its rear hinge, and the dull ball drops away. The support hand comes up
## palm-up with a hologram ball building on it tile by tile from the pole
## down, and lifts it into the cage, where it turns to mirror with a clunk.
## The hand drops clear, the half-ring snaps shut, the ball spins up, and
## the five heads run a test wave from left to right: each nods and strikes
## its lamp on the next note of a rising run while the hand goes back to
## the foregrip.
##
## Every part is posed each frame from one timeline (WeaponView.drive) on
## smootherstep curves. The ball's bright rows, its spin and the lamps go
## through the model's metadata to LightFantasticView (see there).

const ROOT_POS := Vector3(-0.045, 0.07, 0.03)
const ROOT_ROT := Vector3(8.0, 20.0, -30.0)
const HEADS := LightFantasticView.HEADS
const ROWS := LightFantasticView.ROWS
## The ball's radius and how far above the palm its centre rides (model units).
const BALL_R := 0.042
const PALM_LIFT := 0.05
## The door's swing (degrees about its hinge) and the old ball's fall and tumble.
const DOOR_OPEN := -96.0
const FALL := Vector3(-0.03, -0.42, 0.04)
const TUMBLE := Vector3(110.0, 40.0, -70.0)
## The carrying hand, in the model's space: its palm faces up and a little
## toward you, its fingers point forward and across under the rifle.
const PALM_UP := Vector3(-0.12, 0.98, 0.16)
const FINGERS_TO := Vector3(0.78, 0.0, -0.62)
## Where the palm waits out of sight, where it stands under the open cage
## before it lifts the ball home, and where it drops to, clear of the door's
## swing, once the ball is in (offsets from the ball's seat).
const PALM_LOW := Vector3(-0.2, -0.36, 0.16)
const PALM_UNDER := Vector3(-0.012, -0.16, 0.012)
const PALM_EXIT := Vector3(-0.075, -0.155, -0.05)
## The carrying hand's fingers, a shallow cup under the ball: flex per
## phalanx and spread (degrees), and how far the thumb turns out.
const CUP := {&"Index": [12.0, 14.0, 8.0, 4.0], &"Middle": [14.0, 16.0, 9.0, 0.0], &"Ring": [16.0, 18.0, 10.0, 3.0],
	&"Pinky": [18.0, 20.0, 11.0, 7.0], &"Thumb": [10.0, 12.0, 8.0, 0.0]}
const CUP_THUMB_OUT := 0.8
const HOLO_SHADER := "res://art/shaders/lf_ball_holo.gdshader"
const HOLO_TINT := Color(1.0, 0.42, 0.88)
const SPARKS := [Color(1.0, 1.0, 1.0), Color(1.0, 0.45, 0.9), Color(0.5, 0.95, 1.0)]
## The notes the lamps strike on up the test wave: the weapon's own chord
## (semitones from its root, tools/audio_packs/light_fantastic.py).
const WAVE_NOTES := [0, 4, 7, 11, 14]
## [timeline point, sound, volume]
const SOUNDS := [[0.085, &"lf_unlatch", -4.0], [0.16, &"lf_drop", -7.0], [0.33, &"lf_holo", -7.0], [0.62, &"lf_seat", -2.0],
	[0.75, &"lf_latch", -3.0], [0.765, &"lf_spinup", -6.0]]
const OPEN_AT := 0.085
const DROP_AT := 0.15
const BUILD_AT := 0.33
const BUILT_AT := 0.56
const SNAP_AT := 0.62
const SHUT_AT := 0.755
const WAVE_AT := 0.785
const WAVE_END := 0.945
## Extra spin (degrees a second) the fresh ball is given at its peak.
const SPIN_UP := 760.0

var _v: WeaponView
var _s := 0.0
var _snapped := false
var _holo: ShaderMaterial
var _rig: HandRig
var _carry := Basis.IDENTITY
var _palm_rest := Vector3.ZERO
var _seat := Vector3.ZERO
var _rows_before := ROWS
var _rows_after := ROWS
var _struck := 0


func play(v: WeaponView, d: float) -> void:
	_v = v
	LightFantasticView.register(v)
	_rig = HandRig.of(v.model)
	_holo = _holo_material(v)
	_seat = v.rest_transform("Ball").origin
	_measure_hand()
	var w := LightFantasticView.weapons_of(v)
	if w:
		var size := maxf(1.0, v.data.magazine_size)
		_rows_before = ceili(w.magazine() / size * ROWS)
		_rows_after = ceili(minf(size, w.magazine() + w.reserve()) / size * ROWS)
	v.model.set_meta(&"lf_held", false)
	v.model.set_meta(&"lf_rows", _rows_before)
	v.model.set_meta(&"lf_rate", 0.0)
	v.model.set_meta(&"lf_wave", HEADS + 1.0)
	v.glow_ramp(0.04, 0.12, d, 1.0, 0.25)
	v.glow_ramp(SNAP_AT, SNAP_AT + 0.1, d, 3.0, 1.0)
	v.drive(d, _step)


func _step(k: float) -> void:
	if _v == null or not is_instance_valid(_v.model):
		return
	for snd: Array in SOUNDS:
		if _s < float(snd[0]) and k >= float(snd[0]):
			Sfx.play(snd[1], snd[2])
	_hand_poses(_s, k)
	if not _snapped and k >= SNAP_AT:
		_snap()
	_s = k
	_pose(k)
	_signal(k)


func _pose(s: float) -> void:
	var v := _v
	var show := _e(0.0, 0.1, s) * (1.0 - _e(0.88, 1.0, s))
	_place(v.part("Root"), v.rest_transform("Root"), ROOT_POS * show, ROOT_ROT * show)
	var swing := _e(OPEN_AT, OPEN_AT + 0.07, s) * (1.0 - _e(SHUT_AT - 0.045, SHUT_AT, s))
	# The door bounces once on its stop as it falls open.
	swing -= 0.06 * WeaponInspect.hump(s, OPEN_AT + 0.07, OPEN_AT + 0.13)
	_place(v.part("CageDoor"), v.rest_transform("CageDoor"), Vector3.ZERO, Vector3(DOOR_OPEN * swing, 0.0, 0.0))
	_pose_hand(s)
	_pose_balls(s)


## The dull ball falls out of the open cage, tumbling; the hologram ball
## rides the palm and is lifted home.
func _pose_balls(s: float) -> void:
	var v := _v
	var ball := v.part("Ball")
	if ball and s >= DROP_AT and s < SNAP_AT:
		var u := clampf((s - DROP_AT) / 0.2, 0.0, 1.0)
		_place(ball, v.rest_transform("Ball"), FALL * u * u, TUMBLE * u)
		ball.visible = u < 1.0
	var holo := v.part("BallHolo")
	if holo == null:
		return
	holo.visible = s >= BUILD_AT - 0.02 and s < SNAP_AT
	if not holo.visible:
		return
	var palm := _rig.palm_point(&"L") if _rig else null
	var at := _seat
	if palm:
		var to_model := v.model.global_transform.affine_inverse()
		at = to_model * palm.global_position + (to_model.basis * -palm.global_transform.basis.y).normalized() * PALM_LIFT
	# Guided onto its seat over the last of the lift, so it lands exactly.
	at = at.lerp(_seat, _e(SNAP_AT - 0.05, SNAP_AT, s))
	holo.transform = Transform3D(v.rest_transform("BallHolo").basis * Basis(Vector3.UP, s * 9.0), at)
	if _holo:
		_holo.set_shader_parameter("materialize", _e(BUILD_AT, BUILT_AT, s))
		_holo.set_shader_parameter("intensity", 1.25 if Settings.reduce_motion() else 1.25 + 0.3 * sin(s * 60.0))


## What the view shows: the ball in hand or spinning, its bright rows, the lamps.
func _signal(s: float) -> void:
	var model := _v.model
	model.set_meta(&"lf_held", s >= DROP_AT and s < SNAP_AT)
	# The old ball goes dull as the lamps die; the fresh one arrives all mirror.
	var rows := _rows_after if s >= SNAP_AT else int(round(_rows_before * (1.0 - _e(0.03, OPEN_AT + 0.03, s))))
	model.set_meta(&"lf_rows", rows)
	model.set_meta(&"lf_rate", SPIN_UP * WeaponInspect.hump(s, SHUT_AT - 0.01, 1.0))
	var wave := -1.0
	if s < 0.04:
		wave = HEADS + 1.0
	elif s >= WAVE_AT:
		wave = (s - WAVE_AT) / (WAVE_END - WAVE_AT) * (HEADS + 0.6)
	model.set_meta(&"lf_wave", wave)
	# Each lamp strikes on the next note of the run.
	while _struck < HEADS and wave > _struck:
		Sfx.play(&"lf_note", -6.0, pow(2.0, WAVE_NOTES[_struck] / 12.0))
		_struck += 1


## The support hand's fingers on the way: open off the grip, a shallow cup
## under the ball, open again as it lets go, back on the grip.
func _hand_poses(from: float, to: float) -> void:
	if _rig == null:
		return
	var keys := [[0.02, HandRig.Pose.OPEN, 0.1], [0.82, HandRig.Pose.RELAXED, 0.1], [0.93, HandRig.Pose.GRIP, 0.1]]
	for key: Array in keys:
		if from < float(key[0]) and to >= float(key[0]):
			_rig.set_pose(&"L", key[1], key[2])
	var cup := _e(0.24, 0.4, to) * (1.0 - _e(SNAP_AT, SNAP_AT + 0.06, to))
	if cup <= 0.0:
		return
	var open: Dictionary = HandRig.FINGER_POSES[HandRig.Pose.OPEN]
	for finger: StringName in HandRig.FINGERS:
		var a: Array = open[finger]
		var b: Array = CUP[finger]
		var thumb_out := lerpf(HandRig.THUMB_OUT[HandRig.Pose.OPEN], CUP_THUMB_OUT, cup) if finger == &"Thumb" else 0.0
		_rig.set_angles(&"L", finger, Vector3(a[0], a[1], a[2]).lerp(Vector3(b[0], b[1], b[2]), cup), lerpf(a[3], b[3], cup), thumb_out)


## The support hand: off the grip and down out of sight, turning palm-up;
## up under the open cage with the ball building on it; the lift home; down
## and away, clear of the door before it shuts; back round to the foregrip.
func _pose_hand(s: float) -> void:
	var arm := _v.part("ArmL")
	if arm == null:
		return
	var rest := _v.rest_transform("ArmL")
	var turn := _e(0.05, 0.24, s) * (1.0 - _e(SHUT_AT - 0.03, 0.92, s))
	var basis := Basis(Quaternion.IDENTITY.slerp(Quaternion(_carry), turn))
	# Where the palm should be (model space): each leg takes over from the one before.
	var palm := _palm_rest.lerp(_seat + PALM_LOW, _e(0.03, 0.22, s))
	palm = palm.lerp(_seat + PALM_UNDER, _e(0.3, 0.5, s))
	palm = palm.lerp(_seat + Vector3(0.0, -PALM_LIFT, 0.0), _e(0.53, SNAP_AT, s))
	palm = palm.lerp(_seat + PALM_EXIT, _e(SNAP_AT + 0.015, SHUT_AT - 0.045, s))
	palm = palm.lerp(_palm_rest, _e(SHUT_AT - 0.02, 0.95, s))
	# The arm turns about its own origin: place it so the palm lands on the spot.
	arm.transform = Transform3D(basis * rest.basis, palm - basis * (_palm_rest - rest.origin))


## The carrying turn (model space) from where the hand's palm and fingers
## point on the grip, and the palm's rest spot.
func _measure_hand() -> void:
	var palm := _rig.palm_point(&"L") if _rig else null
	if palm == null:
		return
	var hand := palm.get_parent() as Node3D
	var arm := _v.part("ArmL")
	var xf := _v.rest_transform("ArmL") * hand.transform
	_palm_rest = _v.rest_transform("ArmL") * (hand.transform * palm.position) if arm else Vector3.ZERO
	var from := _frame(-xf.basis.y, -xf.basis.z)
	_carry = _frame(PALM_UP, FINGERS_TO) * from.inverse()


## An orthonormal frame with `normal` as its Y and `forward` (made square to it) as its -Z.
static func _frame(normal: Vector3, forward: Vector3) -> Basis:
	var y := normal.normalized()
	var z := -(forward - y * forward.dot(y)).normalized()
	return Basis(y.cross(z), y, z)


func _snap() -> void:
	_snapped = true
	var ball := _v.part("Ball")
	if ball:
		ball.transform = _v.rest_transform("Ball")
		ball.visible = true
	var holo := _v.part("BallHolo")
	if holo:
		holo.visible = false
	var p := _v.owner as Player
	if p:
		p.add_shake(0.05)
	_v.spark_burst(_seat, Vector3(-0.3, -1.0, 0.2), SPARKS, 16, 0.7, 0.4, 0.006)


## The hologram ball's shader, made on first use; the part starts hidden.
static func _holo_material(v: WeaponView) -> ShaderMaterial:
	var holo := v.part("BallHolo") as MeshInstance3D
	if holo == null:
		return null
	if holo.material_override is ShaderMaterial:
		return holo.material_override
	var m := ShaderMaterial.new()
	m.shader = load(HOLO_SHADER)
	m.set_shader_parameter("holo_color", HOLO_TINT)
	holo.material_override = m
	holo.visible = false
	return m


## Smootherstep of s between a and b (zero speed and acceleration at both ends).
static func _e(a: float, b: float, s: float) -> float:
	var t := clampf((s - a) / (b - a), 0.0, 1.0)
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


static func _place(node: Node3D, rest: Transform3D, offset: Vector3, rot_deg: Vector3) -> void:
	if node:
		node.transform = Transform3D(rest.basis * Basis.from_euler(rot_deg * (PI / 180.0)), rest.origin + offset)
