class_name HotRodView
extends RefCounted
## Hot Rod viewmodel motion (WeaponData.view_script).
##
## Every shot drops the hammer (Hammer), pulls the trigger (Trigger), spits
## flame from the three zoomie stacks (Stack0..2) and kicks the tach needle
## (Needle) to the redline; then the lever is worked: the loop (Lever) throws
## down and forward on its pin, the bolt (Bolt) slides back and re-cocks the
## hammer, the spent case (Casing) flips out of the top, and the lever slams
## home. The right hand rides the lever (HandRig, held on GripLever) with its
## fingers in the loop; the wrist takes WRIST_SHARE of the throw so the
## forearm keeps running back to the elbow. The last round is not worked
## (the reload's closing throw ejects it). The needle idles with a flutter.
## Inspect: the left flank comes round (flames, stacks, gauge), the engine is
## revved (the needle climbs to the redline, the stacks spit), then the rifle
## is spun once round the right hand on its lever loop, the lever flying open
## and snapping shut. One time in RARE_CHANCE the rev ends in a string of
## backfires.

## The lever's throw (degrees about its pin) and the share the wrist takes.
const LEVER_DEG := 44.0
const WRIST_SHARE := 0.45
## The bolt's travel back (model units) and the hammer: fallen, pushed past cocked (degrees).
const BOLT_TRAVEL := 0.034
const HAMMER_FALL := -34.0
const HAMMER_OVER := 7.0
const TRIGGER_PULL := -14.0
## The cycle after a shot (seconds since it): the hammer's fall, the throw down
## (from CYCLE_START over OPEN_TIME), a beat open, the throw home.
const FALL_TIME := 0.02
const CYCLE_START := 0.12
const OPEN_TIME := 0.14
const OPEN_HOLD := 0.04
const CLOSE_TIME := 0.12
## While the lever is worked the rifle is canted (degrees: muzzle up, turn,
## top away to the right) and lifted (model units), so the loop and the hand
## riding it swing up into view; how fast it eases in after the shot and out after the throw.
const CYCLE_TILT := Vector3(7.0, 4.0, -20.0)
const CYCLE_LIFT := Vector3(-0.01, 0.05, 0.0)
const TILT_IN := 0.12
const TILT_OUT := 0.16
## Where in the throw the case leaves the port, its throw (model units/s), spin and life.
const EJECT_AT := 0.75
const CASE_VELOCITY := Vector3(0.55, 1.3, 0.4)
const CASE_GRAVITY := 7.0
const CASE_SPIN := Vector3(14.0, 3.0, 9.0)
const CASE_LIFE := 0.55
## The needle: its sweep to the redline (degrees about the gauge axis), idle and kick.
const NEEDLE_SWEEP := -270.0
const NEEDLE_IDLE := 0.1
const NEEDLE_DECAY := 2.6
## Inspect.
const INSPECT_LENGTH := 3.7
const REV_START := 0.55
const REV_END := 1.55
const SPIN_START := 1.75
const SPIN_END := 2.3
const RARE_CHANCE := 1.0 / 15.0
## The fist's place in the loop during the spin (offset of the right arm, model space),
## the left arm dropping away, and the share of the throw the spin flings the lever.
const SPIN_FIST := Vector3(0.0, -0.006, -0.04)
const SPIN_DROP := Vector3(-0.12, -0.5, 0.25)
const SPIN_FLING := 0.85
const INSPECT_POSES := [
	[0.0, Vector3(0.14, -0.14, -0.62), Vector3(2.0, 12.0, -4.0)],
	[0.14, Vector3(0.03, -0.11, -0.56), Vector3(6.0, 34.0, 18.0)],
	[0.4, Vector3(0.02, -0.11, -0.55), Vector3(8.0, 40.0, 20.0)],
	[0.46, Vector3(0.02, -0.13, -0.62), Vector3(2.0, 50.0, 8.0)],
	[0.64, Vector3(0.02, -0.13, -0.62), Vector3(2.0, 52.0, 8.0)],
	[0.78, Vector3(0.07, -0.14, -0.6), Vector3(6.0, 22.0, 2.0)],
	[1.0, Vector3(0.14, -0.15, -0.62), Vector3(3.0, 0.0, 0.0)],
]
const FLAME := [Color(1.0, 0.85, 0.3), Color(1.0, 0.5, 0.1), Color(1.0, 0.25, 0.05)]

var _lever: Node3D
var _hammer: Node3D
var _bolt: Node3D
var _trigger: Node3D
var _needle: Node3D
var _casing: Node3D
var _gate: Node3D
var _stacks: Array[Node3D] = []
var _rig: HandRig
var _grip: Node3D
var _since_shot := 10.0
## Whether this cycle cants the rifle (after a shot, not on the draw).
var _tilt := false
## The case in flight: where it is, its speed and how long it has flown (-1 = none).
var _case_pos := Vector3.ZERO
var _case_vel := Vector3.ZERO
var _case_age := -1.0
var _cycle := false
## A shot dropped the hammer (it stays down until a throw or a reload re-cocks it).
var _down := false
var _ejected := false
var _was_reloading := false
var _needle_k := 0.0
var _clock := 0.0
## Inspect: the rifle's own nodes (not the arms), the rare roll and its state.
var _gun_nodes: Array[Node3D] = []
var _gun_rest: Array[Transform3D] = []
var _rare := false
var _revved := false
var _spun := false
var _snapped := false
var _popped := 0


func setup(v: WeaponView) -> void:
	for p in ["Lever", "Hammer", "Bolt", "Trigger", "Needle", "Casing", "Gate", "LoadRound", "ArmL", "ArmR", "Cell"]:
		v.register_part(p)
	_lever = v.part("Lever")
	_hammer = v.part("Hammer")
	_bolt = v.part("Bolt")
	_trigger = v.part("Trigger")
	_needle = v.part("Needle")
	_casing = v.part("Casing")
	_gate = v.part("Gate")
	for k in 3:
		_stacks.append(v.model.find_child("Stack%d" % k, true, false) as Node3D)
	if _casing:
		_casing.visible = false
	var round_node := v.part("LoadRound")
	if round_node:
		round_node.visible = false
	_rig = HandRig.of(v.model)
	_grip = v.model.find_child("GripLever", true, false) as Node3D
	if _grip:
		_rig.attach(&"R", _grip, 0.0)
	# Kept here, not registered: a reload resets registered parts and shows them (the decal).
	for child in v.model.get_children():
		var n := child as Node3D
		if n and not String(n.name).begins_with("Arm") and n != _casing:
			_gun_nodes.append(n)
			_gun_rest.append(n.transform)
	# The draw works the lever once (nothing to eject).
	_since_shot = -0.06
	_cycle = true
	_ejected = true
	_tilt = false


func fired(v: WeaponView) -> void:
	_since_shot = 0.0
	_tilt = true
	_ejected = false
	_down = true
	_needle_k = 1.0
	var c := _controller(v)
	_cycle = c == null or c.magazine() > 0
	for s in _stacks:
		if s:
			var at := v.model.global_transform.affine_inverse() * s.global_position
			v.spark_burst(at, Vector3(-0.5, 0.8, 0.4), FLAME, 4, 0.9, 0.18, 0.006)


func update(v: WeaponView, delta: float) -> void:
	_clock += delta
	var before := _since_shot
	_since_shot += delta
	_fly_case(v, delta)
	_needle_k = maxf(0.0, _needle_k - delta * NEEDLE_DECAY * _needle_k)
	var reloading := v.is_reloading()
	if _was_reloading and not reloading:
		# The reload worked the lever (and re-cocked the hammer) itself.
		_down = false
		_cycle = false
	_was_reloading = reloading
	if reloading or v.is_inspecting():
		return
	var round_node := v.part("LoadRound")
	if round_node:
		round_node.visible = false
	_pose_needle(v, 0.0)
	var k := _throw(_since_shot) if _cycle else 0.0
	if _cycle:
		if before < CYCLE_START and _since_shot >= CYCLE_START:
			Sfx.play(&"hr_lever_open", -3.0, randf_range(0.97, 1.04))
		var shut := CYCLE_START + OPEN_TIME + OPEN_HOLD
		if before < shut and _since_shot >= shut:
			Sfx.play(&"hr_lever_close", -2.0, randf_range(0.97, 1.03))
		if k > 0.3:
			_down = false
		if _since_shot >= 0.0 and not _ejected and k >= EJECT_AT:
			_ejected = true
			eject(v)
	pose_action(v, k)
	_pose_tilt(v)
	var fall := clampf(_since_shot / FALL_TIME, 0.0, 1.0) if _down else 0.0
	_pose_hammer(v, k, fall)
	if _trigger:
		var pull := sin(clampf(_since_shot / 0.1, 0.0, 1.0) * PI) if _since_shot >= 0.0 else 0.0
		_trigger.transform = v.rest_transform("Trigger") * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(TRIGGER_PULL * pull)), Vector3.ZERO)


## Cants and lifts the rifle while the lever is worked after a shot (rest
## otherwise, and none while aiming, so the sights stay on the target).
func _pose_tilt(v: WeaponView) -> void:
	var shut := CYCLE_START + OPEN_TIME + OPEN_HOLD + CLOSE_TIME
	var e := 0.0
	if _cycle and _tilt and _since_shot > 0.0:
		var aim := v.player.aim_blend if v.player else v.staged_aim
		e = smoothstep(0.0, CYCLE_START + TILT_IN, _since_shot) * (1.0 - smoothstep(shut - 0.04, shut + TILT_OUT, _since_shot)) * (1.0 - aim)
	v.model.transform = v.rest_transform("Root") * Transform3D(Basis.from_euler(CYCLE_TILT * (e * PI / 180.0)), CYCLE_LIFT * e)


## How far the lever is thrown (0 shut, 1 open) `t` seconds after the shot.
static func _throw(t: float) -> float:
	var a := t - CYCLE_START
	if a <= 0.0:
		return 0.0
	if a < OPEN_TIME:
		var u := a / OPEN_TIME
		return u * u * (3.0 - 2.0 * u)
	a -= OPEN_TIME
	if a < OPEN_HOLD:
		return 1.0
	a -= OPEN_HOLD
	if a < CLOSE_TIME:
		var u := a / CLOSE_TIME
		return 1.0 - u * u
	return 0.0


## Poses the action for a throw of `k` (0 shut .. 1 open): the lever on its
## pin, the bolt back, the right wrist taking its share. Static so the
## reload can work the lever too.
static func pose_action(v: WeaponView, k: float) -> void:
	var lever := v.part("Lever")
	if lever:
		lever.transform = v.rest_transform("Lever") * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(LEVER_DEG * k)), Vector3.ZERO)
	var bolt := v.part("Bolt")
	if bolt:
		bolt.transform = v.rest_transform("Bolt").translated(Vector3(0.0, 0.0, BOLT_TRAVEL * k))
	bend_wrist(v, LEVER_DEG * k * WRIST_SHARE)


## Bends the right wrist by `deg` about the lever's pin axis (as the palm sees
## it): with the hand held on the lever, the forearm turns that much less.
static func bend_wrist(v: WeaponView, deg: float) -> void:
	var palm := v.model.find_child("ArmRHand", true, false) as Node3D
	if palm == null:
		return
	if not palm.has_meta(&"rest"):
		palm.set_meta(&"rest", palm.transform)
	var rest: Transform3D = palm.get_meta(&"rest")
	var arm_basis := v.rest_transform("ArmR").basis
	var axis := ((arm_basis * rest.basis).inverse() * Vector3.RIGHT).normalized()
	palm.transform = Transform3D(rest.basis * Basis(axis, deg_to_rad(deg)), rest.origin)


## The hammer: `fall` 1 = fallen forward; the bolt pushes it past cocked as the lever opens.
func _pose_hammer(v: WeaponView, k: float, fall: float) -> void:
	if _hammer:
		var deg := HAMMER_FALL * fall + HAMMER_OVER * k
		_hammer.transform = v.rest_transform("Hammer") * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(deg)), Vector3.ZERO)


## The needle: an idle flutter plus `extra` (0-1 of the sweep) and the shot's kick.
func _pose_needle(v: WeaponView, extra: float) -> void:
	if _needle == null:
		return
	var idle := NEEDLE_IDLE + 0.015 * sin(_clock * 23.0) + 0.01 * sin(_clock * 37.0)
	var k := clampf(maxf(maxf(idle, extra), _needle_k * 0.92), 0.0, 1.02)
	_needle.transform = v.rest_transform("Needle") * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(NEEDLE_SWEEP * k)), Vector3.ZERO)


## Throws the spent case out of the top.
func eject(v: WeaponView) -> void:
	if _casing == null:
		return
	_case_pos = v.rest_transform("Casing").origin
	_case_vel = CASE_VELOCITY * randf_range(0.9, 1.1)
	_case_age = 0.0
	_casing.visible = true


func _fly_case(v: WeaponView, delta: float) -> void:
	if _casing == null:
		return
	if _case_age < 0.0:
		_casing.visible = false
		return
	_case_age += delta
	if _case_age > CASE_LIFE:
		_case_age = -1.0
		_casing.visible = false
		return
	_case_vel.y -= CASE_GRAVITY * delta
	_case_pos += _case_vel * delta
	var spin := Basis.from_euler(CASE_SPIN * _case_age)
	_casing.transform = Transform3D(v.rest_transform("Casing").basis * spin, _case_pos)
	_casing.visible = true


func _controller(v: WeaponView) -> WeaponController:
	var p := v.player
	if p == null or p.weapons == null or p.weapons.current != v.data:
		return null
	return p.weapons


# --- inspect -------------------------------------------------------------------

func inspect_length() -> float:
	return INSPECT_LENGTH


func inspect_poses() -> Array:
	return INSPECT_POSES


func inspect_start(v: WeaponView) -> void:
	_rare = v.inspect_rare(RARE_CHANCE)
	_revved = false
	_spun = false
	_snapped = false
	_popped = 0
	_cycle = false
	pose_action(v, 0.0)


func inspect(v: WeaponView, t: float) -> void:
	_inspect_rev(v, t)
	_inspect_spin(v, t)


## The rev: the needle climbs to the redline and drops back, the stacks spit
## (the rare one: a string of backfires with big flames).
func _inspect_rev(v: WeaponView, t: float) -> void:
	var rev := 0.0
	if t > REV_START and t < REV_END:
		var u := (t - REV_START) / (REV_END - REV_START)
		rev = sin(minf(1.0, u * 1.6) * PI * 0.5) * (1.0 - smoothstep(0.62, 1.0, u))
		rev += 0.04 * sin(t * 61.0) * rev
		if not _revved:
			_revved = true
			Sfx.play(&"hr_rev", -4.0)
			if _rare:
				Sfx.play(&"hr_backfire", -3.0)
		var pops := 6 if _rare else 2
		var due := int(clampf((u - 0.35) / 0.6, 0.0, 1.0) * pops)
		if u > 0.35 and due > _popped:
			_popped = due
			_spit(v, 12 if _rare else 4, 1.6 if _rare else 1.0)
	_pose_needle(v, rev)


func _spit(v: WeaponView, amount: int, speed: float) -> void:
	for s in _stacks:
		if s:
			var at := v.model.global_transform.affine_inverse() * s.global_position
			v.spark_burst(at, Vector3(-0.5, 0.8, 0.4), FLAME, amount, speed, 0.3, 0.008)


## The spin: the left hand lets go, the right hand loosens into a fist in
## the middle of the loop, and the rifle turns over once round it (muzzle
## down and back under, up and over), the lever flung open and snapped shut.
func _inspect_spin(v: WeaponView, t: float) -> void:
	var arm_l := v.part("ArmL")
	var arm_r := v.part("ArmR")
	var away := smoothstep(SPIN_START - 0.3, SPIN_START - 0.05, t) * (1.0 - smoothstep(SPIN_END + 0.1, SPIN_END + 0.4, t))
	if arm_l:
		arm_l.transform = v.rest_transform("ArmL").translated(SPIN_DROP * away)
	var loose := smoothstep(SPIN_START - 0.12, SPIN_START, t) * (1.0 - smoothstep(SPIN_END, SPIN_END + 0.1, t))
	if loose > 0.0 and not _spun:
		_spun = true
		_rig.detach(&"R", 0.05)
		_rig.set_pose(&"R", HandRig.Pose.RELAXED, 0.08)
		_rig.set_pose(&"L", HandRig.Pose.RELAXED, 0.15)
		Sfx.play(&"hr_lever_open", -6.0, 0.9)
	if arm_r:
		arm_r.transform = v.rest_transform("ArmR").translated(SPIN_FIST * loose)
	var u := clampf((t - SPIN_START) / (SPIN_END - SPIN_START), 0.0, 1.0)
	var turn := -TAU * (u * u * (3.0 - 2.0 * u))
	var fling := sin(u * PI) * SPIN_FLING
	if u >= 1.0 and not _snapped:
		_snapped = true
		_rig.set_pose(&"R", HandRig.Pose.GRIP, 0.06)
		_rig.set_pose(&"L", HandRig.Pose.GRIP, 0.2)
		_rig.attach(&"R", _grip, 0.06)
		Sfx.play(&"hr_lever_close", -2.0, 0.95)
	var pivot := v.rest_transform("ArmR").origin + SPIN_FIST
	var about := Transform3D(Basis.IDENTITY, pivot) * Transform3D(Basis(Vector3.RIGHT, turn), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -pivot)
	for i in _gun_nodes.size():
		var n := _gun_nodes[i]
		var base := _gun_rest[i]
		if n == _lever:
			base = base * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(LEVER_DEG * fling)), Vector3.ZERO)
		elif n == _bolt:
			base = base.translated(Vector3(0.0, 0.0, BOLT_TRAVEL * fling))
		elif n == _needle:
			base = n.transform
		n.transform = about * base
	if u <= 0.0 or u >= 1.0:
		bend_wrist(v, 0.0)


func inspect_end(v: WeaponView) -> void:
	for i in _gun_nodes.size():
		_gun_nodes[i].transform = _gun_rest[i]
	for side in [&"R", &"L"]:
		_rig.set_pose(side, HandRig.Pose.GRIP, 0.1)
	for arm in ["ArmL", "ArmR"]:
		var node := v.part(arm)
		if node:
			node.transform = v.rest_transform(arm)
	if _grip:
		_rig.attach(&"R", _grip, 0.08)
	pose_action(v, 0.0)
	_since_shot = 10.0
