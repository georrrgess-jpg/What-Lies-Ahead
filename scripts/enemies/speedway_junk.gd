class_name SpeedwayJunk
extends EnemyProjectile
## A Grease Monkey's thrown junk: a spinning tyre (a slow, heavy lob) or a
## spanner (a fast, flat throw). An EnemyProjectile with its own tumbling
## model in place of the glowing ball, and a dull clank where it lands.

enum Kind { TYRE, SPANNER }

## Tumble rate (radians per second).
const SPIN := 11.0

var kind := Kind.TYRE
var _model: Node3D

static var _tyre_mesh: TorusMesh
static var _rim_mesh: CylinderMesh
static var _bar_mesh: BoxMesh
static var _jaw_mesh: TorusMesh


## Throws one piece of junk at `target_position` (see EnemyProjectile.launch).
static func hurl(parent: Node, from: Vector3, target_position: Vector3, speed: float, dmg: float,
		what: Kind, arc: float, shooter: Node3D) -> SpeedwayJunk:
	var p := SpeedwayJunk.new()
	p.kind = what
	p.damage = dmg
	p.color = Color(1.0, 0.55, 0.15) if what == Kind.TYRE else Color(0.75, 0.85, 1.0)
	p.radius = 0.42 if what == Kind.TYRE else 0.28
	p.source = shooter
	var to := target_position - from
	if arc > 0.0:
		p.gravity = 18.0 * arc
		var flat := Vector3(to.x, 0.0, to.z)
		var t := maxf(0.35, flat.length() / speed)
		p.velocity = flat / t
		p.velocity.y = (to.y + 0.5 * p.gravity * t * t) / t
	else:
		p.velocity = to.normalized() * speed
	parent.add_child(p)
	p.global_position = from
	return p


## The model, rolling about its local X axis (also held in the thrower's
## hands during the wind-up).
static func make_model(what: Kind) -> Node3D:
	_make_meshes()
	var root := Node3D.new()
	if what == Kind.TYRE:
		var tyre := MeshInstance3D.new()
		tyre.mesh = _tyre_mesh
		tyre.rotation.z = PI * 0.5
		root.add_child(tyre)
		var rim := MeshInstance3D.new()
		rim.mesh = _rim_mesh
		rim.rotation.z = PI * 0.5
		root.add_child(rim)
	else:
		var bar := MeshInstance3D.new()
		bar.mesh = _bar_mesh
		root.add_child(bar)
		for s in [-1.0, 1.0]:
			var jaw := MeshInstance3D.new()
			jaw.mesh = _jaw_mesh
			jaw.position = Vector3(0.0, 0.0, 0.3 * s)
			root.add_child(jaw)
	for child in root.get_children():
		(child as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


func _ready() -> void:
	super._ready()
	_mesh.visible = false
	_model = make_model(kind)
	add_child(_model)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if flat.length() > 0.1:
		_model.basis = Basis.looking_at(flat, Vector3.UP)


func _process(delta: float) -> void:
	_model.rotate_object_local(Vector3.RIGHT, -SPIN * delta * (0.6 if kind == Kind.TYRE else 1.0))


func _pop(at: Vector3) -> void:
	Fx.impact(get_parent(), at, Vector3.UP, color)
	Sfx.play_at(&"speedway_junk_clank", at, -2.0, randf_range(0.85, 1.1) * (0.8 if kind == Kind.TYRE else 1.15))
	queue_free()


static func _make_meshes() -> void:
	if _tyre_mesh != null:
		return
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.09, 0.09, 0.1)
	rubber.roughness = 0.85
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(1.0, 0.72, 0.2)
	rim_mat.metallic = 0.6
	rim_mat.roughness = 0.35
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.72, 0.76, 0.82)
	steel.metallic = 0.8
	steel.roughness = 0.3
	_tyre_mesh = TorusMesh.new()
	_tyre_mesh.inner_radius = 0.2
	_tyre_mesh.outer_radius = 0.42
	_tyre_mesh.rings = 18
	_tyre_mesh.ring_segments = 8
	_tyre_mesh.material = rubber
	_rim_mesh = CylinderMesh.new()
	_rim_mesh.top_radius = 0.22
	_rim_mesh.bottom_radius = 0.22
	_rim_mesh.height = 0.16
	_rim_mesh.radial_segments = 12
	_rim_mesh.material = rim_mat
	_bar_mesh = BoxMesh.new()
	_bar_mesh.size = Vector3(0.07, 0.04, 0.55)
	_bar_mesh.material = steel
	_jaw_mesh = TorusMesh.new()
	_jaw_mesh.inner_radius = 0.05
	_jaw_mesh.outer_radius = 0.1
	_jaw_mesh.rings = 10
	_jaw_mesh.ring_segments = 6
	_jaw_mesh.material = steel
