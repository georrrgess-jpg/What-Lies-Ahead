extends RefCounted
## Grand Prize "mag dump and slap": the hand cannon comes up, cants over and
## tips its butt toward the player, the left hand lets go, the thumb hits the
## release and the heavy gold-based magazine (Mag) slides out of the grip and
## tumbles away. A hologram magazine (CellHolo) prints in on the left palm
## beside the grip; the palm swings it under the well and drives it home with
## a slap, and it solidifies with a flare. If the gun ran dry its slide is
## locked back: the thumb drops it, the slide slams home and the gun bucks.
## Then the left hand wraps the grip again. The release, the drop, the hologram
## and the seat are in the reload sound (gp_reload, timed for
## WeaponData.reload_time); the slide's slam (gp_slide) plays only after an
## empty magazine.

## The slide locked back (as the view holds it on an empty magazine), model space.
const SLIDE_BACK := Vector3(0.0, 0.0, 0.05)
## Down the grip (it leans 15 degrees), model space.
const GRIP_DOWN := Vector3(0.0, -0.966, 0.259)
## Where the hologram magazine prints in: beside the grip on the left palm,
## where the canted gun shows it to the player.
const HOLO_AT := Vector3(-0.1, -0.04, 0.05)
## Just under the well, before the slap.
const UNDER := Vector3(0.0, -0.11, 0.01)
const GOLD := [Color(1.0, 0.86, 0.4), Color(1.0, 0.97, 0.86), Color(1.0, 0.7, 0.2)]


func play(v: WeaponView, d: float) -> void:
	for p in ["Slide", "Mag", "CellHolo", "ArmL", "Ribbon"]:
		v.register_part(p)
	var empty := false
	if v.player and v.player.weapons:
		empty = v.player.weapons.magazine() <= 0
	_gun(v, d, empty)
	_magazine(v, d)
	_hand(v, d)
	if empty:
		v.track("Slide", d, [[0.0, SLIDE_BACK, Vector3.ZERO, 1.0, "hold"], [0.81, SLIDE_BACK, Vector3.ZERO],
			[0.83, Vector3.ZERO, Vector3.ZERO]], Tween.TRANS_QUAD, Tween.EASE_IN)
		v.at(0.83, d, _slam.bind(v))


## Up, canted over to the right and tipped back so the well faces the player;
## a jolt as the magazine is slapped home, a buck as an empty gun's slide
## slams, then home.
func _gun(v: WeaponView, d: float, empty: bool) -> void:
	var keys: Array = [[0.12, Vector3(-0.04, 0.07, 0.02), Vector3(22, 10, -32)], [0.64, Vector3(-0.04, 0.075, 0.02), Vector3(24, 10, -34)],
		[0.7, Vector3(-0.04, 0.095, 0.02), Vector3(28, 10, -34)], [0.77, Vector3(-0.03, 0.07, 0.02), Vector3(18, 8, -24)]]
	if empty:
		keys += [[0.82, Vector3(-0.01, 0.045, 0.01), Vector3(8, 4, -10)], [0.86, Vector3(0.0, 0.06, 0.03), Vector3(16, 2, -4)]]
	keys += [[0.94, Vector3(0.0, -0.004, 0.0), Vector3(-2, 0, 1)], [1.0, Vector3.ZERO, Vector3.ZERO]]
	v.track("Root", d, keys)
	v.glow_ramp(0.06, 0.18, d, 1.0, 0.3)


## Out of the well and away; the hologram one prints in beside the grip,
## swings under the well and is slapped home.
func _magazine(v: WeaponView, d: float) -> void:
	v.track("Mag", d, [[0.12, Vector3.ZERO, Vector3.ZERO], [0.19, GRIP_DOWN * 0.07, Vector3.ZERO],
		[0.36, GRIP_DOWN * 0.42 + Vector3(0.05, 0.0, 0.1), Vector3(-160, 20, 70), 0.8]], Tween.TRANS_QUAD, Tween.EASE_IN)
	v.hide_part(0.36, d, "Mag")
	v.track("CellHolo", d, [[0.38, HOLO_AT, Vector3(0, 0, 24), 1.0, "hold"], [0.56, HOLO_AT + Vector3(0.0, 0.015, 0.0), Vector3(0, 0, 18)],
		[0.64, UNDER, Vector3(0, 0, 4)], [0.7, Vector3.ZERO, Vector3.ZERO]], Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)
	v.holo_build("CellHolo", 0.38, 0.56, d)
	v.solidify("CellHolo", "Mag", 0.7, d)
	v.at(0.7, d, _seated.bind(v))
	v.glow_ramp(0.7, 0.82, d, 2.4, 1.0)


## The left hand: off the grip and out to the left, the hologram printing on
## its palm, under the well, the slap up, back on the grip.
func _hand(v: WeaponView, d: float) -> void:
	var rig := HandRig.of(v.model)
	var keys: Array = [[0.1, Vector3(-0.04, -0.04, 0.03), Vector3(0, 0, -8)], [0.26, Vector3(-0.12, -0.12, 0.08), Vector3(-8, 0, -16)],
		[0.38, Vector3(-0.1, -0.1, 0.06), Vector3(-6, 0, -12)], [0.56, Vector3(-0.1, -0.085, 0.06), Vector3(-6, 0, -12)],
		[0.64, Vector3(-0.03, -0.17, 0.03), Vector3(-2, 0, -4)], [0.7, Vector3(-0.01, -0.08, 0.02), Vector3.ZERO],
		[0.8, Vector3(-0.03, -0.05, 0.03), Vector3(0, 0, -6)], [0.94, Vector3.ZERO, Vector3.ZERO]]
	v.track("ArmL", d, keys)
	if rig:
		v.at(0.08, d, rig.set_pose.bind(&"L", HandRig.Pose.OPEN, 0.12))
		v.at(0.36, d, rig.set_pose.bind(&"L", HandRig.Pose.RELAXED, 0.1))
		v.at(0.66, d, rig.set_pose.bind(&"L", HandRig.Pose.OPEN, 0.05))
		v.at(0.86, d, rig.set_pose.bind(&"L", HandRig.Pose.GRIP, 0.1))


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
