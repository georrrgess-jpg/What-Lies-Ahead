extends RefCounted
## Cold Reading "the shuffle": the pistol comes up and cants, its top toward
## the eye, and the lid (Lid) flips up on its front hinge. What is left of the
## old deck goes up in a flutter of embers and the follower (Cell) sinks. The
## left hand lets go of the grip and comes up beside the chamber, palm up, and
## a new deck of hologram cards (Riffle0..8Holo) prints in on it. The deck
## lifts off the palm and parts into two fanned packets that lean together
## over the open chamber, and the cards fall from them by turns into one pile
## while the hand conjures under them, fingers spread: the riffle. The hand
## squares the pile with two taps of the palm against its edge and presses it
## home, where it turns solid; the lid drops shut and the hand wraps the grip
## again. The crystal ball is clouded all the while and
## clears on the new deck's first sign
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
const LID_DOWN := Vector2(0.83, 0.87)
## When the old deck burns off and how long the follower takes to sink.
const BURN := 0.1
const SINK := 0.16
## The new deck prints in the hand, parts into its two packets, riffles down
## (each card takes FALL), is tapped square twice and goes home.
const PRINT := Vector2(0.15, 0.27)
const BRIDGE := Vector2(0.28, 0.36)
const RIFFLE := Vector2(0.36, 0.6)
const FALL := 0.06
const TAPS: Array[float] = [0.647, 0.7]
const TAP_SHARE := 0.026
const TAP_LIFT := 0.012
const TAP_PUSH := 0.012
const HOME := Vector2(0.725, 0.795)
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
## The left hand's poses: where its palm is (model space), which way its
## fingers point and which way its palm faces. Each keeps the forearm running
## back to the elbow, low on the left. Carrying the deck beside the chamber,
## palm up and tipped toward the eye; lower, conjuring under the riffle;
## against the pile's left edge to square it; and clear of the lid as it drops.
const HAND_CARRY := [Vector3(-0.128, 0.09, 0.015), Vector3(0.75, -0.39, -0.53), Vector3(0.59, 0.76, 0.27)]
const HAND_HOVER := [Vector3(-0.153, 0.073, 0.033), Vector3(0.78, -0.37, -0.5), Vector3(0.54, 0.81, 0.24)]
const HAND_SQUARE := [Vector3(-0.05, 0.112, -0.004), Vector3(0.52, -0.35, -0.78), Vector3(0.83, 0.0, 0.55)]
const HAND_CLEAR := [Vector3(-0.095, 0.07, 0.03), Vector3(0.4, -0.3, -0.87), Vector3(0.9, 0.1, 0.42)]
## How far the hand follows the pile down as it goes home.
const HAND_PRESS := Vector3(0.0, -0.03, 0.0)
## When the hand leaves the grip, has the deck up, is clear of the lid, and
## starts and ends its way back to the grip.
const HAND_OFF := 0.07
const HAND_UP := 0.24
const HAND_OUT := 0.835
const HAND_BACK := Vector2(0.87, 0.97)

var _holo: Array[Node3D] = []
var _rest: Array[Transform3D] = []
var _mat: ShaderMaterial
var _palm: Node3D
var _palm_rest := Transform3D.IDENTITY
var _hand_keys: Array = []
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
	_key_hand(v)
	v.drive(d, _pose.bind(v))
	v.at(HOME.y, d, _seat.bind(v))
	v.glow_ramp(HOME.y, HOME.y + 0.14, d, 3.0, 1.0)
	v.at(LID_DOWN.y, d, _shut.bind(v))
	if rig:
		v.at(HAND_OFF, d, rig.set_pose.bind(&"L", HandRig.Pose.OPEN, 0.12))
		v.at(0.17, d, rig.set_pose.bind(&"L", HandRig.Pose.RELAXED, 0.12))
		v.at(BRIDGE.x, d, rig.set_pose.bind(&"L", HandRig.Pose.SPREAD, 0.12))
		v.at(RIFFLE.y, d, rig.set_pose.bind(&"L", HandRig.Pose.OPEN, 0.1))
		v.at(HAND_BACK.x + 0.02, d, rig.set_pose.bind(&"L", HandRig.Pose.GRIP, 0.1))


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


## `node`'s transform in the model's space, whatever the model's own place.
func _in_model(v: WeaponView, node: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n := node
	while n and n != v.model:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t


## The palm's frame for a hand whose fingers point along `fingers` and whose
## palm faces `face`: its columns are the palm's face, the thumb's side and
## the heel of the hand.
func _palm_basis(fingers: Vector3, face: Vector3) -> Basis:
	var f := fingers.normalized()
	var n := (face - f * face.dot(f)).normalized()
	return Basis(n, n.cross(f), -f)


## ArmL's transform for `pose` ([palm, fingers, face] in model space), the
## palm moved a further `shift`.
func _hand_at(v: WeaponView, pose: Array, shift := Vector3.ZERO) -> Transform3D:
	var rest := v.rest_transform("ArmL")
	var turn := _palm_basis(pose[1], pose[2]) * _palm_basis(-_palm_rest.basis.z, -_palm_rest.basis.y).inverse()
	return Transform3D(turn * rest.basis, (pose[0] as Vector3) + shift + turn * (rest.origin - _palm_rest.origin))


## The left hand's moves: [share of the reload, ArmL's transform], in order.
func _key_hand(v: WeaponView) -> void:
	var arm := v.part("ArmL")
	_hand_keys.clear()
	if arm == null or _palm == null:
		return
	var rest := v.rest_transform("ArmL")
	# Where the palm is with the hand on the grip, whatever the arm is doing now.
	_palm_rest = rest * (_in_model(v, arm).affine_inverse() * _in_model(v, _palm))
	var carry := _hand_at(v, HAND_CARRY)
	var hover := _hand_at(v, HAND_HOVER)
	var push := _palm_basis(HAND_SQUARE[1], HAND_SQUARE[2]).x * TAP_PUSH
	_hand_keys = [[HAND_OFF, rest], [HAND_UP, carry], [BRIDGE.x, carry], [RIFFLE.x + 0.04, hover], [RIFFLE.y - 0.04, hover]]
	for t in TAPS:
		_hand_keys.append([t - TAP_SHARE, _hand_at(v, HAND_SQUARE)])
		_hand_keys.append([t, _hand_at(v, HAND_SQUARE, push)])
	_hand_keys.append([HOME.x, _hand_at(v, HAND_SQUARE, push * 0.5)])
	_hand_keys.append([HOME.y, _hand_at(v, HAND_SQUARE, push * 0.5 + HAND_PRESS)])
	_hand_keys.append([HAND_OUT, _hand_at(v, HAND_CLEAR)])
	_hand_keys.append([HAND_BACK.x, _hand_at(v, HAND_CLEAR)])
	_hand_keys.append([HAND_BACK.y, rest])


## Every frame of the reload: the hand moves, the follower sinks and the
## hologram cards go from the palm to their packets, down into the pile and home.
func _pose(k: float, v: WeaponView) -> void:
	_pose_hand(k, v)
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


## The left hand between its keys (eased, turning the short way).
func _pose_hand(k: float, v: WeaponView) -> void:
	var arm := v.part("ArmL")
	if arm == null or _hand_keys.is_empty():
		return
	var pose: Transform3D = _hand_keys[0][1]
	for i in range(1, _hand_keys.size()):
		var t0: float = _hand_keys[i - 1][0]
		var t1: float = _hand_keys[i][0]
		if k <= t0:
			break
		pose = (_hand_keys[i - 1][1] as Transform3D).interpolate_with(_hand_keys[i][1], smoothstep(t0, t1, k))
	arm.transform = pose


## Where the deck lies on the left palm (model space): its face along the
## palm's, its length along the fingers. Over the chamber if there is no hand.
func _tray(v: WeaponView) -> Transform3D:
	if _palm == null:
		return Transform3D(Basis.IDENTITY, _rest[0].origin + Vector3(0.0, PACKET.y, 0.0))
	var palm := _in_model(v, _palm)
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
