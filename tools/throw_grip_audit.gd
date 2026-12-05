extends SceneTree
## Grip audit of the throwables: every throwable (data/throwables) in the
## throwing arm (ThrowView) in each key pose with the item in the hand
## (ThrowView.KEY_POSES: held, windup, release), measured against a human arm.
## Run through tools/dev/check.py (suite `throwables`), or:
##
##   xvfb-run -a godot --audio-driver Dummy --rendering-driver opengl3 --path . \
##       --script res://tools/throw_grip_audit.gd -- [--items=a,b] [--sweep=0]
##
## Prints one line per item and pose, PASS or FAIL with the measurements and
## the reasons, then "[grip] RESULT <n> checks, <m> failed" (exit code 1 when
## any failed). Space is the view's (metres, the eye at the origin, -Z ahead).
## A pose passes when:
##
##   forearm  it runs from the wrist back towards the body (its way to the
##            elbow has +Z, towards the camera, at least FOREARM_BACK)
##   elbow    the elbow (FOREARM down the forearm) sits an upper arm's length
##            from the right shoulder (SHOULDER, give or take SHOULDER_SLACK),
##            with an elbow angle of at least ELBOW_MIN
##   wrist    the hand bends off the forearm within WRIST_FLEX (towards the
##            palm, +) / WRIST_EXTEND (back), and sideways within WRIST_DEV
##   twist    the forearm's turn (thumb against the arm's plane) within TWIST
##   joints   every finger and thumb joint flexes inside human limits
##            (FINGER_LIMITS, THUMB_LIMITS) and spreads within SPREAD
##   contact  no phalanx cuts more than PENETRATION into the item; the thumb
##            and at least 3 of the 4 fingers touch it (within TOUCH); the
##            item is its grip proxy, the GripShape* empties of the model
##            (art/blender/build_throwables.py), the shape the grip was solved on
##   palm     the palm faces the item (its normal within PALM_ANGLE of the way
##            to the item) and rests within PALM_GAP of it
##   camera   at FOVS (16:9), no vertex of the arm or item inside the view is
##            nearer the eye than NEAR_SAFE (the camera's near plane is 0.1 here)
##
## With --sweep=1 (the default) the whole throw (ThrowView.seek) is also swept
## frame by frame for the forearm and camera rules, as a "motion" row.
##
## Script mode compiles this file before the autoloads exist, so it only uses
## untyped references to game classes.

const DATA_DIR := "res://data/throwables"
const VIEW_SCRIPT := "res://scripts/throwables/throw_view.gd"
const FOREARM_BACK := 0.15
## Wrist to elbow, and the right shoulder against the eye (metres).
const FOREARM := 0.26
const UPPER_ARM := 0.3
const SHOULDER := Vector3(0.19, -0.24, 0.06)
## The shoulder moves with the throw (the torso turns and leans into it).
const SHOULDER_SLACK := 0.12
const ELBOW_MIN := 30.0
const WRIST_FLEX := 80.0
const WRIST_EXTEND := 70.0
const WRIST_DEV := 35.0
const TWIST := 120.0
## Per joint (knuckle, middle, tip): [least, most] flex in degrees.
const FINGER_LIMITS := [[-15.0, 100.0], [-5.0, 110.0], [-12.0, 90.0]]
const THUMB_LIMITS := [[-15.0, 75.0], [-15.0, 85.0], [-20.0, 85.0]]
const SPREAD := 25.0
const PENETRATION := 0.003
const TOUCH := 0.006
const PALM_ANGLE := 60.0
const PALM_GAP := 0.03
const FOVS: Array[float] = [60.0, 72.0, 100.0]
const ASPECT := 16.0 / 9.0
const NEAR_SAFE := 0.13
const SWEEP_STEP := 1.0 / 60.0
## The kit's finger radii at the throwables' hand scale (hand_kit.py:
## FINGER_R, per finger, TAPER along each phalanx; THUMB_R).
const HAND_SCALE := 0.8
const FINGER_R := 0.0125
const FINGER_SHARE := {"Index": 1.0, "Middle": 1.0, "Ring": 0.97, "Pinky": 0.9}
const TAPER: Array[float] = [1.0, 0.95, 0.9, 0.86]
const THUMB_R: Array[float] = [0.0145, 0.0138, 0.013, 0.0122]
const FINGERS: Array[String] = ["Index", "Middle", "Ring", "Pinky"]

var opts := {}
var _checks := 0
var _failed := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.trim_prefix("--").split("=", true, 1)
			opts[kv[0]] = kv[1]
	create_timer(600.0).timeout.connect(func(): quit(2))
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var wanted := String(opts.get("items", "")).split(",", false)
	for t in _throwables():
		if not wanted.is_empty() and not String(t.id) in wanted:
			continue
		var view = load(VIEW_SCRIPT).new()
		root.add_child(view)
		view.setup(t)
		if view.model == null:
			_report(t.id, "model", ["no viewmodel"], "")
			view.free()
			continue
		for pose in view.KEY_POSES:
			view.pose(pose)
			_check_pose(view, t, String(pose))
		if String(opts.get("sweep", "1")) == "1":
			_sweep(view, t)
		view.free()
	print("[grip] RESULT %d checks, %d failed" % [_checks, _failed])
	quit(1 if _failed > 0 else 0)


func _throwables() -> Array:
	var list := []
	for f in DirAccess.get_files_at(DATA_DIR):
		if f.ends_with(".tres"):
			list.append(load(DATA_DIR + "/" + f))
	list.sort_custom(func(a, b): return String(a.id) < String(b.id))
	return list


func _node(view, name: String) -> Node3D:
	return view.model.find_child(name, true, false) as Node3D


## One key pose: every rule, one line.
func _check_pose(view, t, pose: String) -> void:
	var fails: Array[String] = []
	var info: Array[String] = []
	_arm_rules(view, fails, info)
	_joint_rules(view, fails, info)
	_contact_rules(view, fails, info)
	_camera_rules(view, fails, info)
	_report(t.id, pose, fails, " ".join(info))


## Forearm, elbow, wrist and twist.
func _arm_rules(view, fails: Array[String], info: Array[String]) -> void:
	var hand := _node(view, "ArmRHand")
	var elbow_mark := _node(view, "ElbowR")
	var wrist := hand.global_position
	var f := (elbow_mark.global_position - wrist).normalized()
	info.append("forearm=%.2f" % f.z)
	if f.z < FOREARM_BACK:
		fails.append("forearm points away from the body (z %.2f)" % f.z)
	var elbow := wrist + f * FOREARM
	var upper := elbow.distance_to(SHOULDER)
	info.append("upper=%.2f" % upper)
	if absf(upper - UPPER_ARM) > SHOULDER_SLACK:
		fails.append("elbow %.2f from the shoulder (upper arm %.2f)" % [upper, UPPER_ARM])
	var bend := rad_to_deg((SHOULDER - elbow).angle_to(wrist - elbow))
	info.append("elbow=%.0f" % bend)
	if bend < ELBOW_MIN:
		fails.append("elbow folded to %.0f deg" % bend)
	# The wrist: the hand's way (to the fingers) against the forearm's (to the hand).
	var hb := hand.global_basis.orthonormalized()
	var along := -f
	var palm := -hb.y
	var palm_side := (palm - along * palm.dot(along)).normalized()
	var side := along.cross(palm_side)
	var fingers := -hb.z
	var flex := rad_to_deg(atan2(fingers.dot(palm_side), fingers.dot(along)))
	var dev := rad_to_deg(atan2(fingers.dot(side), fingers.dot(along)))
	info.append("wrist=%.0f/%.0f" % [flex, dev])
	if flex > WRIST_FLEX or flex < -WRIST_EXTEND:
		fails.append("wrist bent %.0f deg" % flex)
	if absf(dev) > WRIST_DEV:
		fails.append("wrist turned sideways %.0f deg" % dev)
	# Twist: the thumb's side (the right hand's -X) against the neutral turn,
	# where it points up the arm's plane (towards the shoulder, off the forearm).
	var neutral := SHOULDER - elbow
	neutral = (neutral - along * neutral.dot(along)).normalized()
	var thumb_side := -hb.x
	thumb_side = (thumb_side - along * thumb_side.dot(along)).normalized()
	var twist := rad_to_deg(neutral.signed_angle_to(thumb_side, along))
	info.append("twist=%.0f" % twist)
	if absf(twist) > TWIST:
		fails.append("forearm twisted %.0f deg" % twist)


## Every finger and thumb joint: flex and spread against its parent.
func _joint_rules(view, fails: Array[String], _info: Array[String]) -> void:
	for f_name in FINGERS + ["Thumb"]:
		var limits: Array = THUMB_LIMITS if f_name == "Thumb" else FINGER_LIMITS
		var parent := _node(view, "ArmRThumbBase" if f_name == "Thumb" else "ArmRHand")
		for j in 3:
			var node := _node(view, "ArmR%s%d" % [f_name, j + 1])
			if node == null or parent == null:
				fails.append("no %s%d" % [f_name, j + 1])
				break
			var d: Vector3 = parent.global_basis.orthonormalized().inverse() * (-node.global_basis.z).normalized()
			var flex := rad_to_deg(atan2(-d.y, -d.z))
			var spread := rad_to_deg(atan2(d.x, -d.z))
			if flex < limits[j][0] - 0.5 or flex > limits[j][1] + 0.5:
				fails.append("%s%d flex %.0f" % [f_name, j + 1, flex])
			# The thumb's base sets its lie; its first joint may swing.
			if f_name != "Thumb" and j > 0 and absf(spread) > SPREAD:
				fails.append("%s%d spread %.0f" % [f_name, j + 1, spread])
			parent = node


## Fingers and thumb on the item (no cutting in), the palm towards it.
func _contact_rules(view, fails: Array[String], info: Array[String]) -> void:
	var shapes: Array = view.model.find_children("GripShape*", "Node3D", true, false)
	if shapes.is_empty():
		fails.append("no GripShape proxy")
		return
	var touching := 0
	var deepest := 0.0
	var thumb_on := false
	var gaps: Array[String] = []
	for f_name in FINGERS + ["Thumb"]:
		var best := INF
		for j in 3:
			var node := _node(view, "ArmR%s%d" % [f_name, j + 1])
			var next := _node(view, "ArmR%s%d" % [f_name, j + 2]) if j < 2 else _node(view, "ArmR%sTip" % f_name)
			if node == null or next == null:
				continue
			var r := _radius(f_name, j)
			for k in 7:
				var p := node.global_position.lerp(next.global_position, k / 6.0)
				var d := _distance(shapes, p) - r
				best = minf(best, d)
				deepest = minf(deepest, d)
		gaps.append("%.1f" % (best * 1000.0))
		if best <= TOUCH:
			if f_name == "Thumb":
				thumb_on = true
			else:
				touching += 1
	info.append("touch=%d%s gaps=%smm cut=%.1fmm" % [touching, "+thumb" if thumb_on else "", "/".join(gaps), 0.0 if deepest >= 0.0 else -deepest * 1000.0])
	if -deepest > PENETRATION:
		fails.append("a finger cuts %.1f mm into the item" % (-deepest * 1000.0))
	if not thumb_on:
		fails.append("the thumb does not touch the item")
	if touching < 3:
		fails.append("only %d fingers touch the item" % touching)
	var palm := _node(view, "ArmRPalmPoint")
	var hand := _node(view, "ArmRHand")
	var normal := -hand.global_basis.orthonormalized().y
	var at := palm.global_position
	var gap := _distance(shapes, at)
	var toward := _nearest(shapes, at) - at
	var angle := rad_to_deg(normal.angle_to(toward)) if toward.length() > 1e-4 else 0.0
	info.append("palm=%.0fdeg/%.0fmm" % [angle, gap * 1000.0])
	if angle > PALM_ANGLE:
		fails.append("the palm faces %.0f deg off the item" % angle)
	if gap > PALM_GAP:
		fails.append("the palm stands %.0f mm off the item" % (gap * 1000.0))


func _radius(f_name: String, j: int) -> float:
	if f_name == "Thumb":
		return minf(THUMB_R[j], THUMB_R[j + 1]) * HAND_SCALE
	return FINGER_R * FINGER_SHARE[f_name] * minf(TAPER[j], TAPER[j + 1]) * HAND_SCALE


## Signed distance from `p` to the nearest grip proxy.
func _distance(shapes: Array, p: Vector3) -> float:
	var best := INF
	for s in shapes:
		best = minf(best, _shape_distance(s, p))
	return best


func _shape_distance(s: Node3D, p: Vector3) -> float:
	var xf := s.global_transform
	if s.name.begins_with("GripShapeCapsule"):
		var a := xf.origin
		var b := xf * Vector3.UP
		var r := xf.basis.x.length()
		return p.distance_to(_on_segment(a, b, p)) - r
	if s.name.begins_with("GripShapeEllipsoid"):
		var radii := Vector3(xf.basis.x.length(), xf.basis.y.length(), xf.basis.z.length())
		var q := xf.basis.orthonormalized().inverse() * (p - xf.origin)
		var k0 := (q / radii).length()
		var k1 := (q / (radii * radii)).length()
		return k0 * (k0 - 1.0) / k1 if k1 > 1e-6 else -radii[radii.min_axis_index()]
	return p.distance_to(xf.origin) - xf.basis.x.length()


## The nearest point on the proxies' cores (a sphere's or ellipsoid's centre,
## a capsule's axis) to `p`: where the palm should face.
func _nearest(shapes: Array, p: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var best_d := INF
	for s in shapes:
		var xf: Transform3D = s.global_transform
		var c := _on_segment(xf.origin, xf * Vector3.UP, p) if s.name.begins_with("GripShapeCapsule") else xf.origin
		var d := _shape_distance(s, p)
		if d < best_d:
			best_d = d
			best = c
	return best


func _on_segment(a: Vector3, b: Vector3, p: Vector3) -> Vector3:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
	return a + ab * t


## No vertex in view nearer the eye than NEAR_SAFE, at every FOV.
func _camera_rules(view, fails: Array[String], info: Array[String]) -> void:
	var worst := _nearest_in_view(view, FOVS[-1])
	info.append("near=%.2f" % worst)
	for fov in FOVS:
		var near := _nearest_in_view(view, fov)
		if near < NEAR_SAFE:
			fails.append("clips the camera at fov %d (%.2f from the eye)" % [int(fov), near])
			break


## The nearest depth of any visible arm or item vertex inside the view at `fov`.
func _nearest_in_view(view, fov: float) -> float:
	var ty := tan(deg_to_rad(fov) * 0.5)
	var tx := ty * ASPECT
	var near := INF
	for mi in view.model.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var xf: Transform3D = mi.global_transform
		var faces: PackedVector3Array = mi.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var v := xf * faces[i]
			var depth := -v.z
			if depth <= 0.0:
				continue
			if absf(v.x) <= depth * tx and absf(v.y) <= depth * ty:
				near = minf(near, depth)
	return near


## The whole throw, frame by frame: the forearm and camera rules only.
func _sweep(view, t) -> void:
	var fails: Array[String] = []
	var hold := 0.25
	var end: float = view.release_time(hold) + view.FOLLOW_TIME + view.OUT_TIME
	var least_z := INF
	var least_near := INF
	var near_at := 0.0
	var time := 0.0
	while time <= end:
		view.seek(time, hold)
		var hand := _node(view, "ArmRHand")
		var elbow := _node(view, "ElbowR")
		var f := (elbow.global_position - hand.global_position).normalized()
		least_z = minf(least_z, f.z)
		var near := _nearest_in_view(view, FOVS[-1])
		if near < least_near:
			least_near = near
			near_at = time
		if f.z < FOREARM_BACK and fails.size() < 3:
			fails.append("forearm points away at %.2fs (z %.2f)" % [time, f.z])
		time += SWEEP_STEP
	if least_near < NEAR_SAFE:
		fails.append("clips the camera during the throw (%.2f from the eye at %.2fs)" % [least_near, near_at])
	_report(t.id, "motion", fails, "frames=%d forearm_min=%.2f near_min=%.2f@%.2fs" % [int(end / SWEEP_STEP) + 1, least_z, least_near, near_at])


func _report(id: StringName, pose: String, fails: Array, info: String) -> void:
	_checks += 1
	if not fails.is_empty():
		_failed += 1
	print("[grip] %-15s %-8s %s  %s%s" % [id, pose, "PASS" if fails.is_empty() else "FAIL", info,
		"" if fails.is_empty() else "  <- " + "; ".join(fails)])
