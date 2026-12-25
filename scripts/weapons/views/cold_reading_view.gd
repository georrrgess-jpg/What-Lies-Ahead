extends RefCounted
## Cold Reading viewmodel motion (WeaponData.view_script).
##
## The crystal ball: the model's own ball (Ball) is for menus; in first person
## this draws it with the fortune-teller's orb shader, seen through to its far
## wall so a sign can float inside it. The mist turns slowly and churns after
## a shot; when the next card is fated it takes the sign's colour and the sign
## (a medallion of the fortune card shader) rises in the middle of the glass.
## It clouds over while the deck is shuffled and clears on the first sign.
## The brass eye on the back of the shoe (IrisLidU/IrisLidD over IrisEye)
## opens for a fated card and takes its colour. The ball hums, a tone higher
## while a fated card is next.
##
## The deck: Card0..8 stand in the chamber, Card0 on top. Each shot slides
## the top card forward into the shoe, and the follower (Cell) lifts the rest
## a card's pitch, so the window in the flank shows the deck thinning. The
## trigger pulls, the tassel swings, the candles' flames waver.
##
## Inspect, a three-card reading: the left hand lets go and fans three cards,
## backs out, turns them over one by one, and the ball gives its verdict in a
## line over the glass. Rarely (JESTER_CHANCE) all three are The Jester: his
## grin fills the ball and the cards scatter in confetti.

const CARDS := 9
## The deck's pitch (model units), how far the top card slides into the shoe,
## how long that takes and how long the rest take to rise (seconds).
const CARD_PITCH := 0.0034
const CARD_SLIDE := 0.07
const DEAL_TIME := 0.08
const RISE_TIME := 0.12
## The ball in the model's space (art/blender/build_weapons_cold_reading.py),
## the sign's size in it and the Jester's.
const BALL := Vector3(0.0, 0.0505, 0.121)
const BALL_RADIUS := 0.025
const SIGN_RADIUS := 0.0155
const JESTER_RADIUS := 0.021
const ORB_SHADER := preload("res://art/shaders/aura_fortune_orb.gdshader")
const CARD_SHADER := preload("res://art/shaders/aura_fortune_card.gdshader")
const JESTER_SHADER := preload("res://art/shaders/cold_reading_jester.gdshader")
## The mist at rest (the orb shader's own violet and teal), clouded over, and
## round each sign (plain, Sun, Moon, Star): deep colours, so the sign's dark
## medallion and the glass both keep their shape.
const MIST_A := Color(0.62, 0.25, 1.0)
const MIST_B := Color(0.2, 0.95, 1.0)
const CLOUD := Color(0.78, 0.78, 0.9)
const SIGN_MIST_A: Array[Color] = [Color(0.62, 0.25, 1.0), Color(1.0, 0.42, 0.06), Color(0.2, 0.34, 1.0), Color(0.6, 0.52, 1.0)]
const SIGN_MIST_B: Array[Color] = [Color(0.2, 0.95, 1.0), Color(1.0, 0.82, 0.3), Color(0.62, 0.84, 1.0), Color(1.0, 1.0, 1.0)]
## Mist turn rates (rad/s): at rest, added by a shot, added while clouded.
const TURN_IDLE := 0.5
const TURN_SHOT := 3.2
const TURN_CLOUD := 2.4
## How far each lid of the eye turns back when it opens (degrees), the eye at
## rest and how brightly it shines (low enough that the sign's colour survives).
const IRIS_OPEN := 64.0
const IRIS_IDLE := Color(0.38, 0.94, 1.0)
const IRIS_ENERGY := 1.1
const TRIGGER_TIME := 0.12
## The hum (dB) and how much higher it sits while a fated card is next (a whole tone).
const HUM_SOUND := &"crd_hum"
const HUM_DB := 0.0
const HUM_FATED := 1.122
## The reading: its length (s), the poses (see WeaponInspect.POSES: the weapon
## to the right, its top and the ball toward the eye) and its beats (shares of the length).
const INSPECT_LENGTH := 4.6
const INSPECT_POSES := [
	[0.0, Vector3(0.14, -0.14, -0.62), Vector3(2.0, 24.0, -6.0)],
	[0.16, Vector3(0.15, -0.1, -0.56), Vector3(20.0, 6.0, 6.0)],
	[0.5, Vector3(0.15, -0.095, -0.55), Vector3(24.0, 2.0, 8.0)],
	[0.84, Vector3(0.15, -0.1, -0.56), Vector3(20.0, 6.0, 6.0)],
	[1.0, Vector3(0.14, -0.15, -0.62), Vector3(6.0, 4.0, 0.0)],
]
const HAND_OUT := Vector2(0.05, 0.18)
const HAND_BACK := Vector2(0.86, 0.97)
const TURNS: Array[float] = [0.27, 0.4, 0.53]
const TURN_SHARE := 0.085
const VERDICT := Vector2(0.62, 0.9)
const SCATTER := 0.66
## Where the left hand goes for the reading (model space, from its place on
## the grip) and how far it turns about its forearm (degrees), palm to the eye.
const HAND_OFFSET := Vector3(-0.115, 0.07, 0.03)
const HAND_ROLL := 62.0
## A reading card (model units), the fan's spread (degrees a card) and how far
## above the palm the fan's pivot and the cards' middles are.
const READ_CARD := Vector2(0.046, 0.0736)
const FAN := 21.0
const FAN_PIVOT := -0.012
const FAN_REACH := 0.058
const JESTER_CHANCE := 1.0 / 15.0
const JESTER_GLOW := Color(1.0, 0.45, 0.8)
const CONFETTI: Array[Color] = [Color(1.0, 0.35, 0.75), Color(0.3, 0.95, 1.0), Color(1.0, 0.85, 0.25), Color(0.6, 1.0, 0.45), Color(0.72, 0.52, 1.0)]
## The ball's verdicts: one dry line a reading.
const FORTUNES: Array[String] = [
	"You will reload soon.",
	"Beware of the big one.",
	"Lucky number: 9.",
	"Avoid crowds.",
	"A stranger wants your brains.",
	"Today is a good day to aim.",
	"Many new faces. Briefly.",
	"The stars say: left a bit.",
	"Someone is thinking of you. Hungrily.",
	"Outlook: shambling.",
]
const JESTER_FORTUNE := "The Jester laughs last."

var _time := 0.0
var _since_shot := 10.0
var _trigger: Node3D
var _tassel: Node3D
var _follower: Node3D
var _lid_up: Node3D
var _lid_down: Node3D
var _cards: Array[Node3D] = []
var _orb: MeshInstance3D
var _orb_mat: ShaderMaterial
var _medal: MeshInstance3D
var _medal_mat: ShaderMaterial
var _jester_mat: ShaderMaterial
var _iris_mat: StandardMaterial3D
var _flame_mat: StandardMaterial3D
var _flame_base := 1.0
var _hum: AudioStreamPlayer
## The sign in the ball (-1 none), how far it has risen (0-1), how much the
## mist has taken its colour and how clouded the ball is.
var _kind := -1
var _mist_kind := 0
var _rise := 0.0
var _fated := 0.0
var _cloud := 0.0
var _iris := 0.0
var _iris_speed := 0.0
## The deck: cards dealt, the lift of what is left (in cards) and the card on its way out.
var _dealt := 0
var _lift := 0.0
var _deal_clock := 10.0
var _tassel_angle := 0.0
var _tassel_speed := 0.0
## The reading.
var _reading := false
var _rare := false
var _read_cards: Array[MeshInstance3D] = []
var _turned: Array[bool] = []
var _verdict: Label3D
var _struck := false
var _scattered := false
var _jester := 0.0

static var _sign_disc: ArrayMesh
static var _jester_disc: ArrayMesh
static var _read_quad: QuadMesh


func setup(v: WeaponView) -> void:
	for part in ["Trigger", "Tassel", "Lid", "IrisLidU", "IrisLidD", "ArmL"]:
		v.register_part(part)
	_trigger = v.part("Trigger")
	_tassel = v.part("Tassel")
	_follower = v.part("Cell")
	_lid_up = v.part("IrisLidU")
	_lid_down = v.part("IrisLidD")
	for i in CARDS:
		v.register_part("Card%d" % i)
		v.register_part("Riffle%dHolo" % i)
		_cards.append(v.part("Card%d" % i))
	_build_ball(v)
	_iris_mat = _own_material(v.model.find_child("IrisEye", true, false) as MeshInstance3D, "IrisGlow")
	if _iris_mat:
		_iris_mat.emission_energy_multiplier = IRIS_ENERGY
	_flame_mat = _own_material(v.model.find_child("IronSightRear", true, false) as MeshInstance3D, "Flame")
	if _flame_mat:
		_flame_base = _flame_mat.emission_energy_multiplier
	if v.player:
		_hum = AudioStreamPlayer.new()
		var s := Sfx.stream(HUM_SOUND)
		if s is AudioStreamWAV and s.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(s.get_length() * s.mix_rate)
		_hum.stream = s
		_hum.bus = &"SFX"
		_hum.volume_db = HUM_DB + Sfx.mix_db(HUM_SOUND)
		v.model.add_child(_hum)
		if s:
			_hum.play()
	_dealt = CARDS - _loaded(v)
	_lift = _dealt


func fired(_v: WeaponView) -> void:
	_since_shot = 0.0
	_tassel_speed += 5.0


func event(_v: WeaponView, _event_name: StringName) -> void:
	pass


func update(v: WeaponView, delta: float) -> void:
	_time += delta
	_since_shot += delta
	var mode := _mode(v)
	var kind := mode.next_sign() if mode else -1
	_pose_ball(v, delta, kind, v.is_reloading())
	_pose_eye(delta, kind)
	_pose_tassel(v, delta)
	if _flame_mat and not Settings.reduce_motion():
		_flame_mat.emission_energy_multiplier = _flame_base * (1.0 + 0.1 * sin(_time * 9.1) + 0.06 * sin(_time * 15.7 + 1.3))
	if _hum:
		_hum.pitch_scale = lerpf(_hum.pitch_scale, HUM_FATED if kind > ColdReadingMode.PLAIN else 1.0, minf(1.0, delta * 6.0))
	if v.is_reloading():
		# The reload poses the deck, the lid and the hand itself.
		_dealt = 0
		_lift = 0.0
		_deal_clock = 10.0
		return
	_pose_deck(v, delta)
	if _trigger:
		var t := sin(clampf(_since_shot / TRIGGER_TIME, 0.0, 1.0) * PI)
		_trigger.transform = v.rest_transform("Trigger") * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-20.0 * t)), Vector3.ZERO)


## The held weapon's mode (null in a menu or with another weapon in hand).
func _mode(v: WeaponView) -> ColdReadingMode:
	var p := v.player
	if p == null or p.weapons == null or p.weapons.current != v.data:
		return null
	return p.weapons.mode as ColdReadingMode


func _loaded(v: WeaponView) -> int:
	var p := v.player
	if p == null or p.weapons == null or p.weapons.current != v.data:
		return CARDS
	return clampi(p.weapons.magazine(), 0, CARDS)


# --- the crystal ball ------------------------------------------------------------

## The first-person ball: the orb shader on the far wall of a sphere, with the
## sign's medallion inside it. The model's own ball is hidden.
func _build_ball(v: WeaponView) -> void:
	var own := v.model.find_child("Ball", true, false) as Node3D
	if own:
		own.visible = false
	var sphere := SphereMesh.new()
	sphere.radius = BALL_RADIUS
	sphere.height = BALL_RADIUS * 2.0
	sphere.radial_segments = 32
	sphere.rings = 16
	sphere.flip_faces = true
	_orb_mat = ShaderMaterial.new()
	_orb_mat.shader = ORB_SHADER
	_orb = MeshInstance3D.new()
	_orb.name = "BallOrb"
	_orb.mesh = sphere
	_orb.material_override = _orb_mat
	_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.model.add_child(_orb)
	_orb.position = BALL
	_medal_mat = ShaderMaterial.new()
	_medal_mat.shader = CARD_SHADER
	_medal_mat.set_shader_parameter("face", Color(0.1, 0.05, 0.24))
	_medal = MeshInstance3D.new()
	_medal.name = "BallSign"
	_medal.mesh = _disc(false)
	_medal.material_override = _medal_mat
	_medal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.model.add_child(_medal)
	_medal.position = BALL
	_medal.visible = false


## A disc facing +Z, at its full size in the ball (the sight fitting measures
## every mesh under the model, so it is never bigger than it is drawn), whose
## texture coordinates take the middle of a card (the sign and its glow, none
## of the border), or the Jester's whole face.
static func _disc(jester: bool) -> ArrayMesh:
	if _sign_disc == null:
		_sign_disc = _make_disc(Vector2.ZERO, 0.46, SIGN_RADIUS)
		_jester_disc = _make_disc(Vector2(0.0, -0.08), 0.84, JESTER_RADIUS)
	return _jester_disc if jester else _sign_disc


## `centre` and `crop` are in the card shaders' own space (two units wide, 3.2
## tall); `radius` is the disc's size in the model.
static func _make_disc(centre: Vector2, crop: float, radius: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 28
	for i in steps:
		# Clockwise from the front, so the card shader draws its face, not its back.
		for corner in [Vector2.ZERO, Vector2.from_angle((i + 1) * TAU / steps), Vector2.from_angle(i * TAU / steps)]:
			var p: Vector2 = centre + corner * crop
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(0.5 + p.x * 0.5, 0.5 - p.y / 3.2))
			st.add_vertex(Vector3(corner.x, corner.y, 0.0) * radius)
	return st.commit()


func _pose_ball(v: WeaponView, delta: float, kind: int, shuffling: bool) -> void:
	if _orb == null:
		return
	_cloud = move_toward(_cloud, 1.0 if shuffling else 0.0, delta * (4.0 if shuffling else 2.5))
	var fated := kind > ColdReadingMode.PLAIN
	if kind != _kind:
		_kind = kind
		if fated:
			_medal_mat.set_shader_parameter("symbol", ColdReadingMode.SYMBOLS[kind])
			_medal_mat.set_shader_parameter("glow", ColdReadingMode.COLORS[kind])
			_rise = minf(_rise, 0.25)
	_rise = move_toward(_rise, 1.0 if fated else 0.0, delta * (5.0 if fated else 7.0))
	_fated = move_toward(_fated, 1.0 if fated else 0.0, delta * 4.0)
	var sign_kind := kind if fated else _mist_kind
	_mist_kind = sign_kind
	var a := MIST_A.lerp(SIGN_MIST_A[sign_kind], _fated).lerp(CLOUD, 0.85 * _cloud)
	var b := MIST_B.lerp(SIGN_MIST_B[sign_kind], _fated).lerp(CLOUD.lerp(Color.WHITE, 0.4), 0.85 * _cloud)
	_orb_mat.set_shader_parameter("mist_a", a)
	_orb_mat.set_shader_parameter("mist_b", b)
	_orb_mat.set_shader_parameter("strength", 1.0 - 0.1 * _fated - 0.12 * _cloud)
	var churn := 0.0 if Settings.reduce_motion() else TURN_SHOT * exp(-4.0 * _since_shot) + TURN_CLOUD * _cloud
	_orb.rotate_y((TURN_IDLE + churn) * delta)
	if _jester > 0.0:
		return
	# The sign rises with a little overshoot, bobs, and always faces the eye.
	var k := _rise * (1.0 + 0.22 * sin(_rise * PI))
	_medal.visible = k > 0.02
	if _medal.visible:
		_medal.position = BALL + Vector3(0.0, 0.0015 * sin(_time * 2.1), 0.0)
		_face_eye(v, _medal, k)


## Turns `node` (its face along +Z) toward the camera, at `size` times its own size.
func _face_eye(v: WeaponView, node: Node3D, size: float) -> void:
	var cam := v.get_viewport().get_camera_3d() if v.is_inside_tree() else null
	if cam == null:
		node.scale = Vector3.ONE * size
		return
	var away := node.global_position - cam.global_position
	if away.length() > 0.001 and absf(away.normalized().dot(cam.global_basis.y)) < 0.99:
		node.global_basis = Basis.looking_at(away, cam.global_basis.y)
	node.scale = Vector3.ONE * size


func _pose_eye(delta: float, kind: int) -> void:
	var fated := kind > ColdReadingMode.PLAIN or _jester > 0.0
	# A spring, so the lids snap open a hair too far and settle.
	_iris_speed += ((1.0 if fated else 0.0) - _iris) * 260.0 * delta - _iris_speed * 20.0 * delta
	_iris = clampf(_iris + _iris_speed * delta, -0.03, 1.12)
	var turn := deg_to_rad(IRIS_OPEN * _iris)
	if _lid_up:
		_lid_up.rotation.x = -turn
	if _lid_down:
		_lid_down.rotation.x = turn
	if _iris_mat:
		var col: Color = JESTER_GLOW if _jester > 0.0 else (ColdReadingMode.COLORS[kind] if kind > ColdReadingMode.PLAIN else IRIS_IDLE)
		_iris_mat.albedo_color = _iris_mat.albedo_color.lerp(col, minf(1.0, delta * 10.0))
		_iris_mat.emission = _iris_mat.albedo_color


func _pose_tassel(v: WeaponView, delta: float) -> void:
	if _tassel == null:
		return
	_tassel_speed += (-_tassel_angle * 70.0 - _tassel_speed * 3.5) * delta
	_tassel_angle = clampf(_tassel_angle + _tassel_speed * delta, -1.1, 1.1)
	var idle := 0.0 if Settings.reduce_motion() else 0.06 * sin(_time * 1.7)
	_tassel.transform = v.rest_transform("Tassel") * Transform3D(Basis(Vector3.RIGHT, _tassel_angle + idle) * Basis(Vector3.BACK, idle * 0.7), Vector3.ZERO)


# --- the deck ---------------------------------------------------------------------

## The cards still in the deck show, raised by what has been dealt; the card
## just dealt slides forward into the shoe and is gone.
func _pose_deck(v: WeaponView, delta: float) -> void:
	var dealt := CARDS - _loaded(v)
	if dealt > _dealt:
		_deal_clock = 0.0
	elif dealt < _dealt:
		_lift = dealt
		_deal_clock = 10.0
	_dealt = dealt
	_deal_clock += delta
	if _deal_clock >= DEAL_TIME:
		_lift = move_toward(_lift, float(dealt), delta / RISE_TIME)
	var up := Vector3(0.0, _lift * CARD_PITCH, 0.0)
	for i in _cards.size():
		var card := _cards[i]
		if card == null:
			continue
		var rest := v.rest_transform("Card%d" % i)
		if i >= dealt:
			card.visible = true
			card.transform = rest.translated(up)
		else:
			var going := i == dealt - 1 and _deal_clock < DEAL_TIME
			card.visible = going
			if going:
				var k := _deal_clock / DEAL_TIME
				card.transform = rest.translated(up + Vector3(0.0, 0.0, -CARD_SLIDE * k * k))
	if _follower:
		_follower.transform = v.rest_transform("Cell").translated(up)


## This weapon's own copy of the material called `material_name` on `mesh`
## (so it can be tinted without touching other weapons), or null.
func _own_material(mesh: MeshInstance3D, material_name: String) -> StandardMaterial3D:
	if mesh == null or mesh.mesh == null:
		return null
	for i in mesh.mesh.get_surface_count():
		var m := mesh.get_surface_override_material(i) as StandardMaterial3D
		if m == null:
			m = mesh.mesh.surface_get_material(i) as StandardMaterial3D
		if m and m.resource_name == material_name:
			var copy: StandardMaterial3D = m.duplicate()
			mesh.set_surface_override_material(i, copy)
			return copy
	return null


# --- inspect: the reading ---------------------------------------------------------

func inspect_length() -> float:
	return INSPECT_LENGTH


func inspect_poses() -> Array:
	return INSPECT_POSES


func inspect_start(v: WeaponView) -> void:
	_rare = v.inspect_rare(JESTER_CHANCE)
	_reading = true
	_struck = false
	_scattered = false
	_jester = 0.0
	_turned.clear()
	if _read_quad == null:
		_read_quad = QuadMesh.new()
		_read_quad.size = READ_CARD
	var symbols := [0, 1, 2, 3, 4]
	symbols.shuffle()
	for i in 3:
		var m := ShaderMaterial.new()
		if _rare:
			m.shader = JESTER_SHADER
			m.set_shader_parameter("glow", JESTER_GLOW)
		else:
			m.shader = CARD_SHADER
			m.set_shader_parameter("symbol", symbols[i])
			m.set_shader_parameter("glow", [Color.WHITE, ColdReadingMode.COLORS[2], ColdReadingMode.COLORS[1], Color(0.4, 1.0, 0.9), Color(1.0, 0.45, 0.7)][symbols[i]])
		m.set_shader_parameter("back", ColdReadingCard.BACK)
		var card := MeshInstance3D.new()
		card.name = "ReadingCard%d" % i
		card.mesh = _read_quad
		card.material_override = m
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		card.visible = false
		v.model.add_child(card)
		_read_cards.append(card)
		_turned.append(false)
	_verdict = Label3D.new()
	_verdict.name = "BallVerdict"
	_verdict.text = JESTER_FORTUNE if _rare else FORTUNES[randi() % FORTUNES.size()]
	_verdict.font = UiKit.display_font()
	_verdict.font_size = 40
	_verdict.outline_size = 12
	_verdict.pixel_size = 0.00034
	_verdict.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_verdict.no_depth_test = true
	_verdict.shaded = false
	_verdict.modulate = Color(JESTER_GLOW if _rare else Color(1.0, 0.93, 0.7), 0.0)
	_verdict.outline_modulate = Color(0.1, 0.05, 0.2, 0.0)
	_verdict.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.model.add_child(_verdict)
	_verdict.position = BALL + Vector3(0.0, 0.05, 0.0)
	var rig := HandRig.of(v.model)
	if rig:
		rig.set_pose(&"L", HandRig.Pose.PINCH, 0.2)


func inspect(v: WeaponView, t: float) -> void:
	var u := t / INSPECT_LENGTH
	var out := smoothstep(HAND_OUT.x, HAND_OUT.y, u) * (1.0 - smoothstep(HAND_BACK.x, HAND_BACK.y, u))
	_pose_hand(v, out)
	var rig := HandRig.of(v.model)
	var palm := rig.palm_point(&"L") if rig else null
	var cam := v.get_viewport().get_camera_3d() if v.is_inside_tree() else null
	if palm == null or cam == null:
		return
	# The fan stands on the palm, in the plane that faces the eye.
	var to_model := v.model.global_transform.affine_inverse()
	var pivot := to_model * palm.global_position
	var eye := (to_model.basis * cam.global_basis).orthonormalized()
	var shown := smoothstep(HAND_OUT.x + 0.06, HAND_OUT.y + 0.02, u) * (1.0 - smoothstep(HAND_BACK.x - 0.04, HAND_BACK.x + 0.03, u))
	var scatter := clampf((u - SCATTER) / 0.2, 0.0, 1.0) if _rare else 0.0
	for i in _read_cards.size():
		var card := _read_cards[i]
		var turn := smoothstep(TURNS[i], TURNS[i] + TURN_SHARE, u)
		if turn > 0.0 and not _turned[i]:
			_turned[i] = true
			Sfx.play(&"crd_flick", -4.0, 1.0 + 0.07 * i)
		var fan := Basis(eye.z, deg_to_rad(-FAN * (i - 1))) * eye
		var spin := Basis(fan.y, PI * (1.0 - turn) + scatter * (5.0 + 2.0 * i))
		var middle := pivot + fan.y * (FAN_PIVOT + FAN_REACH) + eye.z * (0.004 * i + 0.012 * sin(turn * PI))
		middle += (fan.y * 0.09 + eye.x * 0.05 * (i - 1) + eye.y * 0.03) * scatter * scatter
		var size := shown * (1.0 - scatter)
		card.visible = size > 0.02
		card.transform = Transform3D((spin * fan).scaled_local(Vector3.ONE * maxf(0.02, size)), middle)
	var verdict := smoothstep(VERDICT.x, VERDICT.x + 0.05, u) * (1.0 - smoothstep(VERDICT.y, VERDICT.y + 0.05, u))
	if verdict > 0.0 and not _struck:
		_struck = true
		Sfx.play(&"crd_jester" if _rare else &"crd_gong", -7.0)
	_verdict.modulate.a = verdict
	_verdict.outline_modulate.a = verdict * 0.9
	if _rare:
		_show_jester(v, verdict)
		if scatter > 0.0 and not _scattered:
			_scattered = true
			v.spark_burst(pivot + eye.y * FAN_REACH, eye.y, CONFETTI, 26, 0.55, 0.9, 0.006)


func inspect_end(v: WeaponView) -> void:
	_reading = false
	_jester = 0.0
	for card in _read_cards:
		if is_instance_valid(card):
			card.queue_free()
	_read_cards.clear()
	if is_instance_valid(_verdict):
		_verdict.queue_free()
	_verdict = null
	if _medal:
		_medal.mesh = _disc(false)
		_medal.material_override = _medal_mat
		_medal.visible = false
		_rise = 0.0
		_kind = -1
	var arm := v.part("ArmL")
	if arm:
		arm.transform = v.rest_transform("ArmL")
	var rig := HandRig.of(v.model)
	if rig:
		rig.set_pose(&"L", HandRig.Pose.GRIP, 0.12)


## The left hand off the grip, `k` (0-1) of the way to the reading: out to the
## left and up, turned about its forearm so the palm faces the eye.
func _pose_hand(v: WeaponView, k: float) -> void:
	var arm := v.part("ArmL")
	if arm == null:
		return
	var rest := v.rest_transform("ArmL")
	var elbow := v.model.find_child("ElbowL", true, false) as Node3D
	var axis := (rest.basis * elbow.position).normalized() if elbow and elbow.position.length() > 0.01 else Vector3(-0.3, -0.45, 0.85).normalized()
	arm.transform = Transform3D(Basis(axis, deg_to_rad(HAND_ROLL) * k) * rest.basis, rest.origin + HAND_OFFSET * k)


## The Jester's grin in the ball, `k` (0-1) of the way out.
func _show_jester(v: WeaponView, k: float) -> void:
	_jester = k
	if k <= 0.0 or _medal == null:
		return
	if _jester_mat == null:
		_jester_mat = ShaderMaterial.new()
		_jester_mat.shader = JESTER_SHADER
		_jester_mat.set_shader_parameter("card", 0.0)
		_jester_mat.set_shader_parameter("glow", JESTER_GLOW)
		_jester_mat.set_shader_parameter("face", Color(0.1, 0.05, 0.24))
	_medal.mesh = _disc(true)
	_medal.material_override = _jester_mat
	_jester_mat.set_shader_parameter("grin", k)
	_medal.visible = true
	_medal.position = BALL
	_face_eye(v, _medal, 0.4 + 0.6 * k)
