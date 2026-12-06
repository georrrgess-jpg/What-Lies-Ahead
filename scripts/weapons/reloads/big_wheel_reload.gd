extends RefCounted
## Big Wheel "wheel swap": the rifle turns its wheel to you; the support hand
## leaves the foregrip and takes the wheel's stand by its outer bearing, pulls
## the whole Ferris wheel off the hub port (the cars swing as it jolts) and
## tosses it away tumbling; it dips and comes back with a fresh wheel printing
## in as a hologram, pushes it onto the port (it turns solid with a clunk and
## a spark) and the riders board car by car; then the hand flicks the rim and
## the wheel whirls a full turn, ratcheting to a stop on its first car, and
## the hand swings back to the foregrip.
##
## Every part is posed each frame from one timeline (WeaponView.drive) on
## smootherstep curves. The wheel's angle and riders go through the Wheel
## node's metadata to BigWheelView, which keeps the cars hanging and swinging.

const ROOT_POS := Vector3(-0.04, 0.045, 0.03)
const ROOT_ROT := Vector3(-6.0, 30.0, -6.0)
## The support hand (offsets from its rest on the foregrip, model space): on
## the stand's outer bearing, down where it fetches the fresh wheel, on the
## wheel's front rim for the flick; its turn there (the wheel faces back
## toward the player, so the palm turns with it).
const HAND_BEARING := Vector3(-0.153, 0.038, 0.242)
const HAND_LOW := Vector3(-0.2, -0.2, 0.2)
const HAND_RIM := BigWheelView.HAND_RIM
const HAND_ROT_HOLD := Vector3(0.0, 30.0, 14.0)
const HAND_ROT_RIM := BigWheelView.HAND_ROT
## How far the wheel slides off its port (along the axle, the Mag's X) before
## it is thrown, the throw's fall and tumble.
const PULL_DIST := 0.045
const FALL := Vector3(-0.09, -0.36, 0.05)
const TUMBLE := Vector3(-160.0, 40.0, 70.0)
const HOLO_TILT := Vector3(-14.0, 0.0, 12.0)
const HOLO_SHADER := "res://art/shaders/holo.gdshader"
const HOLO_TINT := Color(1.0, 0.5, 0.86)
const SPARKS := [Color(1.0, 0.95, 0.8), Color(1.0, 0.45, 0.85), Color(1.0, 0.8, 0.3)]
## [timeline point, sound, volume, pitch]
const SOUNDS := [[0.17, &"bw_grab", -5.0, 1.0], [0.22, &"bw_unlatch", -3.0, 1.0], [0.31, &"bw_toss", -6.0, 1.0],
	[0.4, &"bw_holo", -8.0, 1.0], [0.6, &"bw_seat", -2.0, 1.0], [0.62, &"bw_board", -7.0, 1.0],
	[0.74, &"bw_flick", -4.0, 1.0], [0.745, &"bw_spin", -4.0, 1.0], [0.9, &"bw_stop", -4.0, 1.0]]
const GRAB_AT := 0.18
const OUT_AT := 0.3
const SNAP_AT := 0.6
const FLICK_AT := 0.74
const STOP_AT := 0.9
const CARS := 18

var _v: WeaponView
var _d := 1.0
var _s := 0.0
var _snapped := false
var _holo: ShaderMaterial
var _rig: HandRig
var _start_fired := 0
var _start_angle := 0.0
var _after := CARS
## The pull off the port in model space: out along the turned axle.
var _pull := Vector3(-PULL_DIST, 0.0, 0.0)


func play(v: WeaponView, d: float) -> void:
	_v = v
	_d = d
	BigWheelView.register(v)
	_rig = HandRig.of(v.model)
	_holo = _holo_material(v)
	var w := BigWheelView.weapons_of(v)
	_start_fired = BigWheelView.fired_of(v, w)
	_start_angle = _start_fired * BigWheelView.STEP
	_pull = -v.rest_transform("Mag").basis.x.normalized() * PULL_DIST
	_after = CARS
	if w:
		_after = mini(CARS, w.magazine() + w.reserve())
	v.glow_ramp(0.1, 0.22, d, 1.0, 0.3)
	v.glow_ramp(SNAP_AT, SNAP_AT + 0.12, d, 3.0, 1.0)
	v.drive(d, _step)


func _step(k: float) -> void:
	if _v == null or not is_instance_valid(_v.model):
		return
	var s := k
	for snd in SOUNDS:
		if _s < float(snd[0]) and s >= float(snd[0]):
			Sfx.play(snd[1], snd[2], snd[3])
	_hand_poses(_s, s)
	if not _snapped and s >= SNAP_AT:
		_snap()
	_s = s
	_pose(s)


func _pose(s: float) -> void:
	var v := _v
	var show := _e(0.0, 0.12, s) * (1.0 - _e(0.86, 1.0, s))
	_place(v.part("Root"), v.rest_transform("Root"), ROOT_POS * show, ROOT_ROT * show)
	_pose_mags(s)
	_drive_wheel(s)
	_place(v.part("ArmL"), v.rest_transform("ArmL"), _hand_pos(s), _hand_rot(s))


## The spent wheel slides off the port in the hand and is thrown down and
## away, tumbling; the hologram wheel rides up in the hand and is pushed home.
func _pose_mags(s: float) -> void:
	var v := _v
	var mag := v.part("Mag")
	if mag and s < SNAP_AT:
		var pull := _e(0.2, 0.28, s)
		var u := clampf((s - OUT_AT) / 0.16, 0.0, 1.0)
		var off := _pull * pull + Vector3(0.0, 0.006, 0.0) * WeaponInspect.hump(s, 0.18, 0.24) + FALL * u * u
		_place(mag, v.rest_transform("Mag"), off, TUMBLE * u * u)
		mag.visible = s < OUT_AT + 0.16
	var holo := v.part("MagHolo")
	if holo == null:
		return
	holo.visible = s > 0.38 and s < SNAP_AT
	if not holo.visible:
		return
	var seat := _e(0.5, SNAP_AT, s)
	var off := _hand_pos(s) - HAND_BEARING
	_place(holo, v.rest_transform("MagHolo"), off, HOLO_TILT * (1.0 - seat))
	if _holo:
		_holo.set_shader_parameter("materialize", _e(0.4, 0.54, s))
		_holo.set_shader_parameter("intensity", 1.3 + 0.5 * sin(s * _d * 28.0))


## The wheel's angle and riders for BigWheelView: the spent wheel jolts as it
## comes off; the fresh one boards car by car, then whirls a full turn off the
## flick and ratchets to a stop on its first car.
func _drive_wheel(s: float) -> void:
	var wheel := _v.part("Wheel")
	if wheel == null:
		return
	var angle: float
	var fired := _start_fired
	var loaded := CARS
	if s < SNAP_AT:
		# The spent wheel: a jolt as it comes off, a lazy turn as it falls.
		angle = _start_angle + 8.0 * WeaponInspect.hump(s, 0.2, 0.3) + 120.0 * _e(OUT_AT, OUT_AT + 0.2, s)
	else:
		var u := clampf((s - FLICK_AT) / (STOP_AT - FLICK_AT), 0.0, 1.0)
		angle = 360.0 * (1.0 - pow(1.0 - u, 2.4))
		# A little overshoot and settle on the ratchet.
		angle += 6.0 * WeaponInspect.hump(s, STOP_AT - 0.02, STOP_AT + 0.05)
		fired = CARS - _after
		loaded = int(clampf((s - SNAP_AT) / 0.1, 0.0, 1.0) * _after)
	wheel.set_meta(&"bw_angle", angle)
	wheel.set_meta(&"bw_fired", fired)
	wheel.set_meta(&"bw_loaded", loaded)


## The support hand's fingers on the way: open off the grip, closed on the
## bearing, open after the throw, holding the fresh wheel, pointing for the
## flick, back on the grip.
func _hand_poses(from: float, to: float) -> void:
	if _rig == null:
		return
	var keys := [[0.02, HandRig.Pose.OPEN, 0.1], [GRAB_AT - 0.02, HandRig.Pose.PINCH, 0.06], [OUT_AT + 0.005, HandRig.Pose.OPEN, 0.06],
		[0.42, HandRig.Pose.PINCH, 0.12], [SNAP_AT + 0.02, HandRig.Pose.RELAXED, 0.08], [0.68, HandRig.Pose.POINT, 0.08],
		[FLICK_AT + 0.04, HandRig.Pose.RELAXED, 0.1], [0.93, HandRig.Pose.GRIP, 0.1]]
	for key in keys:
		if from < float(key[0]) and to >= float(key[0]):
			_rig.set_pose(&"L", key[1], key[2])


## The support hand's path: off the grip, to the bearing, the pull and the
## throw, down for the fresh wheel, up to seat it, to the rim, the flick, home.
func _hand_pos(s: float) -> Vector3:
	var to_bearing := _e(0.04, GRAB_AT, s)
	var pull := _e(0.2, 0.28, s)
	var throw_k := WeaponInspect.hump(s, OUT_AT - 0.02, OUT_AT + 0.1)
	var down := _e(OUT_AT + 0.02, 0.4, s) * (1.0 - _e(0.42, 0.54, s))
	var push := _e(0.54, SNAP_AT, s)
	var to_rim := _e(0.63, 0.71, s)
	var flick := WeaponInspect.hump(s, FLICK_AT - 0.03, FLICK_AT + 0.05)
	var home := _e(0.8, 0.95, s)
	var p := HAND_BEARING * to_bearing
	# Off the grip: drop clear below it first.
	p.y -= 0.08 * WeaponInspect.hump(s, 0.0, 0.12)
	p += _pull * pull + Vector3(-0.03, -0.06, 0.02) * throw_k
	p = p.lerp(HAND_LOW, down)
	# The fresh wheel comes in from outside the port.
	p += _pull * (1.0 - push) * _e(0.42, 0.5, s) * (1.0 - _e(0.62, 0.7, s))
	p = p.lerp(HAND_RIM, to_rim) + Vector3(0.0, -0.035, 0.012) * flick
	p.y -= 0.06 * WeaponInspect.hump(s, 0.84, 0.97)
	return p * (1.0 - home)


func _hand_rot(s: float) -> Vector3:
	var hold := _e(0.04, GRAB_AT, s) * (1.0 - _e(0.63, 0.71, s))
	var rim := _e(0.63, 0.71, s)
	var flick := WeaponInspect.hump(s, FLICK_AT - 0.03, FLICK_AT + 0.05)
	var throw_k := WeaponInspect.hump(s, OUT_AT - 0.02, OUT_AT + 0.1)
	var home := _e(0.8, 0.95, s)
	return (HAND_ROT_HOLD * hold + HAND_ROT_RIM * rim + Vector3(-25.0, 0.0, 0.0) * flick + Vector3(0.0, 0.0, 30.0) * throw_k) * (1.0 - home)


func _snap() -> void:
	_snapped = true
	var mag := _v.part("Mag")
	if mag:
		mag.transform = _v.rest_transform("Mag")
		mag.visible = true
	var holo := _v.part("MagHolo")
	if holo:
		holo.visible = false
	var p := _v.owner as Player
	if p:
		p.add_shake(0.06)
	var rest := _v.rest_transform("Mag")
	var axle := rest.basis.x.normalized()
	_v.spark_burst(rest.origin + axle * 0.06, axle + Vector3(0.0, 0.6, 0.0), SPARKS, 14, 0.8, 0.4, 0.006)


## The hologram wheel's shader, made on first use; the part starts hidden.
static func _holo_material(v: WeaponView) -> ShaderMaterial:
	var holo := v.part("MagHolo") as MeshInstance3D
	if holo == null:
		return null
	if holo.material_override is ShaderMaterial:
		return holo.material_override
	var m := ShaderMaterial.new()
	m.shader = load(HOLO_SHADER)
	m.set_shader_parameter("holo_color", HOLO_TINT)
	m.set_shader_parameter("span", 0.2)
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
