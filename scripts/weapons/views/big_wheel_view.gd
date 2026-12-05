class_name BigWheelView
extends RefCounted
## Big Wheel viewmodel motion (WeaponData.view_script). The magazine is a
## little Ferris wheel on the left flank (Mag, its stand; Wheel, the turning
## part; Car0..17 hanging from its rim, car 0 at the top). The cars are the
## rounds: every shot turns the wheel one car on (front up), so after k shots
## car k sits at the top, and a car's glowing rider (Rider0..17) shows while
## its round is still in the wheel. The cars hang level whatever the wheel
## does and swing on their pins like real gondolas: each is a pendulum
## driven by its pin's acceleration (the wheel's steps, spins and stops).
## The rim bulbs (LightsA/B/C) chase round, faster while firing; an empty
## wheel goes dark.
##
## The reload (scripts/weapons/reloads/big_wheel_reload.gd) drives the wheel
## through the Wheel node's metadata (`bw_angle`, `bw_fired`, `bw_loaded`),
## so the cars keep swinging while it plays.
##
## Inspect: the rifle swings its wheel to you, the support hand lets go and
## flicks the rim: the wheel whirls two turns with the cars swinging and the
## bulbs racing, and ratchets to a stop on the same car; then it shows its
## right flank. One time in FIREWORKS_CHANCE it is Fireworks Night: the wheel
## whirls four turns and fireworks pop over it.

const CARS := 18
## Degrees the wheel turns per round.
const STEP := 360.0 / CARS
## How fast the wheel follows its target (1/s).
const FOLLOW := 26.0
## The cars' pendulums: pin radius and arm length (model metres), the visual
## gravity (m/s^2), how hard the pin's acceleration drives them, damping (1/s)
## and the furthest they swing (degrees).
const PIN_R := 0.076
const ARM := 0.014
const GRAVITY := 2.4
const DRIVE := 0.35
const DAMP := 3.4
const SWING_MAX := 55.0
## Bulb chase steps a second: idle, and added at full firing heat; heat decay (1/s).
const CHASE_IDLE := 3.0
const CHASE_FIRE := 16.0
const HEAT_DECAY := 2.5
## Inspect.
const INSPECT_LENGTH := 3.5
const FIREWORKS_CHANCE := 1.0 / 12.0
const FLICK_AT := 0.95
const SPIN_END := 2.45
## The support hand's trip to the rim (offset from its grip, model space) and back.
const HAND_RIM := Vector3(-0.112, 0.07, 0.115)
const HAND_ROT := Vector3(0.0, -12.0, 18.0)
const SPARKS := [Color(1.0, 0.45, 0.85), Color(1.0, 0.95, 0.8), Color(1.0, 0.8, 0.3)]
const FIREWORKS := [Color(1.0, 0.3, 0.5), Color(1.0, 0.85, 0.3), Color(0.35, 0.9, 1.0), Color(0.6, 1.0, 0.45), Color(0.85, 0.5, 1.0)]
const INSPECT_POSES := [
	[0.0, Vector3(0.14, -0.14, -0.64), Vector3(2.0, 10.0, -6.0)],
	[0.14, Vector3(0.06, -0.08, -0.56), Vector3(6.0, 62.0, -4.0)],
	[0.4, Vector3(0.05, -0.075, -0.55), Vector3(10.0, 70.0, -2.0)],
	[0.62, Vector3(0.05, -0.08, -0.56), Vector3(6.0, 58.0, -6.0)],
	[0.78, Vector3(0.07, -0.1, -0.58), Vector3(24.0, -36.0, 14.0)],
	[0.9, Vector3(0.1, -0.13, -0.61), Vector3(14.0, -10.0, 4.0)],
	[1.0, Vector3(0.14, -0.15, -0.64), Vector3(4.0, 4.0, 0.0)],
]

var _wheel: Node3D
var _cars: Array[Node3D] = []
var _riders: Array[Node3D] = []
var _lights: Array[Node3D] = []
var _angle := 0.0
var _target := 0.0
var _omega := 0.0
var _swing := PackedFloat32Array()
var _swing_v := PackedFloat32Array()
var _heat := 0.0
var _time := 0.0
var _chase := 0.0
var _driven := false
var _spin := 0.0
var _fireworks := false
var _flicked := false
var _stopped := false
var _bursts := 0
var _rig: HandRig


func setup(v: WeaponView) -> void:
	register(v)
	_wheel = v.part("Wheel")
	for i in CARS:
		_cars.append(v.part("Car%d" % i))
		_riders.append(v.part("Rider%d" % i))
	for n in ["LightsA", "LightsB", "LightsC"]:
		_lights.append(v.part(n))
	_swing.resize(CARS)
	_swing_v.resize(CARS)
	_rig = HandRig.of(v.model)
	var w := weapons_of(v)
	_target = fired_of(v, w) * STEP
	_angle = _target


func fired(v: WeaponView) -> void:
	_target += STEP
	_heat = 1.0
	var feed := v.part("FeedPoint")
	if feed:
		v.spark_burst(WeaponInspect.in_model(v, feed), Vector3(0.6, 1.0, 0.0), SPARKS, 4, 0.45, 0.18, 0.004)


func event(_v: WeaponView, _event_name: StringName) -> void:
	pass


func update(v: WeaponView, delta: float) -> void:
	if _wheel == null or delta <= 0.0:
		return
	_time += delta
	_heat = maxf(0.0, _heat - HEAT_DECAY * delta)
	var w := weapons_of(v)
	var fired_count := fired_of(v, w)
	var angle := _angle
	var shown_fired := fired_count
	var loaded := CARS
	if v.is_reloading() and _wheel.has_meta(&"bw_angle"):
		angle = float(_wheel.get_meta(&"bw_angle"))
		shown_fired = int(_wheel.get_meta(&"bw_fired", fired_count))
		loaded = int(_wheel.get_meta(&"bw_loaded", CARS))
		_driven = true
	else:
		if _driven:
			# Back from a reload: the fresh wheel sits on its first car.
			_driven = false
			_wheel.remove_meta(&"bw_angle")
			_target = fired_count * STEP
			angle = _target
			_omega = 0.0
		# Keep the target on the car the ammo says (pickups, recharges).
		var want := fposmod(fired_count * STEP - _target, 360.0)
		if want > 0.5 and want < 359.5:
			_target += want
		angle = lerpf(_angle, _target + _spin, 1.0 - exp(-FOLLOW * delta))
	var omega := deg_to_rad(angle - _angle) / delta
	var alpha := clampf((omega - _omega) / delta, -400.0, 400.0)
	_omega = omega
	_angle = angle
	_pose(v, angle, alpha, delta)
	_show_riders(shown_fired, loaded)
	_light(v, w, delta)


## The wheel at `angle` (degrees from rest) and every car hanging level from
## its pin, swinging as a pendulum driven by the pin's acceleration.
func _pose(v: WeaponView, angle: float, alpha: float, delta: float) -> void:
	var a := deg_to_rad(angle)
	_wheel.transform = v.rest_transform("Wheel") * Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO)
	var w2 := _omega * _omega
	var steps := 2 if delta > 0.02 else 1
	var h := delta / steps
	for i in CARS:
		var car := _cars[i]
		if car == null:
			continue
		var phi := PI / 2.0 - TAU * i / CARS + a
		# The pin's acceleration: tangential (alpha) and centripetal (omega^2).
		var acc_h := (-sin(phi) * alpha - cos(phi) * w2) * PIN_R * DRIVE
		var acc_v := (cos(phi) * alpha - sin(phi) * w2) * PIN_R * DRIVE
		var th := _swing[i]
		var thv := _swing_v[i]
		for _k in steps:
			var acc := (-acc_h * cos(th) - (GRAVITY + acc_v) * sin(th)) / ARM - DAMP * thv
			thv += acc * h
			th += thv * h
		var lim := deg_to_rad(SWING_MAX)
		if absf(th) > lim:
			th = clampf(th, -lim, lim)
			thv *= -0.3
		_swing[i] = th
		_swing_v[i] = thv
		car.transform = v.rest_transform("Car%d" % i) * Transform3D(Basis(Vector3.RIGHT, th - a), Vector3.ZERO)


## Car i still carries its round when it has not reached the top yet.
func _show_riders(fired_count: int, loaded: int) -> void:
	for i in CARS:
		if _riders[i]:
			_riders[i].visible = i >= fired_count and i < fired_count + loaded


## The rim bulbs chase (two phases of three lit), faster with firing heat; dark when empty.
func _light(v: WeaponView, w: WeaponController, delta: float) -> void:
	var empty := w != null and w.magazine() <= 0 and not v.is_reloading()
	_chase += delta * (CHASE_IDLE + CHASE_FIRE * _heat + absf(_omega) * 1.5)
	var step := int(_chase)
	for i in _lights.size():
		if _lights[i]:
			_lights[i].visible = not empty and (i + step) % 3 != 0


# --- inspect ---------------------------------------------------------------------

func inspect_length() -> float:
	return INSPECT_LENGTH


func inspect_poses() -> Array:
	return INSPECT_POSES


func inspect_start(v: WeaponView) -> void:
	inspect_end(v)
	_fireworks = v.inspect_rare(FIREWORKS_CHANCE)
	_flicked = false
	_stopped = false
	_bursts = 0


## The hand goes to the rim and flicks it; the wheel whirls, coasts and
## ratchets to a stop on the same car; the hand goes back to the foregrip.
func inspect(v: WeaponView, t: float) -> void:
	var turns := 4.0 if _fireworks else 2.0
	# The spin: fast off the flick, slowing to a stop (ease-out), whole turns.
	var u := clampf((t - FLICK_AT) / (SPIN_END - FLICK_AT), 0.0, 1.0)
	_spin = 360.0 * turns * (1.0 - pow(1.0 - u, 2.6))
	if u > 0.0:
		_heat = maxf(_heat, 1.0 - u)
	if t >= FLICK_AT and not _flicked:
		_flicked = true
		Sfx.play(&"bw_flick", -4.0)
		Sfx.play(&"bw_spin", -5.0)
	if t >= SPIN_END and not _stopped:
		_stopped = true
		Sfx.play(&"bw_stop", -5.0)
	_pose_hand(v, t)
	if _fireworks:
		_pop_fireworks(v, t)


func inspect_end(v: WeaponView) -> void:
	_target += _spin
	_spin = 0.0
	var arm := v.part("ArmL")
	if arm:
		arm.transform = v.rest_transform("ArmL")
	if _rig:
		_rig.set_pose(&"L", HandRig.Pose.GRIP, 0.12)


## The support hand: off the foregrip, up to the wheel's front rim with the
## index finger out, a flick down through the rim, and home again.
func _pose_hand(v: WeaponView, t: float) -> void:
	var arm := v.part("ArmL")
	if arm == null:
		return
	var go := WeaponInspect.window(t, 0.45, 0.85)
	var back := WeaponInspect.window(t, 1.25, 1.7)
	var flick := WeaponInspect.hump(t, FLICK_AT - 0.06, FLICK_AT + 0.12)
	var k := go * (1.0 - back)
	var off := HAND_RIM * k + Vector3(0.0, -0.035, 0.012) * flick
	var drop := WeaponInspect.hump(t, 0.4, 0.7) + WeaponInspect.hump(t, 1.3, 1.75)
	off.y -= 0.05 * drop
	var rot := HAND_ROT * k + Vector3(-25.0, 0.0, 0.0) * flick
	var rest := v.rest_transform("ArmL")
	arm.transform = Transform3D(rest.basis * Basis.from_euler(rot * (PI / 180.0)), rest.origin + off)
	if _rig:
		if t > 0.42 and t < 0.5:
			_rig.set_pose(&"L", HandRig.Pose.OPEN, 0.1)
		elif t > 0.7 and t < 0.78:
			_rig.set_pose(&"L", HandRig.Pose.POINT, 0.1)
		elif t > 1.15 and t < 1.22:
			_rig.set_pose(&"L", HandRig.Pose.RELAXED, 0.12)
		elif t > 1.62 and t < 1.7:
			_rig.set_pose(&"L", HandRig.Pose.GRIP, 0.1)


## Fireworks Night: bursts of colour pop over the wheel while it whirls.
func _pop_fireworks(v: WeaponView, t: float) -> void:
	var due := int(clampf((t - 1.05) / 0.22, 0.0, 6.0))
	while _bursts < due:
		_bursts += 1
		var hub := v.part("Wheel")
		if hub == null:
			return
		var at := WeaponInspect.in_model(v, hub) + Vector3(randf_range(-0.03, 0.03), 0.09 + randf() * 0.05, randf_range(-0.06, 0.06))
		var colours := [FIREWORKS[randi() % FIREWORKS.size()], FIREWORKS[randi() % FIREWORKS.size()], Color(1, 1, 1)]
		FxBurst.spawn(v.model, at, Vector3.UP, colours, 22, 0.55, 0.7, 0.005, 180.0, Vector3(0, -0.6, 0), WeaponView._burst_mesh())
		Sfx.play(&"bw_pop", -8.0, randf_range(0.9, 1.15))


# --- shared with the reload -----------------------------------------------------

static func register(v: WeaponView) -> void:
	for part in ["Mag", "MagHolo", "Wheel", "LightsA", "LightsB", "LightsC"]:
		v.register_part(part)
	for i in CARS:
		v.register_part("Car%d" % i)
		v.register_part("Rider%d" % i)


## Rounds fired from the wheel in hand (0 in previews).
static func fired_of(v: WeaponView, w: WeaponController) -> int:
	if w == null:
		return 0
	return clampi(v.data.magazine_size - w.magazine(), 0, CARS)


## The held weapon's controller when the view shows that weapon (null in previews).
static func weapons_of(v: WeaponView) -> WeaponController:
	if v.player and v.player.weapons and v.player.weapons.current == v.data:
		return v.player.weapons
	return null
