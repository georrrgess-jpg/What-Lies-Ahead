extends RefCounted
## Flare Fun break-open reload. The gun tips up and rolls toward the eye, the
## right thumb presses the latch and the barrel drops open on its hinge (the
## left hand rides it down); the spent shell kicks out of the chamber in a
## puff of smoke. The left hand lets go and drops away, a hologram shell
## prints in behind the open breech, the hand comes back and thumbs it home,
## takes the barrel again and flicks it shut; the right thumb cocks the hammer
## and the portholes light up with the new flare. One sound (ff_reload) is
## timed to the whole of it.

## Degrees the barrel drops (scripts/weapons/views/flare_fun_view.gd BREAK_ANGLE).
const BREAK := 42.0
const HAMMER_DOWN := 52.0
const LATCH_PRESS := 24.0
## When (0-1 of the reload) the barrel is open, the hand lets go, the new
## shell is pushed home, the hand takes the barrel again and it is shut.
const OPEN_START := 0.1
const OPEN_END := 0.2
const LET_GO := 0.27
const PUSH_START := 0.58
const PUSH_END := 0.66
const TAKE := 0.71
const SHUT_START := 0.74
const SHUT_END := 0.8
## The left arm (ArmL) on the open barrel, as an offset from its rest pose
## (model space) and a turn: where it is when it lets go and takes hold again.
const ARM_OPEN := Vector3(0.0, -0.066, 0.003)
const ARM_OPEN_ROT := Vector3(-BREAK, 0.0, 0.0)
## Where the new shell prints in: behind the open breech along the bore (barrel space).
const SHELL_BACK := Vector3(0.0, 0.0, 0.075)
const SMOKE := [Color(1.0, 0.75, 0.7), Color(0.9, 0.85, 0.85), Color(1.0, 0.5, 0.4)]


func play(v: WeaponView, d: float) -> void:
	for p in ["Barrel", "Round", "Hammer", "Latch", "Cell"]:
		v.register_part(p)
	var rig := HandRig.of(v.model)
	var anchor := v.model.find_child("GripUpper", true, false) as Node3D
	# The whole gun: up and rolled toward the eye while it is open, then back.
	v.track("Root", d, [[0.1, Vector3(-0.01, 0.035, 0.02), Vector3(10, 8, 20)], [0.7, Vector3(-0.015, 0.04, 0.025), Vector3(12, 10, 24)],
		[0.78, Vector3(0.0, 0.05, 0.0), Vector3(-6, 2, 6)], [0.92, Vector3.ZERO, Vector3.ZERO]])
	# The hammer starts down (it fell on the shot) and is cocked at the end.
	v.track("Hammer", d, [[0.0, Vector3.ZERO, Vector3(HAMMER_DOWN, 0, 0), 1.0, "hold"], [0.84, Vector3.ZERO, Vector3(HAMMER_DOWN, 0, 0)],
		[0.92, Vector3.ZERO, Vector3(-6, 0, 0)], [0.96, Vector3.ZERO, Vector3.ZERO]], Tween.TRANS_QUAD, Tween.EASE_OUT)
	v.track("Latch", d, [[0.04, Vector3.ZERO, Vector3.ZERO], [0.09, Vector3.ZERO, Vector3(-LATCH_PRESS, 0, 0)], [0.2, Vector3.ZERO, Vector3(-LATCH_PRESS, 0, 0)],
		[0.25, Vector3.ZERO, Vector3.ZERO]])
	# Break open (with a little bounce at the stop) ... and snap shut.
	v.track("Barrel", d, [[OPEN_START, Vector3.ZERO, Vector3.ZERO], [OPEN_END, Vector3.ZERO, Vector3(-BREAK, 0, 0)]], Tween.TRANS_BACK, Tween.EASE_OUT)
	v.track("Barrel", d, [[SHUT_START, Vector3.ZERO, Vector3(-BREAK, 0, 0), 1.0, "hold"], [SHUT_END, Vector3.ZERO, Vector3.ZERO]],
		Tween.TRANS_QUAD, Tween.EASE_IN)
	# The portholes go dark with the spent shell and light with the new one.
	v.hide_part(0.0, d, "Cell")
	v.glow_ramp(0.0, 0.05, d, 1.0, 0.2)
	# The spent shell: the extractor lifts it, it kicks out over the shoulder.
	v.track("Round", d, [[0.2, Vector3.ZERO, Vector3.ZERO], [0.24, Vector3(0, 0, 0.025), Vector3.ZERO],
		[0.38, Vector3(0.05, 0.12, 0.22), Vector3(160, 0, 70), 0.8]], Tween.TRANS_QUAD, Tween.EASE_OUT)
	v.burst(0.22, d, "EjectPoint", "steam")
	v.at(0.23, d, func(): v.spark_burst(_eject_point(v), Vector3(0, 1, 0.5), SMOKE, 8, 0.8, 0.5, 0.012))
	v.hide_part(0.38, d, "Round")
	# The hologram shell prints in behind the breech and is pushed home.
	v.track("CellHolo", d, [[0.0, SHELL_BACK, Vector3.ZERO, 1.0, "hold"], [PUSH_START, SHELL_BACK, Vector3.ZERO], [PUSH_END, Vector3.ZERO, Vector3.ZERO]],
		Tween.TRANS_QUAD, Tween.EASE_IN)
	v.holo_build("CellHolo", 0.4, 0.56, d)
	v.solidify("CellHolo", "Round", PUSH_END, d)
	v.at(PUSH_END, d, func(): var c := v.part("Cell"); if c: c.visible = true)
	v.glow_ramp(PUSH_END, PUSH_END + 0.04, d, 0.2, 2.2)
	v.glow_ramp(PUSH_END + 0.04, SHUT_END, d, 2.2, 1.0)
	# The left arm: on the barrel (the rig holds it there) until it lets go,
	# away and back with the thumb to push the shell in, then onto the barrel again.
	v.track("ArmL", d, [[0.0, ARM_OPEN, ARM_OPEN_ROT, 1.0, "hold"], [LET_GO, ARM_OPEN, ARM_OPEN_ROT],
		[0.4, Vector3(-0.1, -0.13, 0.06), Vector3(-30, 10, 30)], [0.5, Vector3(-0.07, -0.02, 0.1), Vector3(20, 0, 10)],
		[PUSH_START, Vector3(-0.045, 0.045, 0.145), Vector3(48, -8, -14)], [PUSH_END, Vector3(-0.04, 0.0, 0.095), Vector3(46, -8, -14)],
		[TAKE, ARM_OPEN, ARM_OPEN_ROT]])
	if rig and anchor:
		rig.attach(&"L", anchor, 0.0)
		v.at(LET_GO, d, func(): rig.detach(&"L", 0.08 * d); rig.set_pose(&"L", HandRig.Pose.RELAXED, 0.1))
		v.at(0.5, d, func(): rig.set_finger(&"L", &"Thumb", HandRig.Pose.OPEN, 0.1); rig.set_finger(&"L", &"Index", HandRig.Pose.PINCH, 0.1))
		v.at(TAKE - 0.04, d, func(): rig.set_pose(&"L", HandRig.Pose.GRIP, 0.08))
		v.at(TAKE, d, func(): rig.attach(&"L", anchor, 0.04 * d))
		# The right thumb leaves the grip to work the latch and the hammer.
		v.at(0.02, d, func(): rig.set_finger(&"R", &"Thumb", HandRig.Pose.RELAXED, 0.08))
		v.at(0.24, d, func(): rig.set_finger(&"R", &"Thumb", HandRig.Pose.GRIP, 0.1))
		v.at(0.82, d, func(): rig.set_finger(&"R", &"Thumb", HandRig.Pose.RELAXED, 0.06))
		v.at(0.95, d, func(): rig.set_finger(&"R", &"Thumb", HandRig.Pose.GRIP, 0.08))
	v.at(SHUT_END, d, func(): var p := v.owner as Player; if p: p.add_shake(0.07))


## Where the spent shell leaves the breech, in the model's space.
func _eject_point(v: WeaponView) -> Vector3:
	var e := v.model.find_child("EjectPoint", true, false) as Node3D
	return v.model.global_transform.affine_inverse() * e.global_position if e else Vector3.ZERO
