class_name ThrowView
extends Node3D
## The throwing arm in first person: a child of the WeaponView (the same
## scaled-down space as every viewmodel: view units, the eye at the origin,
## x right, y up, -z ahead). It shows the throwable's model
## (art/blender/build_throwables.py: the item in the right hand) and moves the
## whole arm through key poses while the gun dips out of sight
## (WeaponView.throw_dip):
##
##   draw     the hand comes up from the belt with the item (the gun dips)
##   wind     the arm draws back over the shoulder (an underhand toss swings
##            low behind the hip) and holds there, breathing, while aimed
##   release  the arm whips through; the item leaves the hand at RELEASE
##   follow   the arm carries on across and down, the wrist snaps, the
##            fingers open; then it drops away and the gun comes back up
##
## A key pose is the grip's place (p), the forearm's way from the wrist to
## the elbow (f) and the back of the hand's way (b), in view units, plus a
## wrist flex (degrees, towards the palm). The arm is turned as a rigid
## piece so the hand keeps its solved grip on the item; the forearm always
## runs back towards the body (tools/throw_grip_audit.gd checks every key pose:
## a humanoid hand, a reachable elbow, fingers on the item, no camera clip).
## Positions follow a Catmull-Rom curve through the keys, so the arm moves on
## smooth arcs, eased per segment (the throw accelerates, the follow-through
## decelerates).

signal released
signal finished

## Seconds of each part of the motion.
const DRAW_TIME := 0.26
const WIND_TIME := 0.24
const QUICK_WIND := 0.1
const RELEASE_TIME := 0.09
const FOLLOW_TIME := 0.15
const OUT_TIME := 0.2
## How fast the gun dips out and comes back (1/s).
const DIP_IN := 7.5
const DIP_OUT := 5.0
## Breathing sway while held wound up (view units, Hz).
const SWAY := 0.004
const SWAY_HZ := 0.9

## Key poses per ThrowableData.Style: name -> [p, f, b, wrist flex].
const POSES := {
	ThrowableData.Style.OVERHAND: {
		&"belt": [Vector3(0.3, -0.52, -0.28), Vector3(0.1, 0.62, 0.78), Vector3(0.9, 0.0, 0.4), 0.0],
		&"held": [Vector3(0.18, -0.18, -0.4), Vector3(0.32, -0.58, 0.75), Vector3(0.75, 0.55, 0.35), 0.0],
		&"windup": [Vector3(0.31, -0.05, -0.33), Vector3(0.35, -0.75, 0.56), Vector3(0.55, 0.2, 0.8), -10.0],
		&"release": [Vector3(0.1, -0.07, -0.6), Vector3(0.38, -0.55, 0.74), Vector3(0.35, 0.9, 0.25), 0.0],
		&"follow": [Vector3(-0.04, -0.36, -0.5), Vector3(0.55, -0.35, 0.76), Vector3(0.2, 0.85, -0.4), 30.0],
		&"out": [Vector3(0.08, -0.82, -0.34), Vector3(0.3, -0.1, 0.95), Vector3(0.3, 0.9, 0.0), 20.0],
	},
	ThrowableData.Style.LOB: {
		&"belt": [Vector3(0.3, -0.52, -0.28), Vector3(0.1, 0.62, 0.78), Vector3(0.9, 0.0, 0.4), 0.0],
		&"held": [Vector3(0.18, -0.18, -0.4), Vector3(0.32, -0.58, 0.75), Vector3(0.75, 0.55, 0.35), 0.0],
		&"windup": [Vector3(0.31, -0.11, -0.28), Vector3(0.3, -0.8, 0.52), Vector3(0.6, 0.1, 0.8), -12.0],
		&"release": [Vector3(0.12, 0.0, -0.58), Vector3(0.36, -0.62, 0.7), Vector3(0.3, 0.75, 0.6), 5.0],
		&"follow": [Vector3(0.02, -0.2, -0.56), Vector3(0.5, -0.45, 0.74), Vector3(0.2, 0.9, -0.2), 30.0],
		&"out": [Vector3(0.08, -0.82, -0.34), Vector3(0.3, -0.1, 0.95), Vector3(0.3, 0.9, 0.0), 20.0],
	},
	ThrowableData.Style.UNDERHAND: {
		&"belt": [Vector3(0.3, -0.52, -0.28), Vector3(0.1, 0.62, 0.78), Vector3(0.9, 0.0, 0.4), 0.0],
		&"held": [Vector3(0.17, -0.2, -0.4), Vector3(0.36, -0.52, 0.77), Vector3(0.8, 0.45, 0.4), 0.0],
		&"windup": [Vector3(0.31, -0.41, -0.3), Vector3(0.15, 0.3, 0.94), Vector3(0.95, -0.1, 0.3), -15.0],
		&"release": [Vector3(0.15, -0.22, -0.5), Vector3(0.3, -0.42, 0.86), Vector3(0.6, -0.55, 0.55), 10.0],
		&"follow": [Vector3(0.1, -0.06, -0.56), Vector3(0.3, -0.7, 0.65), Vector3(0.5, -0.4, 0.75), 25.0],
		&"out": [Vector3(0.12, -0.82, -0.34), Vector3(0.3, -0.1, 0.95), Vector3(0.6, 0.6, 0.0), 10.0],
	},
}
## The key poses the grip audit checks, with the item in the hand.
const KEY_POSES: Array[StringName] = [&"held", &"windup", &"release"]

var data: ThrowableData
var model: Node3D
var player: Player
var view: WeaponView
## 0..1: how far the gun is dipped out of the way.
var dip := 0.0

var _arm: Node3D
var _hand: Node3D
var _item: Node3D
var _rig: HandRig
var _hand_rest := Transform3D.IDENTITY
## The arm's frame in its own space: wrist, forearm way, back-of-hand way.
var _wrist := Vector3.ZERO
var _fore := Vector3.BACK
var _back := Vector3.UP
## The playing chain: poses, the time each is reached, and its easing.
var _chain: Array = []
var _times: Array[float] = []
var _eases: Array[int] = []
var _t := 0.0
var _phase := &"idle"
var _release_at := -1.0
var _end_at := -1.0
var _time := 0.0
var _dip_goal := 0.0
var _spinner: Node3D
## The gun whose gloves the hand wears.
var _gloves_of := &""

enum Ease { SMOOTH, IN, OUT }


## Builds the arm for throwable `t` (hidden until a throw starts).
func setup(t: ThrowableData) -> void:
	data = t
	if model:
		model.queue_free()
		model = null
	_arm = null
	if t == null or t.viewmodel == null:
		return
	model = t.viewmodel.instantiate() as Node3D
	model.name = "ThrowModel"
	add_child(model)
	_take_parts()
	_gloves_of = &""
	_no_shadows(model)
	visible = false
	_phase = &"idle"


## Dresses the hand in the gloves the player wears with gun `w` (its loadout's arms).
func setup_gloves(w: WeaponData) -> void:
	if model == null or w == null or w.id == _gloves_of:
		return
	_gloves_of = w.id
	var arms: Variant = Cosmetics.weapon_loadout(w.id).get("arms")
	if arms:
		WeaponCosmetics.apply(model, data, {"arms": arms})


func _take_parts() -> void:
	_arm = model.find_child("ArmR", true, false) as Node3D
	_hand = model.find_child("ArmRHand", true, false) as Node3D
	_item = model.find_child("Item", true, false) as Node3D
	_spinner = model.find_child("Vanes", true, false) as Node3D
	if _arm == null or _hand == null:
		return
	_hand_rest = _hand.transform
	var elbow := _arm.find_child("ElbowR", true, false) as Node3D
	_wrist = _hand.position
	_fore = ((elbow.position if elbow else _wrist + Vector3.BACK) - _wrist).normalized()
	_back = (_hand.transform.basis * Vector3.UP).normalized()
	# The item rides the palm from here on (kept where the build put it).
	if _item and _item.get_parent() != _hand:
		var keep := _hand.global_transform.affine_inverse() * _item.global_transform if _item.is_inside_tree() \
			else (_arm.transform * _hand.transform).affine_inverse() * _item.transform
		_item.get_parent().remove_child(_item)
		_hand.add_child(_item)
		_item.transform = keep
	_rig = HandRig.of(model)


func _no_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_no_shadows(c)


## True while any part of a throw is on screen.
func busy() -> bool:
	return _phase != &"idle"


## The phase now: idle, draw, wind, held, throw.
func phase() -> StringName:
	return _phase


## The item's world transform (where a throw leaves from).
func item_transform() -> Transform3D:
	return _item.global_transform if _item else global_transform


## Out of the belt and up into the hold (then straight into the wind-up).
func draw() -> void:
	if _arm == null:
		return
	visible = true
	if _item:
		_item.visible = true
	if _rig:
		_rig.reset()
	_hand.transform = _hand_rest
	_dip_goal = 1.0
	var p: Dictionary = POSES[data.style]
	_start([_key(p[&"belt"]), _key(p[&"belt"]), _key(p[&"held"]), _key(p[&"windup"]), _key(p[&"windup"])],
		[0.0, 0.0, DRAW_TIME, DRAW_TIME + WIND_TIME, DRAW_TIME + WIND_TIME], [Ease.SMOOTH, Ease.SMOOTH, Ease.SMOOTH, Ease.SMOOTH, Ease.SMOOTH])
	_phase = &"draw"


## Throws from wherever the arm is now: the item leaves at the end of the
## whip (released), then the follow-through and the drop (finished). A quick
## throw (a tap) hurries the wind-up.
func throw(quick := false) -> void:
	if _arm == null:
		return
	var p: Dictionary = POSES[data.style]
	var now := _sample(_t)
	var lead: Array = []
	var times: Array[float] = []
	var t0 := 0.0
	if quick and _phase == &"draw":
		lead = [now, now, _key(p[&"windup"])]
		times = [0.0, 0.0, QUICK_WIND]
		t0 = QUICK_WIND
	else:
		lead = [now, now]
		times = [0.0, 0.0]
	var poses := lead + [_key(p[&"release"]), _key(p[&"follow"]), _key(p[&"out"]), _key(p[&"out"])]
	var rel := t0 + RELEASE_TIME
	times.append_array([rel, rel + FOLLOW_TIME, rel + FOLLOW_TIME + OUT_TIME, rel + FOLLOW_TIME + OUT_TIME])
	var eases: Array[int] = []
	for i in poses.size():
		eases.append(Ease.SMOOTH)
	eases[lead.size()] = Ease.IN
	eases[lead.size() + 1] = Ease.OUT
	_start(poses, times, eases)
	_release_at = rel
	_end_at = times[-1]
	_phase = &"throw"


## Puts the arm in key pose `name` at once (the grip audit, the sheets).
func pose(name: StringName) -> void:
	if _arm == null:
		return
	visible = true
	if _item:
		_item.visible = true
	var k := _key(POSES[data.style][name])
	_apply(k)


## The pose of the whole throw `t` seconds after the draw, for a tap held
## `hold` seconds (the frame strips: tools/throw_sheet.gd).
func seek(t: float, hold := 0.25) -> void:
	var p: Dictionary = POSES[data.style]
	var w := DRAW_TIME + WIND_TIME + hold
	var poses := [_key(p[&"belt"]), _key(p[&"belt"]), _key(p[&"held"]), _key(p[&"windup"]), _key(p[&"windup"]),
		_key(p[&"release"]), _key(p[&"follow"]), _key(p[&"out"]), _key(p[&"out"])]
	var times: Array[float] = [0.0, 0.0, DRAW_TIME, DRAW_TIME + WIND_TIME, w, w + RELEASE_TIME, w + RELEASE_TIME + FOLLOW_TIME,
		w + RELEASE_TIME + FOLLOW_TIME + OUT_TIME, w + RELEASE_TIME + FOLLOW_TIME + OUT_TIME]
	var eases: Array[int] = [Ease.SMOOTH, Ease.SMOOTH, Ease.SMOOTH, Ease.SMOOTH, Ease.SMOOTH, Ease.IN, Ease.OUT, Ease.SMOOTH, Ease.SMOOTH]
	_chain = poses
	_times = times
	_eases = eases
	visible = true
	var released_now := t >= w + RELEASE_TIME
	if _item:
		_item.visible = not released_now
	if _rig:
		_rig.reset()
		if released_now:
			_rig.set_pose(&"R", HandRig.Pose.RELAXED, 0.0)
	_apply(_sample(t))
	dip = clampf(t / 0.18, 0.0, 1.0) * clampf((w + RELEASE_TIME + FOLLOW_TIME + OUT_TIME + 0.2 - t) / 0.2, 0.0, 1.0)


## When the full throw of seek() lets go, for a hold of `hold`.
static func release_time(hold := 0.25) -> float:
	return DRAW_TIME + WIND_TIME + hold + RELEASE_TIME


## Lets the arm go and hides it (a throw cancelled: death, a menu).
func cancel() -> void:
	_phase = &"idle"
	_dip_goal = 0.0
	visible = false


func _process(delta: float) -> void:
	_time += delta
	dip = move_toward(dip, _dip_goal, delta * (DIP_IN if _dip_goal > dip else DIP_OUT))
	if view:
		view.throw_dip = smoothstep(0.0, 1.0, dip)
	if _phase == &"idle" or _arm == null:
		return
	_t += delta
	if _spinner:
		_spinner.rotate_object_local(Vector3.FORWARD, delta * (6.0 if _phase == &"throw" else 2.5))
	var k := _sample(_t)
	if _phase == &"draw" and _t >= _times[-1]:
		_phase = &"held"
	if _phase == &"held" or (_phase == &"draw" and _t >= DRAW_TIME):
		# A small breathing sway while it is held back.
		var s := sin(_time * TAU * SWAY_HZ)
		k[&"p"] = (k[&"p"] as Vector3) + Vector3(s * 0.4, s, 0.0) * SWAY
	_apply(k)
	if _phase == &"throw":
		if _release_at >= 0.0 and _t >= _release_at:
			_release_at = -1.0
			released.emit()
			if _item:
				_item.visible = false
			if _rig:
				_rig.set_pose(&"R", HandRig.Pose.OPEN, 0.07)
				get_tree().create_timer(0.22).timeout.connect(func(): if _rig: _rig.set_pose(&"R", HandRig.Pose.RELAXED, 0.2))
		if _t >= _end_at - 0.12:
			_dip_goal = 0.0
		if _t >= _end_at:
			_phase = &"idle"
			visible = false
			finished.emit()


func _start(poses: Array, times: Array[float], eases: Array[int]) -> void:
	_chain = poses
	_times = times
	_eases = eases
	_t = 0.0


func _key(raw: Array) -> Dictionary:
	return {&"p": raw[0], &"f": (raw[1] as Vector3).normalized(), &"b": (raw[2] as Vector3).normalized(), &"flex": float(raw[3])}


## The pose at `t` along the chain: Catmull-Rom through the keys.
func _sample(t: float) -> Dictionary:
	var n := _chain.size()
	if n == 0:
		return {}
	if t <= _times[0]:
		return _chain[0]
	if t >= _times[n - 1]:
		return _chain[n - 1]
	var i := 0
	while i < n - 2 and t >= _times[i + 1]:
		i += 1
	var span := maxf(1e-4, _times[i + 1] - _times[i])
	var u := clampf((t - _times[i]) / span, 0.0, 1.0)
	match _eases[i + 1]:
		Ease.IN:
			u = u * u * (1.6 - 0.6 * u)
		Ease.OUT:
			u = 1.0 - (1.0 - u) * (1.0 - u)
		_:
			u = smoothstep(0.0, 1.0, u)
	var a: Dictionary = _chain[maxi(0, i - 1)]
	var b: Dictionary = _chain[i]
	var c: Dictionary = _chain[i + 1]
	var d: Dictionary = _chain[mini(n - 1, i + 2)]
	return {
		&"p": _cr(a[&"p"], b[&"p"], c[&"p"], d[&"p"], u),
		&"f": _cr(a[&"f"], b[&"f"], c[&"f"], d[&"f"], u).normalized(),
		&"b": _cr(a[&"b"], b[&"b"], c[&"b"], d[&"b"], u).normalized(),
		&"flex": lerpf(b[&"flex"], c[&"flex"], u),
	}


static func _cr(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u: float) -> Vector3:
	var u2 := u * u
	var u3 := u2 * u
	return 0.5 * ((2.0 * p1) + (p2 - p0) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * u3)


## Places the arm: its forearm along f, the back of its hand towards b, the
## grip (the arm's origin) at p; then bends the wrist by flex.
func _apply(k: Dictionary) -> void:
	if k.is_empty():
		return
	var f: Vector3 = k[&"f"]
	var b: Vector3 = k[&"b"]
	b = (b - f * b.dot(f))
	b = b.normalized() if b.length() > 1e-3 else f.cross(Vector3.RIGHT).normalized()
	var rest_b := (_back - _fore * _back.dot(_fore)).normalized()
	var want := Basis(f, b, f.cross(b))
	var have := Basis(_fore, rest_b, _fore.cross(rest_b))
	var basis := want * have.inverse()
	_arm.transform = Transform3D(basis.orthonormalized(), k[&"p"])
	# Wrist flex: the hand turns about its own X (the knuckle line) through the wrist.
	_hand.transform = _hand_rest * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-float(k[&"flex"]))), Vector3.ZERO)
