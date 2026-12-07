extends RefCounted
## Kaleidoscope viewmodel motion (WeaponData.view_script). The kaleidoscope
## tube (Tube) drifts round slowly at rest and whirls on every shot, its
## jewels (Facet0..5) flaring as it does. The cartridge drum (Cell) is the
## magazine: its marbles (Marble0..4) go one a shot, and the drum turns a
## fifth of a turn (with a little overshoot) to bring the next one under the
## bore. The trigger (Trigger) pulls on every shot.
##
## Inspect: the cannon shows its flank and top, then comes up to the eye to
## peer down the tube while the tube is turned and the jewels twinkle;
## rarely (BLOOM_CHANCE) the kaleidoscope's pattern blooms open in the
## eyepiece (a mandala of the nova's shader) as it turns.

const MARBLES := 5
const FACETS := 6
## Tube turn rates (rad/s): idle drift (it stops while aiming, so the tube
## holds still under the sight), the whirl a shot adds (it dies away at
## SPIN_DECAY per second), and the turn while it is peered down.
const SPIN_IDLE := 0.35
const SPIN_SHOT := 22.0
const SPIN_DECAY := 2.6
const SPIN_PEER := 2.4
## The drum's spring toward its next step (1/s), and one step.
const DRUM_RATE := 18.0
const DRUM_STEP := TAU / MARBLES
## How much the jewels swell on a shot.
const FACET_FLARE := 0.5
const TRIGGER_TIME := 0.12
const INSPECT_LENGTH := 3.6
## Inspect poses (see WeaponInspect.POSES): the right flank, the top, then up
## to the eye to peer down the tube.
const INSPECT_POSES := [
	[0.0, Vector3(0.14, -0.14, -0.62), Vector3(2.0, 24.0, -6.0)],
	[0.18, Vector3(0.07, -0.09, -0.54), Vector3(6.0, 64.0, -12.0)],
	[0.36, Vector3(0.06, -0.1, -0.53), Vector3(36.0, 22.0, -4.0)],
	[0.56, Vector3(0.0, -0.05, -0.44), Vector3(0.0, 0.0, 0.0)],
	[0.8, Vector3(0.0, -0.05, -0.43), Vector3(0.0, 0.0, 10.0)],
	[1.0, Vector3(0.14, -0.15, -0.62), Vector3(6.0, 4.0, 0.0)],
]
## The share of the inspect spent peering down the tube.
const PEER := Vector2(0.52, 0.84)
const BLOOM_CHANCE := 0.15
## The bloom: its size in the eyepiece (model units) at full, and its turn
## over the peer (turns).
const BLOOM_SIZE := 0.16
const BLOOM_TURNS := 0.45
const BLOOM_SHADER := "res://art/shaders/kaleidoscope_nova.gdshader"
## The eyepiece lens in the model's space (art/blender/build_weapons_kaleidoscope.py).
const EYEPIECE := Vector3(0.0, 0.062, 0.103)

var _tube: Node3D
var _drum: Node3D
var _trigger: Node3D
var _marbles: Array[Node3D] = []
var _facets: Array[Node3D] = []
var _tube_angle := 0.0
var _drum_angle := 0.0
var _drum_speed := 0.0
var _since_shot := 10.0
var _peering := false
var _rare := false
var _bloom: MeshInstance3D
var _bloom_mat: ShaderMaterial
var _twinkle := 0.0


func setup(v: WeaponView) -> void:
	for part in ["Tube", "Trigger"]:
		v.register_part(part)
	_tube = v.part("Tube")
	_drum = v.part("Cell")
	_trigger = v.part("Trigger")
	for i in MARBLES:
		v.register_part("Marble%d" % i)
		_marbles.append(v.part("Marble%d" % i))
	for i in FACETS:
		v.register_part("Facet%d" % i)
		_facets.append(v.part("Facet%d" % i))
	_drum_angle = _drum_target(v)


func fired(_v: WeaponView) -> void:
	_since_shot = 0.0


func event(_v: WeaponView, _event_name: StringName) -> void:
	pass


func update(v: WeaponView, delta: float) -> void:
	_since_shot += delta
	if v.is_reloading():
		_drum_angle = 0.0
		_drum_speed = 0.0
		return
	var aim := v.player.ads if v.player else 0.0
	var rate := SPIN_PEER if _peering else SPIN_IDLE * (1.0 - aim) + SPIN_SHOT * exp(-SPIN_DECAY * _since_shot)
	_tube_angle = wrapf(_tube_angle + rate * delta, 0.0, TAU)
	if _tube:
		_tube.transform = v.rest_transform("Tube") * Transform3D(Basis(Vector3.FORWARD, _tube_angle), Vector3.ZERO)
	var flare := FACET_FLARE * exp(-6.0 * _since_shot)
	_twinkle += delta
	for i in _facets.size():
		if _facets[i] == null:
			continue
		var k := flare
		if _peering:
			k += 0.35 * maxf(0.0, sin(_twinkle * 7.0 + i * 1.7))
		_facets[i].transform = v.rest_transform("Facet%d" % i).scaled_local(Vector3.ONE * (1.0 + k))
	_pose_drum(v, delta)
	if _trigger:
		var t := sin(clampf(_since_shot / TRIGGER_TIME, 0.0, 1.0) * PI)
		_trigger.transform = v.rest_transform("Trigger") * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-20.0 * t)), Vector3.ZERO)


## The marbles still loaded show; the drum springs round to the next one.
func _pose_drum(v: WeaponView, delta: float) -> void:
	var loaded := _loaded(v)
	for i in _marbles.size():
		if _marbles[i]:
			_marbles[i].visible = i >= MARBLES - loaded
	if _drum == null:
		return
	var want := _drum_target(v)
	# A damped spring: it swings a little past the step and settles.
	_drum_speed += ((want - _drum_angle) * DRUM_RATE * DRUM_RATE - _drum_speed * DRUM_RATE * 1.1) * delta
	_drum_angle += _drum_speed * delta
	_drum.transform = v.rest_transform("Cell") * Transform3D(Basis(Vector3.FORWARD, _drum_angle), Vector3.ZERO)


## The drum's turn that brings the next loaded marble under the bore.
func _drum_target(v: WeaponView) -> float:
	return -DRUM_STEP * (MARBLES - _loaded(v))


func _loaded(v: WeaponView) -> int:
	var p := v.player
	if p == null or p.weapons == null or p.weapons.current != v.data:
		return MARBLES
	return clampi(p.weapons.magazine(), 0, MARBLES)


# --- inspect -------------------------------------------------------------------

func inspect_length() -> float:
	return INSPECT_LENGTH


func inspect_poses() -> Array:
	return INSPECT_POSES


func inspect_start(v: WeaponView) -> void:
	_rare = v.inspect_rare(BLOOM_CHANCE)
	_peering = false


func inspect(v: WeaponView, t: float) -> void:
	var u := t / INSPECT_LENGTH
	var was := _peering
	_peering = u > PEER.x and u < PEER.y
	if _peering and not was:
		Sfx.play(&"kd_glint", -12.0, 1.3)
		if _rare:
			_show_bloom(v)
	if _bloom and is_instance_valid(_bloom):
		var k := clampf((u - PEER.x) / (PEER.y - PEER.x), 0.0, 1.0)
		var open := sin(k * PI)
		_bloom.visible = open > 0.01
		_bloom.scale = Vector3.ONE * BLOOM_SIZE * (0.15 + 0.85 * sqrt(open))
		_bloom_mat.set_shader_parameter("progress", 0.25 * (1.0 - open))
		_bloom_mat.set_shader_parameter("spin", k * BLOOM_TURNS * TAU)


func inspect_end(_v: WeaponView) -> void:
	_peering = false
	if _bloom and is_instance_valid(_bloom):
		_bloom.queue_free()
	_bloom = null


## The mandala in the eyepiece, facing the eye (built on a rare inspect).
func _show_bloom(v: WeaponView) -> void:
	if v.model == null or (_bloom and is_instance_valid(_bloom)):
		return
	_bloom_mat = ShaderMaterial.new()
	_bloom_mat.shader = load(BLOOM_SHADER)
	_bloom_mat.set_shader_parameter("segments", 12.0)
	_bloom_mat.set_shader_parameter("strength", 0.7)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_bloom = MeshInstance3D.new()
	_bloom.mesh = quad
	_bloom.material_override = _bloom_mat
	_bloom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.model.add_child(_bloom)
	_bloom.position = EYEPIECE + Vector3(0.0, 0.0, 0.004)
	_bloom.scale = Vector3.ONE * 0.001
	Sfx.play(&"kd_nova", -10.0, 1.4)
