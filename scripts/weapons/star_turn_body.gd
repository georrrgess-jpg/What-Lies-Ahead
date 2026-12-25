class_name StarTurnBody
extends Node3D
## One of the Star Turn's six glass planets as it is drawn in the world: the
## planet in flight (StarTurnPlanet) and the moon it becomes (StarTurnMoon).
##
## Each is a different body, as on the rifle (art/blender/build_weapons_star_turn.py):
## a banded giant, an ocean world with a moonlet of its own, a lava world, a
## teal world in a tilted halo, a jade world with a polar cap, a cratered
## pearl. The ball is unshaded glass (art/shaders/star_turn_body.gdshader)
## inside a soft additive halo, so it reads as a light with the glow effect
## off too; the halo follows Settings.flash_scale().

const SHADER := "res://art/shaders/star_turn_body.gdshader"
## Per planet, in firing order: the body's colour, its markings, and its
## light (halo, trail, sparks).
const LOOKS := [
	[Color(1.0, 0.76, 0.42), Color(0.78, 0.39, 0.18), Color(1.0, 0.78, 0.4)],
	[Color(0.25, 0.55, 1.0), Color(0.95, 0.98, 1.0), Color(0.4, 0.66, 1.0)],
	[Color(0.23, 0.09, 0.08), Color(1.0, 0.48, 0.12), Color(1.0, 0.5, 0.16)],
	[Color(0.21, 0.85, 0.77), Color(0.75, 0.97, 0.93), Color(0.35, 0.92, 0.82)],
	[Color(0.25, 0.83, 0.49), Color(0.95, 1.0, 0.95), Color(0.4, 0.95, 0.56)],
	[Color(0.85, 0.8, 1.0), Color(0.55, 0.47, 0.78), Color(0.84, 0.78, 1.0)],
]
## The halo: its width in body radii and its opacity at full flashes.
const HALO_SIZE := 5.0
const HALO_ALPHA := 0.42
## Spin (rad/s), the tilted halo of planet 3 and the moonlet of planet 1
## (its orbit in body radii and its turns per second).
const SPIN := 5.0
const RING_PLANET := 3
const MOONLET_PLANET := 1
const MOONLET_ORBIT := 1.75
const MOONLET_TURNS := 1.4
## A trail is drawn in pieces of this many steps, each a little thinner and fainter.
const TRAIL_PIECE := 4

## Which planet (0-5, firing order) and its radius (m).
var index := 0
var radius := 0.1
## 1 = solid, 0 = gone (the ball thins out, the halo and extras dim).
var fade := 1.0:
	set(value):
		fade = clampf(value, 0.0, 1.0)
		_apply_fade()
## Extra size on top of `radius` (a moon squeezed against a wall shrinks).
var size := 1.0:
	set(value):
		size = value
		scale = Vector3.ONE * maxf(0.001, radius * size)

var _ball: MeshInstance3D
var _ball_mat: ShaderMaterial
var _halo: MeshInstance3D
var _halo_mat: StandardMaterial3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _moonlet: MeshInstance3D
var _age := 0.0

static var _sphere: SphereMesh
static var _quad: QuadMesh
static var _torus: TorusMesh
static var _halo_tex: GradientTexture2D


## The body of planet `planet_index` with radius `body_radius` (add it to a node).
static func make(planet_index: int, body_radius: float) -> StarTurnBody:
	var b := StarTurnBody.new()
	b.index = posmod(planet_index, LOOKS.size())
	b.radius = body_radius
	return b


## The light of planet `planet_index` (its trail and sparks).
static func light(planet_index: int) -> Color:
	return LOOKS[posmod(planet_index, LOOKS.size())][2]


## Draws a tapering, fading trail of light through `points` (world space,
## newest first) into `im`: `width` at the head and at the tail (m), `color`
## at the head. With `near` set, the trail thins out between near.x and
## near.y metres from the `eye` (a moon passing the camera).
static func draw_trail(im: ImmediateMesh, points: PackedVector3Array, width: Vector2, color: Color, eye: Vector3, near := Vector2.ZERO) -> void:
	WeaponFx.begin_ribbons(im, WeaponFx.ribbon_material())
	var last := points.size() - 1
	var i := 0
	while i < last and color.a > 0.003:
		var end := mini(i + TRAIL_PIECE, last)
		var f := float(i) / float(last)
		var c := color
		c.a *= pow(1.0 - f, 1.4)
		if near.y > 0.0:
			c.a *= smoothstep(near.x, near.y, eye.distance_to(points[i]))
		WeaponFx.add_ribbon(im, points.slice(i, end + 1), lerpf(width.x, width.y, f), c, eye)
		i = end
	WeaponFx.end_ribbons(im)


func _ready() -> void:
	_shared_meshes()
	var look: Array = LOOKS[index]
	_ball_mat = ShaderMaterial.new()
	_ball_mat.shader = load(SHADER)
	_ball_mat.set_shader_parameter("base", look[0])
	_ball_mat.set_shader_parameter("accent", look[1])
	_ball_mat.set_shader_parameter("pattern", index)
	_ball = _part(_sphere, _ball_mat)
	_halo_mat = _light_material(look[2])
	_halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_halo_mat.billboard_keep_scale = true
	_halo_mat.albedo_texture = _halo_tex
	_halo = _part(_quad, _halo_mat)
	_halo.scale = Vector3.ONE * HALO_SIZE
	if index == RING_PLANET:
		_ring_mat = _light_material(Color(1.0, 0.92, 0.66))
		_ring = _part(_torus, _ring_mat)
		_ring.scale = Vector3(1.0, 0.12, 1.0)
		_ring.rotation = Vector3(deg_to_rad(24.0), 0.0, deg_to_rad(12.0))
	elif index == MOONLET_PLANET:
		var m := ShaderMaterial.new()
		m.shader = load(SHADER)
		m.set_shader_parameter("base", Color(1.0, 0.95, 0.76))
		m.set_shader_parameter("accent", Color(0.8, 0.72, 0.5))
		m.set_shader_parameter("pattern", 5)
		_moonlet = _part(_sphere, m)
		_moonlet.scale = Vector3.ONE * 0.28
	size = size
	_apply_fade()


func _process(delta: float) -> void:
	_age += delta
	if Settings.reduce_motion():
		return
	_ball.rotate_y(SPIN * delta)
	if _moonlet:
		var a := _age * TAU * MOONLET_TURNS
		_moonlet.position = Vector3(cos(a), 0.25 * sin(a), sin(a)) * MOONLET_ORBIT


func _apply_fade() -> void:
	if _ball_mat == null:
		return
	_ball_mat.set_shader_parameter("fade", fade)
	_halo_mat.albedo_color.a = HALO_ALPHA * fade * lerpf(0.4, 1.0, Settings.flash_scale())
	if _ring_mat:
		_ring_mat.albedo_color.a = 0.9 * fade
	if _moonlet:
		_moonlet.visible = fade > 0.5


func _part(mesh: Mesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## An unshaded additive material in `color` (the halo, the ring).
static func _light_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	return m


static func _shared_meshes() -> void:
	if _sphere:
		return
	_sphere = SphereMesh.new()
	_sphere.radius = 1.0
	_sphere.height = 2.0
	_sphere.radial_segments = 20
	_sphere.rings = 10
	_quad = QuadMesh.new()
	_quad.size = Vector2.ONE
	_torus = TorusMesh.new()
	_torus.inner_radius = 1.3
	_torus.outer_radius = 1.75
	_torus.rings = 28
	_torus.ring_segments = 6
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.0)])
	_halo_tex = GradientTexture2D.new()
	_halo_tex.gradient = grad
	_halo_tex.fill = GradientTexture2D.FILL_RADIAL
	_halo_tex.fill_from = Vector2(0.5, 0.5)
	_halo_tex.fill_to = Vector2(1.0, 0.5)
	_halo_tex.width = 128
	_halo_tex.height = 128
