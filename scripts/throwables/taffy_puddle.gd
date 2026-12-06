class_name TaffyPuddle
extends Node3D
## The Taffy Snare's splat: a glossy pink-and-white puddle of taffy with
## stretched strands, splash_radius wide. A zombie that steps in is stuck
## fast for root_time (heavier ones less, by EnemyData.mass; an alpha half
## as long), then wades at `slow` of its speed while it stands in it. It sets
## after effect_time and shrinks away. At most MAX_LIVE at once.

const MAX_LIVE := 3
const SCAN := 0.1
const BLOBS := 7

static var _live: Array[TaffyPuddle] = []
static var _disc: CylinderMesh
static var _blob: SphereMesh
static var _mats := {}

var data: ThrowableData
var _age := 0.0
var _scan := 0.0
var _inside: Array[Zombie] = []
var _rooted := {}


## Drops a puddle on the floor under `at` (nothing with no floor close below).
static func spawn(parent: Node, at: Vector3, t: ThrowableData) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var space := (parent as Node3D).get_world_3d().direct_space_state if parent is Node3D else null
	if space == null:
		return
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 3.0, WeaponController.MASK_WORLD))
	if hit.is_empty():
		return
	if _live.size() >= MAX_LIVE:
		_live.pop_front().queue_free()
	var p := TaffyPuddle.new()
	p.data = t
	parent.add_child(p)
	p.global_position = Vector3(hit["position"]) + Vector3.UP * 0.02
	p._build()
	_live.append(p)


func _build() -> void:
	if _disc == null:
		_disc = CylinderMesh.new()
		_disc.top_radius = 1.0
		_disc.bottom_radius = 1.0
		_disc.height = 0.03
		_disc.radial_segments = 28
		_disc.rings = 1
		_blob = SphereMesh.new()
		_blob.radius = 1.0
		_blob.height = 2.0
		_blob.radial_segments = 12
		_blob.rings = 6
		_mats["pink"] = _mat(Color(1.0, 0.45, 0.78), 0.35)
		_mats["white"] = _mat(Color(1.0, 0.93, 0.97), 0.15)
	var r := data.splash_radius
	var disc := _part(_disc, _mats["pink"])
	disc.scale = Vector3(r * 0.95, 1.0, r * 0.85)
	disc.rotation.y = randf() * TAU
	for i in BLOBS:
		var blob := _part(_blob, _mats["white"] if i % 2 == 0 else _mats["pink"])
		var a := TAU * i / BLOBS + randf() * 0.5
		var d := randf_range(0.2, 0.8) * r
		var size := randf_range(0.22, 0.4)
		blob.position = Vector3(cos(a) * d, 0.01, sin(a) * d)
		blob.scale = Vector3(size, size * 0.22, size * randf_range(0.7, 1.3))
		blob.rotation.y = randf() * TAU
	# Pulled strands rising off the middle.
	for i in 4:
		var strand := _part(_blob, _mats["white"])
		var a := TAU * i / 4 + randf() * 0.6
		strand.position = Vector3(cos(a) * r * 0.25, 0.12, sin(a) * r * 0.25)
		strand.scale = Vector3(0.05, 0.16, 0.05)
		strand.rotation = Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4))
	scale = Vector3(0.2, 1.0, 0.2)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.12, 1.0, 1.12), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_SINE)
	WeaponFx.burst(get_parent(), global_position + Vector3.UP * 0.2, Vector3.UP, [Color(1.0, 0.45, 0.78), Color.WHITE], 18, 4.0, 0.5, 0.07)


func _mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.25
	m.clearcoat_enabled = true
	return m


func _part(mesh: Mesh, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= data.effect_time:
		queue_free()
		return
	_scan -= delta
	if _scan <= 0.0:
		_scan = SCAN
		_find_inside()
	for z in _inside:
		if not is_instance_valid(z) or z.is_dead():
			continue
		var s := ThrowStatus.of(z)
		if not _rooted.has(z):
			_rooted[z] = true
			var hold := data.root_time / sqrt(maxf(1.0, z.data.mass))
			s.root(hold * (0.5 if z.rank != &"" else 1.0))
		s.slow_to(lerpf(1.0, data.slow, 1.0 / sqrt(maxf(1.0, z.data.mass))))
	var left := clampf((data.effect_time - _age) / 0.6, 0.0, 1.0)
	if left < 1.0:
		scale = Vector3(left, 1.0, left)


func _find_inside() -> void:
	_inside.clear()
	for node in get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z.is_dead():
			continue
		var d := z.global_position - global_position
		if absf(d.y) < 1.2 and Vector2(d.x, d.z).length() < data.splash_radius * scale.x + z.data.capsule_radius * 0.5:
			_inside.append(z)


func _exit_tree() -> void:
	_live.erase(self)
