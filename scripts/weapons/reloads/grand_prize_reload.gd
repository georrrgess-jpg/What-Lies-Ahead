extends RefCounted
## Grand Prize "mag dump and slap": the hand cannon cants over and tips up,
## the left hand lets go and drops away, the thumb hits the release and the
## heavy gold-based magazine (Mag) slides out of the grip and tumbles away. A
## hologram magazine (CellHolo) prints in under the grip on the left palm,
## which drives it up into the well with a slap; it solidifies with a flare.
## If the gun ran dry its slide is locked back, and the left hand comes up
## over the top and drops it: the slide slams home and the gun bucks. Then
## the left hand wraps the grip again. The release, the drop, the hologram
## and the seat are in the reload sound (gp_reload, timed for
## WeaponData.reload_time); the slide's slam (gp_slide) plays only after an
## empty magazine.

## The slide locked back (as the view holds it on an empty magazine), model space.
const SLIDE_BACK := Vector3(0.0, 0.0, 0.05)
## Down the grip (it leans 15 degrees), model space.
const GRIP_DOWN := Vector3(0.0, -0.966, 0.259)
## Where the hologram magazine prints in under the well.
const HOLO_AT := Vector3(0.0, -0.2, 0.054)
const GOLD := [Color(1.0, 0.86, 0.4), Color(1.0, 0.97, 0.86), Color(1.0, 0.7, 0.2)]


func play(v: WeaponView, d: float) -> void:
	for p in ["Slide", "Mag", "CellHolo", "ArmL", "Ribbon"]:
		v.register_part(p)
	var empty := false
	if v.player and v.player.weapons:
		empty = v.player.weapons.magazine() <= 0
	_gun(v, d, empty)
	_magazine(v, d)
	_hand(v, d, empty)
	if empty:
		v.track("Slide", d, [[0.0, SLIDE_BACK, Vector3.ZERO, 1.0, "hold"], [0.8, SLIDE_BACK, Vector3.ZERO],
			[0.83, Vector3.ZERO, Vector3.ZERO]], Tween.TRANS_QUAD, Tween.EASE_IN)
		v.at(0.83, d, _slam.bind(v))


## Canted over to the right and tipped up to show the well; back level for the
## slide drop, a buck as it slams, then home.
func _gun(v: WeaponView, d: float, empty: bool) -> void:
	var keys: Array = [[0.1, Vector3(0.0, 0.03, 0.0), Vector3(14, 8, -28)], [0.62, Vector3(0.0, 0.034, 0.0), Vector3(16, 8, -30)],
		[0.7, Vector3(0.0, 0.05, 0.0), Vector3(20, 8, -30)], [0.76, Vector3(0.0, 0.03, 0.0), Vector3(12, 6, -22)]]
	if empty:
		keys += [[0.81, Vector3(0.0, 0.02, 0.0), Vector3(6, 4, -10)], [0.86, Vector3(0.0, 0.03, 0.02), Vector3(12, 2, -4)]]
	keys += [[0.94, Vector3(0.0, -0.004, 0.0), Vector3(-2, 0, 1)], [1.0, Vector3.ZERO, Vector3.ZERO]]
	v.track("Root", d, keys)
	v.glow_ramp(0.06, 0.18, d, 1.0, 0.3)


## Out of the well and away, then the hologram one in, slapped home.
func _magazine(v: WeaponView, d: float) -> void:
	v.track("Mag", d, [[0.1, Vector3.ZERO, Vector3.ZERO], [0.17, GRIP_DOWN * 0.07, Vector3.ZERO],
		[0.34, GRIP_DOWN * 0.42 + Vector3(0.05, 0.0, 0.1), Vector3(-160, 20, 70), 0.8]], Tween.TRANS_QUAD, Tween.EASE_IN)
	v.hide_part(0.34, d, "Mag")
	v.track("CellHolo", d, [[0.38, HOLO_AT, Vector3(0, 0, 8), 1.0, "hold"], [0.6, HOLO_AT + Vector3(0.0, 0.03, -0.008), Vector3(0, 0, 4)],
		[0.66, GRIP_DOWN * 0.03, Vector3.ZERO], [0.7, Vector3.ZERO, Vector3.ZERO]], Tween.TRANS_CUBIC, Tween.EASE_OUT)
	v.holo_build("CellHolo", 0.38, 0.6, d)
	v.solidify("CellHolo", "Mag", 0.7, d)
	v.at(0.7, d, _seated.bind(v))
	v.glow_ramp(0.7, 0.82, d, 2.4, 1.0)


## The left hand: off the grip and down, under the well with the hologram on
## its palm, the slap up, over the top to drop a locked slide, back on the grip.
func _hand(v: WeaponView, d: float, empty: bool) -> void:
	var rig := HandRig.of(v.model)
	var keys: Array = [[0.08, Vector3(-0.03, -0.04, 0.03), Vector3(0, 0, -6)], [0.22, Vector3(-0.1, -0.26, 0.12), Vector3(-10, 0, -14)],
		[0.38, Vector3(-0.02, -0.22, 0.09), Vector3(-6, 0, -6)], [0.6, Vector3(0.0, -0.19, 0.08), Vector3(-4, 0, -4)],
		[0.7, Vector3(0.0, -0.1, 0.05), Vector3(0, 0, 0)]]
	if empty:
		# Up the left side and over the slide (the hand rides above the gun), a pull and the release.
		keys += [[0.76, Vector3(-0.06, 0.08, 0.06), Vector3(-30, 0, -40)], [0.8, Vector3(-0.03, 0.12, 0.05), Vector3(-36, 0, -60)],
			[0.84, Vector3(-0.05, 0.11, 0.09), Vector3(-30, 0, -56)], [0.92, Vector3(-0.02, -0.02, 0.02), Vector3(0, 0, -6)]]
	else:
		keys += [[0.8, Vector3(-0.03, -0.06, 0.03), Vector3(0, 0, -6)]]
	keys += [[0.96, Vector3.ZERO, Vector3.ZERO]]
	v.track("ArmL", d, keys)
	if rig:
		v.at(0.06, d, rig.set_pose.bind(&"L", HandRig.Pose.OPEN, 0.12))
		v.at(0.38, d, rig.set_pose.bind(&"L", HandRig.Pose.RELAXED, 0.1))
		v.at(0.68, d, rig.set_pose.bind(&"L", HandRig.Pose.OPEN, 0.05))
		if empty:
			v.at(0.76, d, rig.set_pose.bind(&"L", HandRig.Pose.PINCH, 0.08))
			v.at(0.83, d, rig.set_pose.bind(&"L", HandRig.Pose.OPEN, 0.06))
		v.at(0.9, d, rig.set_pose.bind(&"L", HandRig.Pose.GRIP, 0.12))


func _seated(v: WeaponView) -> void:
	var p := v.owner as Player
	if p:
		p.add_shake(0.025)


## The slide drops home: a heavy clack, a buck and a glint of gold off the port.
func _slam(v: WeaponView) -> void:
	Sfx.play(&"gp_slide", -3.0)
	var p := v.owner as Player
	if p:
		p.add_shake(0.04)
	var port := v.model.find_child("EjectPoint", true, false) as Node3D
	if port:
		v.spark_burst(v.model.global_transform.affine_inverse() * port.global_position, Vector3(0.4, 1, 0), GOLD, 6, 0.6, 0.25, 0.005)
