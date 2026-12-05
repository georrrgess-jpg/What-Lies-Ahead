class_name GlassSporeCloud
extends Node3D
## The cloud a Spore Bloat bursts into (see GlassSporeBurstBehaviour): a puff
## that hurts once, then a churning pink-green dome with a bright ring on the
## floor marking its edge. While the player stands inside they are slowed
## (GlassSnare.hold) and take a little damage every half second. It thins out
## and frees itself after `cloud_seconds`.

const TICK := 0.5
const COLOR := Color(0.78, 1.0, 0.42)
const EDGE := Color(0.95, 0.4, 0.7)

var radius := 3.6
var burst_damage := 9.0
var cloud_seconds := 5.5
var damage_per_second := 3.0
## Player speed scale inside the cloud.
var slow := 0.5

var _age := 0.0
var _tick := TICK
var _dome: MeshInstance3D
var _ring: MeshInstance3D
var _light: OmniLight3D
var _dome_material: ShaderMaterial
var _ring_material: StandardMaterial3D
var _puffs: MultiMeshInstance3D

static var _sphere: SphereMesh
static var _torus: TorusMesh
static var _puff_mesh: QuadMesh


func _ready() -> void:
	if _sphere == null:
		_sphere = SphereMesh.new()
		_sphere.radius = 1.0
		_sphere.height = 2.0
		_sphere.radial_segments = 20
		_sphere.rings = 10
		_torus = TorusMesh.new()
		_torus.inner_radius = 0.94
		_torus.outer_radius = 1.0
		_torus.rings = 48
		_torus.ring_segments = 6
	_ring_material = StandardMaterial3D.new()
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.albedo_color = EDGE
	_ring = _mesh(_torus, _ring_material)
	_ring.position.y = 0.06
	_ring.scale = Vector3(radius, 0.4, radius)
	_dome_material = ShaderMaterial.new()
	_dome_material.shader = load("res://art/shaders/dune_rad_cloud.gdshader")
	_dome_material.set_shader_parameter("noise_tex", load("res://art/textures/dune_noise.png"))
	_dome_material.set_shader_parameter("core_color", COLOR)
	_dome_material.set_shader_parameter("edge_color", EDGE)
	_dome_material.set_shader_parameter("strength", 0.0)
	_dome = _mesh(_sphere, _dome_material)
	_dome.scale = Vector3(radius, radius * 0.6, radius)
	_puffs = _build_puffs()
	_light = OmniLight3D.new()
	_light.light_color = COLOR
	_light.light_energy = 1.2
	_light.omni_range = radius * 2.0
	_light.position.y = 1.0
	add_child(_light)


## The burst itself, on the first frame (once the cloud has been placed).
func _burst() -> void:
	Sfx.play_at(&"glass_spore_burst", global_position + Vector3.UP, 2.0, randf_range(0.92, 1.06))
	Fx.impact(get_parent(), global_position + Vector3.UP, Vector3.UP, COLOR)
	Fx.impact(get_parent(), global_position + Vector3.UP * 0.6, Vector3.UP, EDGE)
	var player := _player_inside()
	if player:
		player.take_damage(burst_damage, global_position)


## Spores churning inside the dome (billboard puffs).
func _build_puffs() -> MultiMeshInstance3D:
	if _puff_mesh == null:
		_puff_mesh = QuadMesh.new()
		_puff_mesh.size = Vector2(2, 2)
		var m := ShaderMaterial.new()
		m.shader = load("res://art/shaders/dune_vapour.gdshader")
		m.set_shader_parameter("noise_tex", load("res://art/textures/dune_noise.png"))
		m.set_shader_parameter("lit_color", Color(0.85, 1.0, 0.55))
		m.set_shader_parameter("shadow_color", Color(0.6, 0.3, 0.5))
		m.set_shader_parameter("rise", 1.2)
		m.set_shader_parameter("life", 2.6)
		m.set_shader_parameter("size_start", 0.7)
		m.set_shader_parameter("size_end", 1.8)
		m.set_shader_parameter("opacity", 0.38)
		m.set_shader_parameter("drift", Vector3(0.3, 0.0, 0.2))
		_puff_mesh.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _puff_mesh
	mm.instance_count = 10
	for i in mm.instance_count:
		var a := TAU * i / mm.instance_count
		var r := radius * randf_range(0.15, 0.75)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU), Vector3(cos(a) * r, 0.2, sin(a) * r)))
		mm.set_instance_custom_data(i, Color(float(i) / mm.instance_count, randf_range(0.85, 1.15), randf_range(0.8, 1.2), randf_range(0.5, 1.0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-radius - 2.0, -1.0, -radius - 2.0), Vector3(radius * 2.0 + 4.0, 6.0, radius * 2.0 + 4.0))
	add_child(node)
	return node


func _mesh(mesh: Mesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _process(delta: float) -> void:
	if _age == 0.0:
		_burst()
	_age += delta
	var fade := 1.0 - smoothstep(cloud_seconds - 1.0, cloud_seconds, _age)
	_dome_material.set_shader_parameter("strength", smoothstep(0.0, 0.25, _age) * fade)
	_dome.scale = Vector3(radius, radius * 0.6, radius) * lerpf(0.5, 1.0, smoothstep(0.0, 0.3, _age))
	_ring_material.albedo_color = Color(EDGE * (0.7 + 0.3 * sin(_age * 5.0)), 1.0) * fade
	_light.light_energy = 1.2 * fade
	_puffs.visible = fade > 0.3
	var player := _player_inside()
	if player:
		GlassSnare.hold(player, &"spores", slow, 0.25)
	_tick -= delta
	if _tick <= 0.0:
		_tick = TICK
		if player:
			player.take_damage(damage_per_second * TICK, global_position)
	if _age >= cloud_seconds:
		queue_free()


## The player, while they stand inside the cloud (null otherwise).
func _player_inside() -> Player:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or not player.alive:
		return null
	var d := player.global_position - global_position
	return player if Vector2(d.x, d.z).length() <= radius and absf(d.y) < 2.5 else null

