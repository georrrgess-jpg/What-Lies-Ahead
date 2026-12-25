extends RefCounted
## Cold Reading "the shuffle": the pistol comes up and cants, its top toward
## the eye, and the lid (Lid) flips up on its front hinge. What is left of the
## old deck goes up in a flutter of embers and the follower (Cell) sinks. The
## left hand lets go of the grip and brings up a new deck of hologram cards
## (Riffle0..8Holo), printing in on its palm. The deck parts into two fanned
## packets that lean together over the open chamber, and the cards fall from
## them by turns into one pile: the riffle. The hand pats the pile square on
## the frame, twice, and presses it home, where it turns solid; the lid drops
## shut and the hand wraps the grip again. The crystal ball is clouded all the
## while and clears on the new deck's first sign
## (scripts/weapons/views/cold_reading_view.gd). The sounds are in the reload
## sound (crd_reload, timed for WeaponData.reload_time).

const CARDS := 9
const CARD_PITCH := 0.0034
const HOLO_SHADER := preload("res://art/shaders/cold_reading_holo.gdshader")
const HOLO_COLOR := Color(0.8, 0.62, 1.0)
const EMBERS: Array[Color] = [Color(0.72, 0.52, 1.0), Color(1.0, 0.78, 0.25), Color(1.0, 0.9, 0.95)]
## The pistol's pose for the shuffle (model units, degrees).
const ROOT_OFFSET := Vector3(-0.07, 0.02, 0.0)
const ROOT_TURN := Vector3(20.0, 6.0, 24.0)
## The lid: how far it flips up (degrees about its hinge), and when it rises and shuts
## (shares of the reload, like every time below).
const LID_OPEN := -86.0
const LID_UP := Vector2(0.03, 0.11)
const LID_DOWN := Vector2(0.815, 0.855)
## When the old deck burns off and how long the follower takes to sink.
const BURN := 0.1
const SINK := 0.16
## The new deck prints in the hand, parts into its two packets, riffles down
## (each card takes FALL), is patted twice and goes home.
const PRINT := Vector2(0.15, 0.27)
const BRIDGE := Vector2(0.28, 0.36)
const RIFFLE := Vector2(0.36, 0.6)
const FALL := 0.06
const TAPS: Array[float] = [0.647, 0.7]
const TAP_SHARE := 0.026
const TAP_LIFT := 0.012
const HOME := Vector2(0.725, 0.8)
## How far over its place in the chamber the shuffled pile gathers (model units).
const PILE_LIFT := 0.045
## A packet: how far to the side and how high over the deck's place it hangs, its lean
## (degrees, the inner edge down), and the fan and splay of its cards (degrees a card).
const PACKET := Vector2(0.036, 0.085)
const PACKET_LEAN := 40.0
const PACKET_FAN := 5.0
const PACKET_SPLAY := 6.0
## The deck on the left palm: how far off the palm's face and toward the fingers it lies.
const PALM_GAP := 0.014
const PALM_REACH := 0.012
## The left hand (ArmL: offset from its place on the grip, turn in degrees): holding the
## deck up beside the chamber, drawn back while the cards fall, and flat over the pile.
const HAND_CARRY := [Vector3(-0.039, 0.236, -0.06), Vector3(0.0, 0.0, 50.0)]
const HAND_AWAY := [Vector3(-0.075, 0.2, -0.04), Vector3(0.0, 0.0, 22.0)]
const HAND_PAT := [Vector3(0.019, 0.215, -0.032), Vector3(20.0, -30.0, -30.0)]
const HAND_PRESS := Vector3(0.0, -0.03, 0.0)

var _holo: Array[Node3D] = []
var _rest: Array[Transform3D] = []
var _mat: ShaderMaterial
var _palm: Node3D
var _raised := 0.0


func play(v: WeaponView, d: float) -> void:
	for part in ["Lid", "ArmL"]:
		v.register_part(part)
	_mat = ShaderMaterial.new()
	_mat.shader = HOLO_SHADER
	_mat.set_shader_parameter("holo_color", HOLO_COLOR)
	var loaded := _loaded(v)
	_raised = (CARDS - loaded) * CARD_PITCH
	for i in CARDS:
		v.register_part("Card%d" % i)
		v.register_part("Riffle%dHolo" % i)
		var holo := v.part("Riffle%dHolo" % i)
		_holo.append(holo)
		_rest.append(v.rest_transform("Riffle%dHolo" % i) if holo else Transform3D.IDENTITY)
		if holo is MeshInstance3D:
			(holo as MeshInstance3D).material_override = _mat
		# The deck as it was left: the cards already dealt are gone, the rest stand raised.
		var card := v.part("Card%d" % i)
		if card:
			card.visible = i >= CARDS - loaded
			card.transform = v.rest_transform("Card%d" % i).translated(Vector3(0.0, _raised, 0.0))
	var rig := HandRig.of(v.model)
	_palm = rig.palm_point(&"L") if rig else null
	v.track("Root", d, [[0.11, ROOT_OFFSET, ROOT_TURN], [0.8, ROOT_OFFSET + Vector3(0.0, 0.005, 0.0), ROOT_TURN + Vector3(2.0, 0.0, 2.0)],
		[0.9, ROOT_OFFSET * 0.3, ROOT_TURN * 0.3], [1.0, Vector3.ZERO, Vector3.ZERO]])
	v.track("Lid", d, [[LID_UP.x, Vector3.ZERO, Vector3.ZERO], [LID_UP.y, Vector3.ZERO, Vector3(LID_OPEN, 0, 0)]], Tween.TRANS_CUBIC, Tween.EASE_OUT)
	v.track("Lid", d, [[LID_DOWN.x, Vector3.ZERO, Vector3(LID_OPEN, 0, 0), 1.0, "hold"], [LID_DOWN.y, Vector3.ZERO, Vector3.ZERO]], Tween.TRANS_QUAD, Tween.EASE_IN)
	v.at(BURN, d, _burn.bind(v, loaded))
	v.glow_ramp(BURN, BURN + 0.08, d, 1.0, 0.3)
	v.drive(d, _pose.bind(v))
	v.at(HOME.y, d, _seat.bind(v))
	v.glow_ramp(HOME.y, HOME.y + 0.14, d, 3.0, 1.0)
	v.at(LID_DOWN.y, d, _shut.bind(v))
	# The left hand: up with the deck, back while the cards fall, flat over the pile
	# for the two pats and the push home, then round the grip again.
	var pat: Vector3 = HAND_PAT[0]
	var keys := [[0.07, Vector3.ZERO, Vector3.ZERO], [0.25, HAND_CARRY[0], HAND_CARRY[1]], [BRIDGE.x, HAND_CARRY[0], HAND_CARRY[1]],
		[RIFFLE.x + 0.04, HAND_AWAY[0], HAND_AWAY[1]], [RIFFLE.y - 0.05, HAND_AWAY[0], HAND_AWAY[1]]]
	for t in TAPS:
		keys.append([t - TAP_SHARE, pat + Vector3(0.0, TAP_LIFT, 0.0), HAND_PAT[1]])
		keys.append([t, pat, HAND_PAT[1]])
	keys.append([HOME.x, pat, HAND_PAT[1]])
	keys.append([HOME.y, pat + HAND_PRESS, HAND_PAT[1]])
	keys.append([0.86, pat + Vector3(-0.04, 0.0, 0.02), HAND_PAT[1] * 0.6])
	keys.append([0.96, Vector3.ZERO, Vector3.ZERO])
	v.track("ArmL", d, keys)
	if rig:
		v.at(0.07, d, rig.set_pose.bind(&"L", HandRig.Pose.OPEN, 0.12))
		v.at(0.17, d, rig.set_pose.bind(&"L", HandRig.Pose.RELAXED, 0.12))
		v.at(BRIDGE.x, d, rig.set_pose.bind(&"L", HandRig.Pose.SPREAD, 0.12))
		v.at(RIFFLE.y, d, rig.set_pose.bind(&"L", HandRig.Pose.OPEN, 0.1))
		v.at(0.87, d, rig.set_pose.bind(&"L", HandRig.Pose.GRIP, 0.1))


## How many cards are in the weapon as the reload starts (a full deck in a menu).
func _loaded(v: WeaponView) -> int:
	var p := v.player
	if p == null or p.weapons == null or p.weapons.current != v.data:
		return CARDS
	return clampi(p.weapons.magazine(), 0, CARDS)


## The old deck goes up in embers.
func _burn(v: WeaponView, loaded: int) -> void:
	for i in CARDS:
		var card := v.part("Card%d" % i)
		if card:
			card.visible = false
	var from := v.model.find_child("EjectPoint", true, false) as Node3D
	if from == null:
		return
	var amount := 5 + 2 * loaded
	if Settings.reduce_motion():
		amount = 4
	v.spark_burst(from.position - Vector3(0.0, 0.02, 0.0), Vector3(-0.15, 1.0, 0.2), EMBERS, amount, 0.45, 0.6, 0.005)


## Every frame of the reload: the follower sinks and the hologram cards go
## from the hand to their packets, down into the pile and home.
func _pose(k: float, v: WeaponView) -> void:
	var follower := v.part("Cell")
	if follower:
		var sunk := smoothstep(BURN, BURN + SINK, k)
		follower.transform = v.rest_transform("Cell").translated(Vector3(0.0, _raised * (1.0 - sunk), 0.0))
	var shown := k >= PRINT.x and k < HOME.y
	_mat.set_shader_parameter("materialize", smoothstep(PRINT.x, PRINT.y, k))
	_mat.set_shader_parameter("intensity", 1.0 + smoothstep(HOME.x, HOME.y, k))
	var tray := _tray(v)
	var bridge := smoothstep(BRIDGE.x, BRIDGE.y, k)
	var lift := PILE_LIFT * (1.0 - smoothstep(HOME.x, HOME.y, k))
	for t in TAPS:
		lift += TAP_LIFT * sin(clampf(1.0 - absf(k - (t - TAP_SHARE)) / TAP_SHARE, 0.0, 1.0) * PI * 0.5)
	for i in CARDS:
		var holo := _holo[i]
		if holo == null:
			continue
		holo.visible = shown
		if not shown:
			continue
		var side := -1.0 if i % 2 == 0 else 1.0
		var up := floorf((CARDS - 1 - i) * 0.5)
		var held := Transform3D(tray.basis, tray.origin + tray.basis.y * CARD_PITCH * (CARDS - 1 - i))
		var lean := Basis(Vector3.BACK, deg_to_rad(side * (PACKET_LEAN + PACKET_FAN * up))) * Basis(Vector3.UP, deg_to_rad(side * PACKET_SPLAY * (up - 1.5)))
		var packet := Transform3D(lean, Vector3(side * PACKET.x, _rest[0].origin.y + PACKET.y, _rest[i].origin.z) + lean.y * CARD_PITCH * 1.5 * up)
		var pile := Transform3D(Basis.IDENTITY, _rest[i].origin + Vector3(0.0, lift, 0.0))
		var start := RIFFLE.x + (RIFFLE.y - RIFFLE.x - FALL) * (CARDS - 1 - i) / (CARDS - 1.0)
		var fall := clampf((k - start) / FALL, 0.0, 1.0)
		holo.transform = held.interpolate_with(packet, bridge).interpolate_with(pile, fall * fall)


## Where the deck lies on the left palm (model space): its face along the
## palm's, its length along the fingers. Over the chamber if there is no hand.
func _tray(v: WeaponView) -> Transform3D:
	if _palm == null or not _palm.is_inside_tree():
		return Transform3D(Basis.IDENTITY, _rest[0].origin + Vector3(0.0, PACKET.y, 0.0))
	var palm := v.model.global_transform.affine_inverse() * _palm.global_transform
	var face := -palm.basis.y.normalized()
	var fingers := -palm.basis.z.normalized()
	var across := fingers.cross(face).normalized()
	return Transform3D(Basis(across, face, -fingers), palm.origin + face * PALM_GAP + fingers * PALM_REACH)


## The new deck is home: the holograms turn into the cards.
func _seat(v: WeaponView) -> void:
	for i in CARDS:
		if _holo[i]:
			_holo[i].visible = false
		var card := v.part("Card%d" % i)
		if card:
			card.transform = v.rest_transform("Card%d" % i)
			card.visible = true


## The lid lands on its velvet with a small jolt.
func _shut(v: WeaponView) -> void:
	var p := v.owner as Player
	if p:
		p.add_shake(0.015)
