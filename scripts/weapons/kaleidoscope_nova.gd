class_name KaleidoscopeNova
extends Node3D
## The Kaleidoscope's burst (KaleidoscopeMarble): a stained-glass mandala
## ring that races out across the floor to the splash radius and turns as it
## fades, a short camera-facing bloom of the same pattern at the burst, a
## soft light that wheels round the spectrum, and a spray of glass glints.
## All of it is additive and dimmed by the flashes setting, so the burst
## reads as colour on the scene rather than a white-out. Visual only.

const SHADER := "res://art/shaders/kaleidoscope_nova.gdshader"
## Seconds the floor ring lives, and the share of it spent racing out.
const RING_LIFE := 0.85
const RING_OUT := 0.3
## Seconds the bloom lives, its radius (m) and how far it sits toward the eye.
const BLOOM_LIFE := 0.22
const BLOOM_RADIUS := 1.1
const BLOOM_TOWARD_EYE := 0.6
## The ring's spin over its life (radians).
const RING_SPIN := 1.6
## The light: energy, range (m) and life (s).
const LIGHT_ENERGY := 2.2
const LIGHT_RANGE := 7.0
const LIGHT_LIFE := 0.35
## How far below the burst the floor is looked for (m, on top of the radius).
const FLOOR_REACH := 1.2
const GLINTS := 26
const GLINT_COLORS := [Color(1.0, 0.23, 0.36), Color(1.0, 0.6, 0.18), Color(1.0, 0.88, 0.29), Color(0.24, 0.86, 0.52),
	Color(0.24, 0.55, 1.0), Color(0.7, 0.36, 1.0), Color(0.85, 0.97, 1.0)]

var radius := 3.0
var _age := 0.0
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _bloom: MeshInstance3D
var _bloom_mat: ShaderMaterial
var _light: OmniLight3D
var _strength := 1.0
var _spin0 := 0.0

static var _plane: PlaneMesh
static var _quad: QuadMesh
static var _shader: Shader


## Bursts at `at` with a ring out to `splash_radius`.
static func spawn(parent: Node, at: Vector3, splash_radius: float) -> KaleidoscopeNova:
	if parent == null or not parent.is_inside_tree():
		return null
	var n := KaleidoscopeNova.new()
	n.radius = splash_radius
	parent.add_child(n)
	n.global_position = at
	n._build()
	return n


func _build() -> void:
	if _shader == null:
		_shader = load(SHADER)
		_plane = PlaneMesh.new()
		_plane.size = Vector2(2.0, 2.0)
		_quad = QuadMesh.new()
		_quad.size = Vector2(2.0, 2.0)
	_strength = lerpf(0.35, 1.0, Settings.flash_scale())
	_spin0 = randf() * TAU
	var level := get_parent() as Node3D
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.2, global_position + Vector3.DOWN * (radius * 0.5 + FLOOR_REACH), 1))
	if not hit.is_empty():
		_ring_mat = _material(false)
		_ring = MeshInstance3D.new()
		_ring.mesh = _plane
		_ring.material_override = _ring_mat
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)
		var normal: Vector3 = hit["normal"]
		var basis := Basis.IDENTITY
		if normal.dot(Vector3.UP) < 0.999:
			basis = Basis(Quaternion(Vector3.UP, normal.normalized()))
		_ring.global_transform = Transform3D(basis, Vector3(hit["position"]) + normal * 0.05)
	_bloom_mat = _material(true)
	_bloom = MeshInstance3D.new()
	_bloom.mesh = _quad
	_bloom.material_override = _bloom_mat
	_bloom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bloom)
	var cam := get_viewport().get_camera_3d()
	if cam:
		var to_eye := cam.global_position - global_position
		_bloom.global_position = global_position + to_eye.normalized() * minf(BLOOM_TOWARD_EYE, to_eye.length() * 0.5)
	_light = OmniLight3D.new()
	_light.omni_range = LIGHT_RANGE
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	add_child(_light)
	WeaponFx.burst(level, global_position, Vector3.UP, GLINT_COLORS, GLINTS, 7.0, 0.55, 0.05, 160.0, Vector3(0, -12.0, 0))
	_update()


func _material(billboard: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("billboard", billboard)
	m.set_shader_parameter("segments", 12.0 if not billboard else 8.0)
	m.set_shader_parameter("strength", _strength * (0.55 if billboard else 1.0))
	return m


func _process(delta: float) -> void:
	_age += delta
	if _age >= RING_LIFE:
		queue_free()
		return
	_update()


func _update() -> void:
	var t := _age / RING_LIFE
	if _ring:
		var out := 1.0 - pow(1.0 - clampf(_age / (RING_LIFE * RING_OUT), 0.0, 1.0), 3.0)
		_ring.scale = Vector3.ONE * radius * lerpf(0.2, 1.0, out)
		_ring_mat.set_shader_parameter("progress", t)
		_ring_mat.set_shader_parameter("spin", _spin0 + RING_SPIN * t)
	var b := clampf(_age / BLOOM_LIFE, 0.0, 1.0)
	_bloom.visible = b < 1.0
	if _bloom.visible:
		_bloom.scale = Vector3.ONE * BLOOM_RADIUS * lerpf(0.3, 1.0, sqrt(b))
		_bloom_mat.set_shader_parameter("progress", b)
		_bloom_mat.set_shader_parameter("spin", _spin0 - 2.0 * b)
	var l := clampf(_age / LIGHT_LIFE, 0.0, 1.0)
	_light.light_energy = LIGHT_ENERGY * _strength * pow(1.0 - l, 2.0)
	_light.light_color = Color.from_hsv(fposmod(_spin0 / TAU + l * 0.8, 1.0), 0.55, 1.0)
