class_name LightFantasticBeams
extends MeshInstance3D
## The Light Fantastic's light and sound, owned by its mode
## (scripts/weapons/modes/light_fantastic_mode.gd): five thin show-laser beams
## from the lenses of the viewmodel's moving heads to wherever each lands,
## and, once aiming has closed the fan, the five meeting at a point just ahead
## of the truss and leaving as one white beam with the colours braided round
## it. Every beam is a camera-facing ribbon: a solid, saturated core with a
## white-hot centre (so it reads against a bright sky and with glow off) under
## a soft additive halo, and a round dot with a star where it lands. It is a
## thin line at the gun, narrows with distance like a real beam and never
## gets finer than a hairline, so a far target shows round it. Their
## brightness follows Settings.flash_scale().
## With "Reduce motion" the beams do not shimmer and the braid does not turn.
##
## The sound is a held synth chord instead of gunfire: a five-note chord
## while the fan is open (lf_chord), gliding up a fifth into a bright unison
## with a sub hum as the fan closes (lf_unison); a relay clack and lamp
## strike when the beams come on (lf_strike), a filter-sweep tail when they
## stop (lf_tail), a servo chirp as the heads swing (lf_servo) and the mirror
## ball's glassy whirr rising with its spin (lf_whirr).

const BEAMS := 5
const COLORS: Array[Color] = [Color(1.0, 0.18, 0.82), Color(1.0, 0.69, 0.13), Color(0.24, 1.0, 0.42), Color(0.18, 0.91, 1.0), Color(0.53, 0.3, 1.0)]
const WHITE := Color(1.0, 0.97, 0.93)
## The lens centre in its head's space and the point the closed fan meets at
## in the model's space (viewmodel units, art/blender/build_weapons_light_fantastic.py).
const LENS := Vector3(0.0, 0.0, -0.036)
const FOCUS := Vector3(0.0, 0.074, -1.05)
const BEAM_SHADER := "res://art/shaders/lf_beam.gdshader"
const GLOW_SHADER := "res://art/shaders/lf_beam_glow.gdshader"
## A beam's width: BEAM_WIDTH metres across, but on screen never more than
## BEAM_NEAR of the screen's height (about nine pixels at 1080p, so it is a
## thin line at the gun) nor less than BEAM_FAR (a hairline that still reads
## at the far wall), at any field of view; the white beam is wider by WHITE_WIDTH.
const BEAM_WIDTH := 0.04
const BEAM_NEAR := 0.008
const BEAM_FAR := 0.003
const WHITE_WIDTH := 1.5
## The additive halo round each core: how much wider and how faint.
const HALO_WIDTH := 3.2
const HALO_ALPHA := 0.3
## A lit lens's spot (m across) and a landing dot's size (beam widths).
const LENS_SPOT := 0.0072
const LANDING_SIZE := 2.6
## The braid round the white beam: its radius (beam widths), the length of
## one twist (m), how far it runs (m) and how fast it turns (rad/s).
const BRAID_RADIUS := 1.5
const BRAID_PITCH := 1.3
const BRAID_REACH := 14.0
const BRAID_TURN := 5.0
## Seconds the beams stay on after the mode's last refresh (a missed physics frame).
const HOLD := 0.12
## Loop volumes (dB) at full, the glide up a fifth, the whirr's pitch range.
const CHORD_DB := -9.0
const UNISON_DB := -8.0
const WHIRR_DB := -17.0
const FIFTH := 1.4983
const WHIRR_PITCH := Vector2(0.62, 1.3)
const STRIKE_GAP := 0.14

## The viewmodel the beams leave from (set by the mode).
var view: WeaponView
## The shown aim, 0 (fan open) to 1 (closed), and whether the fan is closed.
var close := 0.0
var closed := false
## Where each fan beam ends, and whether it ends on something (else it fades out in the air).
var ends := PackedVector3Array()
var lands := PackedByteArray()
## Where the white beam ends, and whether on something.
var white_end := Vector3.ZERO
var white_lands := false
var _live := false
var _since := 1.0
var _on := 0.0
var _spin := 0.0
var _time := 0.0
var _last_strike := -1.0
var _close_dir := 0
var _im: ImmediateMesh
var _core: ShaderMaterial
var _glow: ShaderMaterial
## The pass being drawn (the additive halos after the solid cores) and the camera it faces.
var _halo := false
var _eye := Vector3.ZERO
## The screen's height at one metre from the eye (the camera's field of view).
var _span := 1.0
var _cam_x := Vector3.RIGHT
var _cam_y := Vector3.UP
var _heads: Array[Node3D] = []
var _chord: AudioStreamPlayer
var _unison: AudioStreamPlayer
var _whirr: AudioStreamPlayer


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_im = ImmediateMesh.new()
	mesh = _im
	ends.resize(BEAMS)
	lands.resize(BEAMS)
	_chord = _loop(&"lf_chord")
	_unison = _loop(&"lf_unison")
	_whirr = _loop(&"lf_whirr")


## The mode calls this every physics frame the beams are on.
func refresh() -> void:
	_since = 0.0
	if not _live:
		_live = true
		if _time - _last_strike > STRIKE_GAP:
			Sfx.play(&"lf_strike", -6.0, randf_range(0.97, 1.03))
		_last_strike = _time


## Beams off now (the trigger let go, a reload, the weapon put away).
func stop() -> void:
	if _live:
		_live = false
		if _on > 0.5:
			Sfx.play(&"lf_tail", -9.0, lerpf(1.0, FIFTH, close))


## 0-1: how far the beams are on (the view spins the ball up with it).
func power() -> float:
	return _on


func _process(delta: float) -> void:
	_time += delta
	_since += delta
	if _live and _since > HOLD:
		stop()
	_on = move_toward(_on, 1.0 if _live else 0.0, delta * (18.0 if _live else 9.0))
	_spin = move_toward(_spin, 1.0 if _live else 0.0, delta * (2.2 if _live else 0.9))
	_sound()
	visible = _on > 0.01 and view != null and is_instance_valid(view) and view.model != null
	if visible:
		_draw()


# --- sound ----------------------------------------------------------------------

func _loop(sound: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = Sfx.MIX.bus_of(sound)
	var s := Sfx.stream(sound)
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
	p.stream = s
	p.volume_db = -80.0
	add_child(p)
	return p


## The chord while the fan is open, gliding up a fifth into the unison as it
## closes; the ball's whirr with its spin; a servo chirp when the heads start to swing.
func _sound() -> void:
	var k := smoothstep(0.25, 0.95, close)
	_fade(_chord, &"lf_chord", CHORD_DB, _on * (1.0 - k), lerpf(1.0, FIFTH, k))
	_fade(_unison, &"lf_unison", UNISON_DB, _on * k, 1.0)
	_fade(_whirr, &"lf_whirr", WHIRR_DB, _spin * _spin, lerpf(WHIRR_PITCH.x, WHIRR_PITCH.y, _spin))
	var dir := 1 if close > 0.6 else (-1 if close < 0.4 else _close_dir)
	if dir != _close_dir:
		if _close_dir != 0 or dir > 0:
			Sfx.play(&"lf_servo", -15.0, 1.12 if dir > 0 else 0.88)
		_close_dir = dir


func _fade(p: AudioStreamPlayer, sound: StringName, db: float, gain: float, pitch: float) -> void:
	if p.stream == null:
		return
	if gain <= 0.004:
		if p.playing:
			p.stop()
		return
	p.volume_db = db + Sfx.mix_db(sound) + linear_to_db(gain)
	p.pitch_scale = pitch
	if not p.playing:
		p.play()


# --- light ----------------------------------------------------------------------

func _draw() -> void:
	if _heads.is_empty() or not is_instance_valid(_heads[0]):
		_heads.clear()
		for i in BEAMS:
			_heads.append(view.model.find_child("Head%d" % i, true, false) as Node3D)
	var cam := get_viewport().get_camera_3d()
	if cam == null or _heads[0] == null:
		visible = false
		return
	_eye = cam.global_position
	_span = 2.0 * tan(deg_to_rad(cam.fov) * 0.5)
	_cam_x = cam.global_transform.basis.x
	_cam_y = cam.global_transform.basis.y
	var still := Settings.reduce_motion()
	var bright := _on * lerpf(0.55, 1.0, Settings.flash_scale())
	var whiten := smoothstep(0.55, 1.0, close)
	var focus := view.model.global_transform * FOCUS
	_im.clear_surfaces()
	# Two passes over the same beams: the solid cores, then their additive halos.
	for halo: bool in [false, true]:
		_halo = halo
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _glow_material() if halo else _core_material(still))
		for i in BEAMS:
			var from := _heads[i].global_transform * LENS
			var color := COLORS[i].lerp(WHITE, whiten * 0.8)
			_spot(from, LENS_SPOT, Color(color, bright))
			if closed:
				_beam(from, focus, Color(color, bright), true, 0.7)
			else:
				_beam(from, ends[i], Color(color, bright), lands[i] != 0, 1.0)
				if lands[i] != 0:
					_landing(ends[i], Color(color, bright), 1.0)
		if closed:
			_spot(focus, LENS_SPOT * 1.4, Color(WHITE, bright))
			_beam(focus, white_end, Color(WHITE, bright), white_lands, WHITE_WIDTH)
			_braid(focus, white_end, bright, 0.0 if still else _time * BRAID_TURN)
			if white_lands:
				_landing(white_end, Color(WHITE, bright), 1.0)
		_im.surface_end()


## The cores' material: the bands flow down the beams unless motion is reduced.
func _core_material(still: bool) -> ShaderMaterial:
	if _core == null:
		_core = ShaderMaterial.new()
		_core.shader = load(BEAM_SHADER)
	_core.set_shader_parameter("scroll_speed", 0.0 if still else 7.0)
	_core.set_shader_parameter("band_scale", 0.0 if still else 11.0)
	return _core


func _glow_material() -> ShaderMaterial:
	if _glow == null:
		_glow = ShaderMaterial.new()
		_glow.shader = load(GLOW_SHADER)
	return _glow


## One beam from a lens (its width: see _width); a beam that lands nowhere
## fades out over its last third.
func _beam(from: Vector3, to: Vector3, color: Color, landed: bool, width_scale: float) -> void:
	var length := from.distance_to(to)
	if length < 0.001:
		return
	var dir := (to - from) / length
	var points := PackedVector3Array()
	var widths := PackedFloat32Array()
	var alphas := PackedFloat32Array()
	for d: float in [0.0, 0.3, 1.0, 2.5, 6.0, 14.0]:
		if d >= length:
			break
		points.append(from + dir * d)
		alphas.append(1.0)
	if not landed and length > 6.0:
		points.append(from + dir * length * 0.66)
		alphas.append(1.0)
	points.append(to)
	alphas.append(1.0 if landed else 0.0)
	for point in points:
		widths.append(_width(point) * width_scale)
	_ribbon(points, widths, alphas, color)


## The five colours wound round the white beam, fading out along it.
func _braid(from: Vector3, to: Vector3, bright: float, phase: float) -> void:
	var length := minf(from.distance_to(to), BRAID_REACH)
	if length < 0.3:
		return
	var dir := (to - from).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var up := side.cross(dir)
	var steps := clampi(int(length / 0.22), 6, 48)
	for i in BEAMS:
		var points := PackedVector3Array()
		var widths := PackedFloat32Array()
		var alphas := PackedFloat32Array()
		for s in steps + 1:
			var d := length * s / steps
			var a := TAU * d / BRAID_PITCH + TAU * i / BEAMS - phase
			var at := from + dir * d
			at += (side * cos(a) + up * sin(a)) * _width(at) * BRAID_RADIUS * minf(1.0, d / 0.6)
			points.append(at)
			widths.append(_width(at) * 0.5)
			alphas.append((1.0 - d / length) * minf(1.0, d / 0.3))
		_ribbon(points, widths, alphas, Color(COLORS[i], bright * 0.85))


## A beam's width (m) at a point: BEAM_WIDTH, within what the screen may show of it.
func _width(at: Vector3) -> float:
	var height := _eye.distance_to(at) * _span
	return clampf(BEAM_WIDTH, height * BEAM_FAR, height * BEAM_NEAR)


## Where a beam lands: a round dot of its colour and a four-point star over it.
func _landing(at: Vector3, color: Color, scale: float) -> void:
	var size := _width(at) * LANDING_SIZE * scale
	_spot(at, size, color)
	if _halo:
		for axis: Vector3 in [_cam_x, _cam_y]:
			_ribbon(PackedVector3Array([at - axis * size * 2.4, at, at + axis * size * 2.4]), PackedFloat32Array([0.0, size * 0.5 / HALO_WIDTH, 0.0]),
					PackedFloat32Array([1.0, 1.0, 1.0]), Color(color, color.a / HALO_ALPHA))


## A round spot of light facing the camera, `size` metres across (a lens lit, a beam's landing).
func _spot(at: Vector3, size: float, color: Color) -> void:
	var half := size * (HALO_WIDTH if _halo else 1.0) * 0.5
	var c := Color(color, color.a * (HALO_ALPHA if _halo else 1.0))
	var x := _cam_x * half
	var y := _cam_y * half
	var corners := [at - x - y, at + x - y, at + x + y, at - x + y]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for k: int in [0, 1, 2, 0, 2, 3]:
		_im.surface_set_color(c)
		_im.surface_set_uv(uvs[k])
		_im.surface_set_uv2(Vector2(1.0, 0.0))
		_im.surface_add_vertex(corners[k])


## A camera-facing strip through `points` with a width and a fade per point
## (in the halo pass: wider and fainter).
func _ribbon(points: PackedVector3Array, widths: PackedFloat32Array, alphas: PackedFloat32Array, color: Color) -> void:
	var along := 0.0
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_u := 0.0
	var prev_c := color
	var last := points.size() - 1
	var wide := HALO_WIDTH if _halo else 1.0
	var faint := HALO_ALPHA if _halo else 1.0
	for i in points.size():
		var p := points[i]
		var tangent := (points[mini(i + 1, last)] - points[maxi(i - 1, 0)]).normalized()
		var side := tangent.cross(_eye - p).normalized() * widths[i] * wide * 0.5
		var l := p - side
		var r := p + side
		var c := Color(color, color.a * alphas[i] * faint)
		if i > 0:
			along += p.distance_to(points[i - 1])
			_vert(prev_l, prev_u, 0.0, prev_c)
			_vert(prev_r, prev_u, 1.0, prev_c)
			_vert(r, along, 1.0, c)
			_vert(prev_l, prev_u, 0.0, prev_c)
			_vert(r, along, 1.0, c)
			_vert(l, along, 0.0, c)
		prev_l = l
		prev_r = r
		prev_u = along
		prev_c = c


func _vert(at: Vector3, u: float, v: float, color: Color) -> void:
	_im.surface_set_color(color)
	_im.surface_set_uv(Vector2(u, v))
	_im.surface_set_uv2(Vector2.ZERO)
	_im.surface_add_vertex(at)
