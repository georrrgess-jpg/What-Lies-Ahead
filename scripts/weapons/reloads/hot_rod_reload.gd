extends RefCounted
## Hot Rod "side gate": the rifle is canted to bring its loading gate (left
## flank, under the stacks) round to the eye, the left hand lets go of the
## forend, drops under and comes back pinching a round; it thumbs it nose
## first into the gate (the gate swings in, a spring click) and dips for the
## next, one per missing round (HotRodMode: a partial reload is shorter).
## Then the hand goes back to the forend, the rifle rolls level, and if the chamber ran dry the lever
## is thrown once to chamber a round.
##
## The hand is placed from the round: the round (LoadRound) rides between
## thumb and index finger (PINCH), and the arm is placed so the round follows
## its path into the gate.

## The rifle canted (model root): lift of the muzzle, turn in, roll top away
## to the right (degrees, turning the left flank up) and a shift up and in (model units).
const ROLL := Vector3(10.0, 8.0, -30.0)
const SHIFT := Vector3(-0.04, 0.06, -0.03)
## A round's path, relative to the gate mouth (model space): where it waits
## low, where it lines up behind the gate, and how far it is pushed in.
const LOW := Vector3(-0.08, -0.035, 0.025)
const LINE_UP := Vector3(-0.016, -0.004, 0.03)
const PUSH := Vector3(0.02, 0.0, -0.06)
## How much of the push the hand follows (0-1): it lets the round go at the
## gate mouth and the thumb seats it, so the fingers stay off the receiver.
const HAND_PUSH := 0.3
## Within a round (0-1): lining up, pushed home, back down.
const AIM_END := 0.42
const PUSH_END := 0.66
## The gate swings in as the round passes (degrees about its hinge).
const GATE_DEG := 30.0
## The loading hand (model space): where its fingers point (forward, up and
## in, so the forearm runs back, down and out to the left towards the elbow)
## and where the back of the hand faces (out to the left: the palm towards the gate).
const FINGERS := Vector3(0.25, 0.55, -0.8)
const BACK := Vector3(-0.9, 0.3, 0.0)
## How far the hand swings out and down (model units) on its way between the
## forend and the gate, so it clears the rifle instead of passing through it.
const ARC := Vector3(-0.05, -0.05, 0.0)
## When the left hand starts to leave the forend (seconds; its fingers open first).
const LET_GO := 0.1
## The round between the thumb and index fingertips (palm space).
const PINCH := Vector3(0.043, -0.069, -0.061)
## The dry chamber's throw: when it starts after the roll back begins, and how long it takes.
const THROW_AT := 0.1
const THROW_TIME := 0.3

var _v: WeaponView
var _rounds := 0
var _length := 1.0
var _dry := false
var _round: Node3D
var _arm: Node3D
var _palm: Node3D
var _gate: Node3D
var _mouth := Transform3D.IDENTITY
var _rig: HandRig
var _loaded := 0
var _pose := HandRig.Pose.GRIP
var _opened := false
var _closed := false


func play(v: WeaponView, d: float) -> void:
	_v = v
	var c: WeaponController = v.player.weapons if v.player and v.player.weapons and v.player.weapons.current == v.data else null
	_rounds = HotRodMode.rounds_to_load(v.data, c)
	_dry = c == null or c.magazine() <= 0
	# The timeline is the reload's own length (`d` is that too in play; a
	# contact sheet passes 1 s and only reads the fractions).
	_length = HotRodMode.load_time(v.data, _rounds)
	_round = v.part("LoadRound")
	_arm = v.part("ArmL")
	_gate = v.part("Gate")
	_palm = v.model.find_child("ArmLHand", true, false) as Node3D
	var mouth := v.model.find_child("GateMouth", true, false) as Node3D
	if mouth:
		_mouth = mouth.transform
	_rig = HandRig.of(v.model)
	var casing := v.part("Casing")
	if casing:
		casing.visible = false
	if _round:
		_round.visible = false
	v.drive(d, _frame)


## One frame of the reload, `k` 0-1 through it.
func _frame(k: float) -> void:
	var v := _v
	if v == null or not is_instance_valid(v.model):
		return
	var t := k * _length
	var close_at := _length - HotRodMode.LOAD_CLOSE
	# The roll over and back.
	var roll := smoothstep(0.0, HotRodMode.LOAD_OPEN * 0.85, t) * (1.0 - smoothstep(close_at + 0.05, _length - 0.05, t))
	v.model.transform = v.rest_transform("Root") * Transform3D(Basis.from_euler(ROLL * roll * (PI / 180.0)), SHIFT * roll)
	_left_hand(t, close_at)
	# A dry chamber: the lever is thrown once as the rifle rolls back.
	var throw := 0.0
	if _dry:
		var a := (t - close_at - THROW_AT) / THROW_TIME
		if a > 0.0 and a < 1.0:
			throw = sin(a * PI)
		if a > 0.0 and not _opened:
			_opened = true
			Sfx.play(&"hr_lever_open", -4.0)
		if a > 0.55 and not _closed:
			_closed = true
			Sfx.play(&"hr_lever_close", -3.0)
	HotRodView.pose_action(v, throw)


## The left hand: off the forend, a round fetched and thumbed in per missing
## round, back on the forend.
func _left_hand(t: float, close_at: float) -> void:
	if _arm == null or _palm == null or _round == null:
		return
	# Where the round is, and how firmly the hand follows it (0 = on the forend).
	var hold := smoothstep(LET_GO, HotRodMode.LOAD_OPEN * 0.95, t) * (1.0 - smoothstep(close_at, close_at + 0.3, t))
	# The fingers open off the forend before the hand moves, pinch once it is
	# clear, open again as it comes back and close on the forend when it is home.
	var pose := HandRig.Pose.GRIP
	if t < close_at + 0.3 and (t < LET_GO or hold > 0.0):
		pose = HandRig.Pose.PINCH if hold > 0.3 else HandRig.Pose.OPEN
	if pose != _pose:
		_pose = pose
		_rig.set_pose(&"L", pose, 0.08)
	var low := _mouth.origin + LOW
	var line := _mouth.origin + LINE_UP
	var home := line + PUSH
	var let_go := line + PUSH * HAND_PUSH
	var at := low
	# Where the pinch is: on the round, except late in the push.
	var held := low
	var show := false
	var gate := 0.0
	if t >= HotRodMode.LOAD_OPEN and _rounds > 0 and t < close_at:
		var i := mini(int((t - HotRodMode.LOAD_OPEN) / HotRodMode.LOAD_ROUND), _rounds - 1)
		var u := clampf((t - HotRodMode.LOAD_OPEN - i * HotRodMode.LOAD_ROUND) / HotRodMode.LOAD_ROUND, 0.0, 1.0)
		if u < AIM_END:
			var a := smoothstep(0.0, AIM_END, u)
			at = low.lerp(line, a) + Vector3(0.0, 0.015 * sin(a * PI), 0.0)
			held = at
			show = true
		elif u < PUSH_END:
			var a := smoothstep(AIM_END, PUSH_END, u)
			at = line.lerp(home, a)
			held = line.lerp(let_go, a)
			show = true
			gate = sin(a * PI * 0.5)
		else:
			var a := smoothstep(PUSH_END, 1.0, u)
			at = let_go.lerp(low, a)
			held = at
			gate = 1.0 - smoothstep(0.0, 0.4, a)
			if i + 1 > _loaded:
				_loaded = i + 1
				Sfx.play(&"hr_shell_in", -3.0, randf_range(0.96, 1.05))
	elif t < HotRodMode.LOAD_OPEN:
		show = t > HotRodMode.LOAD_OPEN * 0.6 and _rounds > 0
	_round.visible = show
	if _gate:
		_gate.transform = _v.rest_transform("Gate") * Transform3D(Basis(Vector3.UP, deg_to_rad(GATE_DEG * gate)), Vector3.ZERO)
	# The round lies along the gate (model -Z), pinched at PINCH: the palm is
	# placed so that point is on the round's path until it lets go in the push.
	var palm_rest := _v.rest_transform("ArmL") * _palm.transform
	var turn := Basis.looking_at(FINGERS, BACK) * Basis.from_scale(palm_rest.basis.get_scale())
	var carry := Transform3D(turn, held - turn * PINCH) * _palm.transform.affine_inverse()
	_arm.transform = _v.rest_transform("ArmL").interpolate_with(carry, hold).translated(ARC * (4.0 * hold * (1.0 - hold)))
	var tips: Vector3 = _arm.transform * _palm.transform * PINCH
	_round.transform = Transform3D(_mouth.basis, tips + (at - held))
