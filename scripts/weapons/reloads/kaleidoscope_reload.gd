extends RefCounted
## Kaleidoscope "change the cartridge": the cannon comes up and cants to show
## its window, the jewels on the tube go dark and the kaleidoscope tube
## (Tube) unscrews, spinning two turns forward off its collar. The spent glass
## drum (Cell) pops out of the window to the left and tumbles away while the
## left hand lets go; a fresh hologram drum (CellHolo), five marbles in it,
## prints in beside the window, slides in and solidifies with a flare. The
## tube screws home, and the jewels light one by one round it (Facet0..5),
## each with a glassy tink a step higher, before the hand wraps the grip
## again. The drum swap is in the reload sound (kd_reload, timed for
## WeaponData.reload_time); the tinks are their own.

const FACETS := 6
const MARBLES := 5
## How far the tube runs forward off its collar as it unscrews (model space, -Z forward).
const TUBE_OUT := Vector3(0.0, 0.0, -0.075)
## Where the spent drum tumbles to, and where the hologram drum prints in.
const DRUM_OUT := Vector3(-0.2, -0.16, 0.04)
const HOLO_AT := Vector3(-0.1, 0.0, 0.0)
## When each jewel lights (fractions of the reload).
const FACET_START := 0.82
const FACET_STEP := 0.022
const SPECTRUM := [Color(1.0, 0.23, 0.36), Color(1.0, 0.6, 0.18), Color(1.0, 0.88, 0.29), Color(0.24, 0.86, 0.52),
	Color(0.24, 0.55, 1.0), Color(0.7, 0.36, 1.0)]


func play(v: WeaponView, d: float) -> void:
	for p in ["Tube", "ArmL"]:
		v.register_part(p)
	for i in FACETS:
		v.register_part("Facet%d" % i)
	for i in MARBLES:
		v.register_part("Marble%d" % i)
	# The cannon swings its muzzle right and cants, its left flank (the window) toward the eye.
	v.track("Root", d, [[0.12, Vector3(-0.05, 0.04, 0.0), Vector3(2, -34, 12)], [0.76, Vector3(-0.05, 0.045, 0.0), Vector3(4, -36, 14)],
		[0.9, Vector3(-0.02, 0.02, 0.0), Vector3(1, -10, 4)], [1.0, Vector3.ZERO, Vector3.ZERO]])
	v.glow_ramp(0.04, 0.14, d, 1.0, 0.25)
	for i in FACETS:
		v.hide_part(0.06, d, "Facet%d" % i)
	# The tube unscrews forward, waits, and screws home.
	v.track("Tube", d, ReloadKeys.spin(0.1, 0.32, Vector3(0, 0, 1), 720.0, Vector3.ZERO, TUBE_OUT, 1.0), Tween.TRANS_LINEAR)
	v.track("Tube", d, ReloadKeys.spin(0.66, 0.8, Vector3(0, 0, 1), -720.0, TUBE_OUT, Vector3.ZERO, -0.6), Tween.TRANS_LINEAR)
	v.at(0.1, d, func(): Sfx.play(&"kd_unscrew", -6.0))
	v.at(0.66, d, func(): Sfx.play(&"kd_unscrew", -6.0, 1.12))
	v.at(0.8, d, _seated.bind(v))
	# The spent drum pops out and tumbles away; the fresh one prints in and slides home.
	v.track("Cell", d, [[0.3, Vector3.ZERO, Vector3.ZERO, 1.0, "hold"], [0.36, Vector3(-0.05, 0.01, 0.0), Vector3(0, 0, 20)],
		[0.5, DRUM_OUT, Vector3(-120, 40, 160), 0.8]], Tween.TRANS_QUAD, Tween.EASE_IN)
	v.burst(0.31, d, "EjectPoint", "sparks")
	v.hide_part(0.5, d, "Cell")
	v.track("CellHolo", d, [[0.42, HOLO_AT, Vector3(0, 0, -40), 1.0, "hold"], [0.54, HOLO_AT + Vector3(0, 0.006, 0), Vector3(0, 0, -20)],
		[0.62, Vector3.ZERO, Vector3.ZERO]], Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)
	v.holo_build("CellHolo", 0.42, 0.56, d)
	v.at(0.6, d, _load_marbles.bind(v))
	v.solidify("CellHolo", "Cell", 0.63, d)
	# The jewels light one by one round the tube.
	for i in FACETS:
		v.at(FACET_START + FACET_STEP * i, d, _light.bind(v, i))
	v.glow_ramp(0.95, 1.0, d, 2.2, 1.0)
	# The left hand lets go while the drum is out, then wraps the grip again.
	var rig := HandRig.of(v.model)
	v.track("ArmL", d, [[0.12, Vector3(-0.05, -0.05, 0.03), Vector3(0, 0, -10)], [0.3, Vector3(-0.1, -0.09, 0.06), Vector3(-6, 0, -16)],
		[0.72, Vector3(-0.1, -0.09, 0.06), Vector3(-6, 0, -16)], [0.86, Vector3(-0.03, -0.03, 0.02), Vector3(0, 0, -4)], [0.95, Vector3.ZERO, Vector3.ZERO]])
	if rig:
		v.at(0.1, d, rig.set_pose.bind(&"L", HandRig.Pose.OPEN, 0.12))
		v.at(0.32, d, rig.set_pose.bind(&"L", HandRig.Pose.RELAXED, 0.12))
		v.at(0.86, d, rig.set_pose.bind(&"L", HandRig.Pose.GRIP, 0.1))


## Every marble of the fresh drum shows (the view hid the spent ones).
func _load_marbles(v: WeaponView) -> void:
	for i in MARBLES:
		var m := v.part("Marble%d" % i)
		if m:
			m.visible = true


## The tube seats on its collar with a small jolt.
func _seated(v: WeaponView) -> void:
	var p := v.owner as Player
	if p:
		p.add_shake(0.02)


## Jewel `i` lights with a tink and a pinch of its colour.
func _light(v: WeaponView, i: int) -> void:
	var f := v.part("Facet%d" % i)
	if f:
		f.visible = true
	Sfx.play(&"kd_glint", -8.0, 1.0 + 0.09 * i)
	if f and v.model:
		v.spark_burst(v.model.global_transform.affine_inverse() * f.global_position, Vector3(0, 1, 0), [SPECTRUM[(i + 3) % FACETS], Color.WHITE], 3, 0.4, 0.22, 0.004)
