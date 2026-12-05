class_name TopLobbed
extends Node3D
## Something the Big Top cast lobs at the player: a Cannon Clown's striped
## shell or one of the Strongman's iron dumbbells. It flies a high arc to the
## spot its BossZone marks, tumbling (a shell trails sparks and smoke), and
## lands exactly as the zone strikes; the zone's burst is the hit. It never
## hurts on its own.

enum Kind { SHELL, DUMBBELL }

const SPIN := 7.0

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _time := 1.0
var _apex := 4.0
var _age := 0.0
var _kind := Kind.SHELL
var _body: Node3D

static var _meshes := {}


## Lobs a `kind` from `from` to `to`, landing after `time` seconds at the top
## of an arc `apex` metres high.
static func throw(parent: Node, from: Vector3, to: Vector3, time: float, apex: float, kind := Kind.SHELL) -> TopLobbed:
	var l := TopLobbed.new()
	l._from = from
	l._to = to
	l._time = maxf(0.2, time)
	l._apex = apex
	l._kind = kind
	parent.add_child(l)
	l.global_position = from
	return l


func _ready() -> void:
	if _meshes.is_empty():
		_make_meshes()
	_body = Node3D.new()
	add_child(_body)
	if _kind == Kind.SHELL:
		_add(_meshes["shell"], Vector3.ZERO)
		_add(_meshes["band"], Vector3.ZERO)
	else:
		_add(_meshes["bar"], Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
		for s: float in [-1.0, 1.0]:
			_add(_meshes["globe"], Vector3(0, 0, s * 0.5))


func _physics_process(delta: float) -> void:
	_age += delta
	var t := clampf(_age / _time, 0.0, 1.0)
	global_position = _from.lerp(_to, t) + Vector3.UP * _apex * 4.0 * t * (1.0 - t)
	_body.rotation.x += SPIN * delta * (1.0 if _kind == Kind.SHELL else 0.6)
	_body.rotation.y += SPIN * 0.4 * delta
	if _kind == Kind.SHELL and randf() < 0.35:
		Fx.impact(get_parent(), global_position, Vector3.UP, Color(1.0, 0.72, 0.3))
	if t >= 1.0:
		Fx.impact(get_parent(), _to + Vector3.UP * 0.3, Vector3.UP, Color(0.75, 0.7, 0.7))
		queue_free()


func _add(mesh: Mesh, pos: Vector3, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(mi)


static func _make_meshes() -> void:
	var stripe := StandardMaterial3D.new()
	stripe.albedo_color = Color(0.84, 0.18, 0.25)
	stripe.roughness = 0.35
	stripe.emission_enabled = true
	stripe.emission = Color(1.0, 0.35, 0.3)
	stripe.emission_energy_multiplier = 0.6
	var cream := StandardMaterial3D.new()
	cream.albedo_color = Color(0.97, 0.92, 0.8)
	cream.roughness = 0.4
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.1, 0.1, 0.13)
	iron.roughness = 0.35
	iron.metallic = 0.6
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.55, 0.56, 0.62)
	steel.roughness = 0.3
	steel.metallic = 0.7
	var shell := SphereMesh.new()
	shell.radius = 0.3
	shell.height = 0.6
	shell.radial_segments = 14
	shell.rings = 7
	shell.material = stripe
	var band := CylinderMesh.new()
	band.top_radius = 0.31
	band.bottom_radius = 0.31
	band.height = 0.14
	band.radial_segments = 14
	band.rings = 1
	band.material = cream
	var bar := CylinderMesh.new()
	bar.top_radius = 0.06
	bar.bottom_radius = 0.06
	bar.height = 1.0
	bar.radial_segments = 8
	bar.rings = 1
	bar.material = steel
	var globe := SphereMesh.new()
	globe.radius = 0.32
	globe.height = 0.64
	globe.radial_segments = 14
	globe.rings = 7
	globe.material = iron
	_meshes = {"shell": shell, "band": band, "bar": bar, "globe": globe}
