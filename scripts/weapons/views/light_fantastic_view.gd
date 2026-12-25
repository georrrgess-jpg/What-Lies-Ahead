class_name LightFantasticView
extends RefCounted
## Light Fantastic viewmodel motion (WeaponData.view_script).
##
## The mirror ball (Ball) turns lazily under the barrel and spins up while the
## beams are on. Its nine rows of bright tiles (BallRow0..8, top first) are
## the magazine: the ball goes dull from the bottom up as it empties. It
## throws specks of light over the weapon and the hands: a material_overlay
## (art/shaders/lf_specks.gdshader), so a finish or gloves underneath keep
## them.
##
## The five moving heads (Yoke0..4 pan, Head0..4 tilt) look along their own
## beams: fanned from the hip, swinging in to meet at the focus as the aim
## closes the fan. Each lamp's lens is lit in its colour (Lens0..4), or white
## once the fan is closed (LensW0..4), and dark when the ball is empty. A
## lamp strikes like a neon tube, with two false starts before it holds: on
## equip, and at the end of the reload's test wave. With "Reduce motion" it
## simply comes on.
##
## The equaliser on the left flank (Eq00..Eq45: bar, segment) shows the
## mode's levels: each bar jumps with its beam's hits.
##
## The reload (scripts/weapons/reloads/light_fantastic_reload.gd) poses the
## ball and the cage itself and talks to this script through the model's
## metadata: `lf_held` (the ball is in its hands), `lf_rows` (bright rows to
## show), `lf_rate` (extra spin, degrees a second) and `lf_wave` (how far the
## test wave has run along the heads, -1 while the lamps are out).
##
## Inspect: the rifle rolls muzzle-up and the heads run a little routine with
## cones of light in the air (fan wide, cross, ripple) while the specks play
## over the hands; then the support hand reaches back and flicks the ball.
## One time in LAST_DANCE_CHANCE it is the Last Dance: the lamps go warm and
## low, the specks turn gold and slow, and the five beams meet in a star over
## the muzzle.

const HEADS := 5
const ROWS := 9
const EQ_SEGS := 6
const SPECKS_SHADER := "res://art/shaders/lf_specks.gdshader"
const CONE_SHADER := "res://art/shaders/lf_cone.gdshader"
## The ball's spin (degrees a second): idle, added at full power, and how fast it follows (1/s).
const SPIN_IDLE := 38.0
const SPIN_LIVE := 520.0
const SPIN_FOLLOW := 3.0
## The heads: their rest fan (degrees apart), how fast they follow their
## goal (1/s) and how far they pan and tilt (degrees).
const FAN_STEP := 6.5
const HEAD_FOLLOW := 16.0
const PAN_MAX := 42.0
const TILT_RANGE := Vector2(-10.0, 42.0)
## The head's trunnion above its yoke's turntable (model units).
const TRUNNION := Vector3(0.0, 0.038, 0.0)
## A lamp striking: [on, off] windows (seconds from the strike), then steady;
## seconds between the heads on equip.
const STUTTER := [[0.0, 0.045], [0.12, 0.165]]
const STEADY_AT := 0.27
const STRIKE_GAP := 0.07
const EQUIP_DELAY := 0.3
## The specks' brightness: idle and added at full power; the white of them and the Last Dance's gold.
const SPECKS_IDLE := 0.5
const SPECKS_LIVE := 0.6
const SPECK_WHITE := Color(1.0, 0.97, 0.94)
const SPECK_GOLD := Color(1.0, 0.76, 0.28)
## The equaliser at rest: a slow one-segment shimmer.
const EQ_IDLE := 0.2
## Inspect.
const INSPECT_LENGTH := 4.8
const LAST_DANCE_CHANCE := 1.0 / 15.0
const SHOW_START := 0.55
const SHOW_END := 3.05
const FLICK_AT := 3.55
const FLICK_SPIN := 1500.0
## The cones of light: length and end radius (model units), brightness
## (the Last Dance's are fainter: five of them meet).
const CONE_LENGTH := 0.34
const CONE_RADIUS := 0.03
const CONE_ALPHA := 0.95
const CONE_ALPHA_DANCE := 0.4
## The support hand's trip back to the ball (offset from its grip, model space) and its turn there.
const HAND_BALL := Vector3(-0.064, -0.034, 0.112)
const HAND_ROT := Vector3(-14.0, 24.0, 12.0)
## Where the Last Dance's beams meet, over the muzzle (model space), and the star's size there.
const STAR_POINT := Vector3(0.0, 0.2, -0.56)
const STAR_SIZE := 0.115
const INSPECT_POSES := [
	[0.0, Vector3(0.14, -0.15, -0.64), Vector3(4.0, 8.0, -4.0)],
	[0.12, Vector3(0.05, -0.2, -0.58), Vector3(34.0, 26.0, 10.0)],
	[0.36, Vector3(0.04, -0.21, -0.57), Vector3(38.0, 30.0, 12.0)],
	[0.62, Vector3(0.05, -0.2, -0.58), Vector3(34.0, 24.0, 8.0)],
	[0.74, Vector3(0.07, -0.1, -0.56), Vector3(10.0, 40.0, -18.0)],
	[0.88, Vector3(0.08, -0.11, -0.57), Vector3(8.0, 34.0, -14.0)],
	[1.0, Vector3(0.14, -0.15, -0.64), Vector3(4.0, 4.0, 0.0)],
]

var _ball: Node3D
var _rows: Array[Node3D] = []
var _yokes: Array[Node3D] = []
var _heads: Array[Node3D] = []
var _lens: Array[Node3D] = []
var _lens_white: Array[Node3D] = []
var _eq: Array[Node3D] = []
var _cones: Array[MeshInstance3D] = []
var _cone_mats: Array[ShaderMaterial] = []
var _star: MeshInstance3D
var _specks: ShaderMaterial
var _rig: HandRig
var _time := 0.0
var _angle := 0.0
var _rate := SPIN_IDLE
var _kick := 0.0
var _pan := PackedFloat32Array()
var _tilt := PackedFloat32Array()
## When each lamp was struck (the view's clock); negative while it is out.
var _struck := PackedFloat32Array()
## The inspect: its clock (seconds in), how far its light show is up (0-1),
## whether it is the Last Dance, and its cues.
var _clock := 0.0
var _show := 0.0
var _last_dance := false
var _flicked := false
var _cue := 0


func setup(v: WeaponView) -> void:
	register(v)
	_ball = v.part("Ball")
	for k in ROWS:
		_rows.append(v.part("BallRow%d" % k))
	for i in HEADS:
		_yokes.append(v.part("Yoke%d" % i))
		_heads.append(v.part("Head%d" % i))
		_lens.append(v.part("Lens%d" % i))
		_lens_white.append(v.part("LensW%d" % i))
		for s in EQ_SEGS:
			_eq.append(v.model.find_child("Eq%d%d" % [i, s], true, false) as Node3D)
	_pan.resize(HEADS)
	_tilt.resize(HEADS)
	_struck.resize(HEADS)
	# In hand the lamps strike one after another as the weapon comes up; a preview shows them lit.
	var held := weapons_of(v) != null
	for i in HEADS:
		_struck[i] = EQUIP_DELAY + i * STRIKE_GAP if held else -10.0
	_rig = HandRig.of(v.model)
	_mute_flash(v)
	_dress(v)
	v.model.remove_meta(&"lf_held")
	v.model.remove_meta(&"lf_wave")


func fired(_v: WeaponView) -> void:
	pass


func event(_v: WeaponView, _event_name: StringName) -> void:
	pass


func update(v: WeaponView, delta: float) -> void:
	if _ball == null or delta <= 0.0:
		return
	_time += delta
	var w := weapons_of(v)
	var mode := w.mode as LightFantasticMode if w else null
	var power := mode.power() if mode else 0.0
	var reloading := v.is_reloading() and v.model.has_meta(&"lf_wave")
	var empty := w != null and w.magazine() <= 0 and not reloading
	_spin_ball(v, w, power, empty, reloading, delta)
	_lamps(v, w, reloading, empty)
	_aim_heads(v, mode, delta)
	_equaliser(mode)
	_light_specks(power, empty)


# --- the ball ---------------------------------------------------------------------

func _spin_ball(v: WeaponView, w: WeaponController, power: float, empty: bool, reloading: bool, delta: float) -> void:
	var held := reloading and bool(v.model.get_meta(&"lf_held", false))
	var goal := 0.0 if empty or held else SPIN_IDLE + SPIN_LIVE * power
	if reloading:
		goal += float(v.model.get_meta(&"lf_rate", 0.0))
	if _last_dance and v.is_inspecting():
		goal *= 0.35
	_rate = lerpf(_rate, goal, 1.0 - exp(-SPIN_FOLLOW * delta))
	_kick = maxf(0.0, _kick - _kick * 1.6 * delta)
	_angle = fposmod(_angle + (_rate + _kick) * delta, 360.0)
	if not held:
		_ball.transform = v.rest_transform("Ball") * Transform3D(Basis(Vector3.UP, deg_to_rad(_angle)), Vector3.ZERO)
	var shown := ROWS
	if reloading:
		shown = int(v.model.get_meta(&"lf_rows", 0))
	elif w:
		shown = ceili(float(w.magazine()) / maxf(1.0, v.data.magazine_size) * ROWS)
	for k in ROWS:
		if _rows[k]:
			_rows[k].visible = k < shown


# --- the lamps and the heads --------------------------------------------------------

## Which lamps are lit: out when the ball is empty, struck one by one by the
## reload's test wave, and struck again whenever one is found out with rounds
## in. The Last Dance puts them out, lights them white for its show, and
## lets them strike again when it is over.
func _lamps(v: WeaponView, w: WeaponController, reloading: bool, empty: bool) -> void:
	var wave := float(v.model.get_meta(&"lf_wave", -1.0)) if reloading else 0.0
	var dance := _last_dance and v.is_inspecting()
	var white := _aim(v) > 0.9 or dance
	for i in HEADS:
		if empty or dance or (reloading and wave <= i):
			_struck[i] = -1.0
		elif _struck[i] < 0.0:
			_struck[i] = _time if reloading else _time + i * STRIKE_GAP
		var lit := _struck[i] >= 0.0 and _lit(_time - _struck[i])
		if dance:
			lit = _show > 0.05
		elif w == null:
			lit = true
		if _lens[i]:
			_lens[i].visible = lit and not white
		if _lens_white[i]:
			_lens_white[i].visible = lit and white


## A lamp `age` seconds after its strike: two false starts, then steady.
static func _lit(age: float) -> bool:
	if age < 0.0:
		return false
	if age >= STEADY_AT or Settings.reduce_motion():
		return true
	for window: Array in STUTTER:
		if age >= float(window[0]) and age < float(window[1]):
			return true
	return false


## Each head looks along its beam: at where it lands while the beams are on,
## at the focus as the aim closes the fan, straight down its rest fan otherwise.
func _aim_heads(v: WeaponView, mode: LightFantasticMode, delta: float) -> void:
	var close := _aim(v)
	var to_model := v.model.global_transform.affine_inverse()
	var k := 1.0 - exp(-HEAD_FOLLOW * delta)
	var wave := float(v.model.get_meta(&"lf_wave", -1.0)) if v.is_reloading() else -1.0
	for i in HEADS:
		var yoke := _yokes[i]
		var head := _heads[i]
		if yoke == null or head == null:
			continue
		var rest := v.rest_transform("Yoke%d" % i)
		var pivot := rest.origin + TRUNNION
		var pan := 0.0
		var tilt := 0.0
		if v.is_inspecting():
			var routine := _routine(v, i)
			pan = routine.x
			tilt = routine.y
		else:
			var look := rest.basis * Vector3.FORWARD
			if mode and mode.is_live() and not mode.is_closed():
				look = (to_model * mode.beam_end(i) - pivot).normalized()
			look = look.slerp((LightFantasticBeams.FOCUS - pivot).normalized(), smoothstep(0.0, 1.0, close))
			var local := rest.basis.inverse() * look
			pan = rad_to_deg(atan2(-local.x, -local.z))
			tilt = rad_to_deg(atan2(local.y, Vector2(local.x, local.z).length()))
			# The reload's test wave: each head nods as its lamp strikes.
			tilt += 24.0 * WeaponInspect.hump(wave - i, 0.0, 1.4)
		_pan[i] = lerpf(_pan[i], clampf(pan, -PAN_MAX, PAN_MAX), k)
		_tilt[i] = lerpf(_tilt[i], clampf(tilt, TILT_RANGE.x, TILT_RANGE.y), k)
		yoke.transform = rest * Transform3D(Basis(Vector3.UP, deg_to_rad(_pan[i])), Vector3.ZERO)
		head.transform = v.rest_transform("Head%d" % i) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(_tilt[i])), Vector3.ZERO)


## The shown aim, 0-1 (a staged one in stills and previews).
static func _aim(v: WeaponView) -> float:
	return v.player.aim_blend if v.player else v.staged_aim


func _equaliser(mode: LightFantasticMode) -> void:
	var still := Settings.reduce_motion()
	for b in HEADS:
		var level := EQ_IDLE if still else EQ_IDLE + 0.12 * sin(_time * 2.1 + b * 1.7)
		if mode:
			level = maxf(level, mode.levels[b])
		var count := clampi(roundi(level * EQ_SEGS), 1, EQ_SEGS)
		for s in EQ_SEGS:
			var seg := _eq[b * EQ_SEGS + s]
			if seg:
				seg.visible = s < count


# --- the specks -------------------------------------------------------------------

## The specks overlay on every drawn part but the ball, the lights and the hologram.
func _dress(v: WeaponView) -> void:
	_specks = ShaderMaterial.new()
	_specks.shader = load(SPECKS_SHADER)
	for node in v.model.find_children("*", "MeshInstance3D", true, false):
		var part := String(node.name)
		if part.begins_with("Ball") or part.begins_with("Lens") or part.begins_with("Eq") or part.begins_with("Cell") or part.begins_with("Decal"):
			continue
		(node as MeshInstance3D).material_overlay = _specks


func _light_specks(power: float, empty: bool) -> void:
	var amount := 0.0 if empty else SPECKS_IDLE + SPECKS_LIVE * maxf(power, _show)
	_specks.set_shader_parameter("ball_inv", _ball.global_transform.affine_inverse())
	_specks.set_shader_parameter("amount", amount * lerpf(0.6, 1.0, Settings.flash_scale()))
	_specks.set_shader_parameter("tint", SPECK_GOLD if _last_dance and _show > 0.0 else SPECK_WHITE)


## The weapon's own beams are its muzzle light: the stock flash star and its
## lamp would strobe twelve times a second, so they are taken out of the model.
static func _mute_flash(v: WeaponView) -> void:
	var muzzle := v.model.find_child("Muzzle", true, false)
	if muzzle == null:
		return
	for node in muzzle.find_children("*", "", true, false):
		if node is MeshInstance3D:
			(node as MeshInstance3D).mesh = null
		elif node is Light3D:
			(node as Light3D).light_cull_mask = 0


# --- inspect ---------------------------------------------------------------------

func inspect_length() -> float:
	return INSPECT_LENGTH


func inspect_poses() -> Array:
	return INSPECT_POSES


func inspect_start(v: WeaponView) -> void:
	inspect_end(v)
	_last_dance = v.inspect_rare(LAST_DANCE_CHANCE)
	_flicked = false
	_cue = 0
	_make_cones(v)
	if _last_dance:
		Sfx.play(&"lf_last_dance", -7.0)


## The routine in the air, then the hand goes back to the ball and flicks it.
func inspect(v: WeaponView, t: float) -> void:
	_show = WeaponInspect.window(t, SHOW_START, SHOW_START + 0.3) * (1.0 - WeaponInspect.window(t, SHOW_END - 0.3, SHOW_END))
	_clock = t
	var bright := _show * (CONE_ALPHA_DANCE if _last_dance else CONE_ALPHA) * lerpf(0.5, 1.0, Settings.flash_scale())
	var meet := WeaponInspect.window(t, 1.1, 2.0) if _last_dance else 0.0
	for i in _cones.size():
		_cones[i].visible = _show > 0.01
		var color := SPECK_GOLD if _last_dance else LightFantasticBeams.COLORS[i]
		_cone_mats[i].set_shader_parameter("color", Color(color, bright))
		# The Last Dance's cones stop at the star they meet in.
		var reach := (STAR_POINT - _lens_at(v, i)).length() / CONE_LENGTH
		_lay_cone(_cones[i], lerpf(1.0, minf(1.0, reach), meet))
	if _star:
		var glow := WeaponInspect.window(t, 1.5, 2.1) * _show if _last_dance else 0.0
		_star.visible = glow > 0.01
		_star.scale = Vector3.ONE * (0.6 + 0.4 * glow + (0.0 if Settings.reduce_motion() else 0.05 * sin(t * 9.0)))
		(_star.material_override as StandardMaterial3D).albedo_color = Color(SPECK_GOLD.lerp(Color.WHITE, 0.35), 0.85 * glow)
	# A servo chirp at each move of the routine.
	var cues := [SHOW_START, 1.3, 2.05] if not _last_dance else [SHOW_START, 1.4]
	if _cue < cues.size() and t >= float(cues[_cue]):
		Sfx.play(&"lf_servo", -13.0, 0.9 + 0.12 * _cue)
		_cue += 1
	if t >= FLICK_AT and not _flicked:
		_flicked = true
		_kick = FLICK_SPIN
		Sfx.play(&"lf_flick", -5.0)
	_pose_hand(v, t)


func inspect_end(v: WeaponView) -> void:
	_show = 0.0
	_last_dance = false
	for cone in _cones:
		if is_instance_valid(cone):
			cone.queue_free()
	_cones.clear()
	_cone_mats.clear()
	if _star and is_instance_valid(_star):
		_star.queue_free()
	_star = null
	var arm := v.part("ArmL")
	if arm:
		arm.transform = v.rest_transform("ArmL")
	if _rig:
		_rig.set_pose(&"L", HandRig.Pose.GRIP, 0.12)


## Head i's pan and tilt (degrees from its rest) `_clock` seconds into the
## inspect: fan wide, cross, a ripple of nods; the Last Dance tilts all five
## up to meet over the muzzle.
func _routine(v: WeaponView, i: int) -> Vector2:
	var side := i - (HEADS - 1) * 0.5
	var t := _clock
	if _last_dance:
		var meet := WeaponInspect.window(t, 1.1, 2.0) * (1.0 - WeaponInspect.window(t, SHOW_END - 0.25, SHOW_END + 0.2))
		var sway := 0.0 if Settings.reduce_motion() else 5.0 * sin(t * 1.6 + i * 0.9) * (1.0 - meet)
		var aim := _look_at(v, i, STAR_POINT)
		return Vector2(sway, 6.0).lerp(aim, meet)
	var wide := WeaponInspect.window(t, SHOW_START, 1.0) * (1.0 - WeaponInspect.window(t, 1.25, 1.7))
	var cross := WeaponInspect.window(t, 1.3, 1.75) * (1.0 - WeaponInspect.window(t, 2.0, 2.4))
	var ripple := WeaponInspect.hump(t - i * 0.11, 2.1, 2.75)
	var pan := -side * FAN_STEP * 1.1 * wide + side * (FAN_STEP + 15.0) * cross
	var tilt := 8.0 * wide + 14.0 * cross + 30.0 * ripple
	return Vector2(pan, tilt)


## The pan and tilt (degrees from rest) that point head i at `point` (model space).
func _look_at(v: WeaponView, i: int, point: Vector3) -> Vector2:
	var rest := v.rest_transform("Yoke%d" % i)
	var local := rest.basis.inverse() * (point - rest.origin - TRUNNION).normalized()
	return Vector2(rad_to_deg(atan2(-local.x, -local.z)), rad_to_deg(atan2(local.y, Vector2(local.x, local.z).length())))


## A cone of light out of each lens and the star they can meet in, made for the inspect.
func _make_cones(v: WeaponView) -> void:
	var shader: Shader = load(CONE_SHADER)
	for i in HEADS:
		var head := _heads[i]
		if head == null:
			continue
		var mesh := CylinderMesh.new()
		mesh.height = CONE_LENGTH
		mesh.bottom_radius = 0.008
		mesh.top_radius = CONE_RADIUS
		mesh.radial_segments = 16
		mesh.rings = 1
		mesh.cap_top = false
		mesh.cap_bottom = false
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("length", CONE_LENGTH)
		var cone := MeshInstance3D.new()
		cone.mesh = mesh
		cone.material_override = m
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cone.visible = false
		head.add_child(cone)
		_lay_cone(cone, 1.0)
		_cones.append(cone)
		_cone_mats.append(m)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = WeaponView._star_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(STAR_SIZE, STAR_SIZE)
	_star = MeshInstance3D.new()
	_star.mesh = quad
	_star.material_override = mat
	_star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_star.visible = false
	v.model.add_child(_star)
	_star.position = STAR_POINT


## Lays a cone along its lamp's axis with its tip on the lens (the mesh runs
## along its own +Y), `stretch` of its full length.
static func _lay_cone(cone: MeshInstance3D, stretch: float) -> void:
	var basis := Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(1.0, stretch, 1.0))
	cone.transform = Transform3D(basis, LightFantasticBeams.LENS + Vector3(0.0, 0.0, -CONE_LENGTH * stretch * 0.5))


## Head i's lens in the model's space.
func _lens_at(v: WeaponView, i: int) -> Vector3:
	return v.model.global_transform.affine_inverse() * (_heads[i].global_transform * LightFantasticBeams.LENS)


## The support hand: off the foregrip, back to the ball with the index finger
## out, a flick across its side, and home again.
func _pose_hand(v: WeaponView, t: float) -> void:
	var arm := v.part("ArmL")
	if arm == null:
		return
	var go := WeaponInspect.window(t, FLICK_AT - 0.5, FLICK_AT - 0.1)
	var back := WeaponInspect.window(t, FLICK_AT + 0.3, FLICK_AT + 0.75)
	var flick := WeaponInspect.hump(t, FLICK_AT - 0.06, FLICK_AT + 0.14)
	var k := go * (1.0 - back)
	var off := HAND_BALL * k + Vector3(0.03, -0.012, 0.0) * flick
	off.y -= 0.045 * (WeaponInspect.hump(t, FLICK_AT - 0.55, FLICK_AT - 0.2) + WeaponInspect.hump(t, FLICK_AT + 0.3, FLICK_AT + 0.8))
	var rot := HAND_ROT * k + Vector3(0.0, -22.0, 0.0) * flick
	var rest := v.rest_transform("ArmL")
	arm.transform = Transform3D(rest.basis * Basis.from_euler(rot * (PI / 180.0)), rest.origin + off)
	if _rig:
		if t > FLICK_AT - 0.52 and t < FLICK_AT - 0.44:
			_rig.set_pose(&"L", HandRig.Pose.OPEN, 0.1)
		elif t > FLICK_AT - 0.3 and t < FLICK_AT - 0.22:
			_rig.set_pose(&"L", HandRig.Pose.POINT, 0.1)
		elif t > FLICK_AT + 0.22 and t < FLICK_AT + 0.3:
			_rig.set_pose(&"L", HandRig.Pose.RELAXED, 0.12)
		elif t > FLICK_AT + 0.68 and t < FLICK_AT + 0.76:
			_rig.set_pose(&"L", HandRig.Pose.GRIP, 0.1)


# --- shared with the reload -----------------------------------------------------

static func register(v: WeaponView) -> void:
	for part in ["Ball", "BallHolo", "CageDoor"]:
		v.register_part(part)
	for k in ROWS:
		v.register_part("BallRow%d" % k)
	for i in HEADS:
		for part in ["Yoke%d", "Head%d", "Lens%d", "LensW%d"]:
			v.register_part(part % i)


## The held weapon's controller when the view shows that weapon (null in previews).
static func weapons_of(v: WeaponView) -> WeaponController:
	if v.player and v.player.weapons and v.player.weapons.current == v.data:
		return v.player.weapons
	return null
