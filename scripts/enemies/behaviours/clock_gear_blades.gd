class_name ClockGearBlades
extends BossMove
## The Timekeeper hurls gear blades: it rears back with its arm up (the Throw
## clip, the threat ring), then flings `shots` spinning brass gears in a flat
## fan at the player, one after another `gap` apart. They fly slowly and
## straight (EnemyProjectile), so strafing across the fan dodges them.

@export var shots := 5
@export var gap := 0.12
@export var spread_degrees := 12.0
@export var speed := 13.0
@export var damage := 9.0
@export var size := 0.42
@export var color := Color(1.0, 0.72, 0.3)
@export var release_clip: StringName = &"Throw"
@export var throw_sound: StringName = &"clock_gear_throw"

var _left := 0.0
var _thrown := 0
var _next := 0.0
var _aim := Vector3.FORWARD

static var _gear: ArrayMesh
static var _gear_mat: StandardMaterial3D


func begin(z: Zombie) -> void:
	super.begin(z)
	_left = windup
	_thrown = 0
	_next = 0.0


func tick(z: Zombie, delta: float) -> bool:
	z.move_with(Vector3.ZERO)
	var to := flat_to_target(z)
	z.face_toward(to, delta * 4.0)
	if _left > 0.0:
		_left -= delta
		_aim = to
		return true
	_next -= delta
	if _thrown < shots and _next <= 0.0:
		_next = gap
		_throw(z)
		_thrown += 1
	if _thrown >= shots and _next <= 0.0:
		z.play_animation(z.data.move_animation, 0.25)
		return false
	return true


func cancel(_z: Zombie) -> void:
	_left = 0.0
	_thrown = shots


func is_winding_up() -> bool:
	return _left > 0.0


func _throw(z: Zombie) -> void:
	if _thrown == 0:
		z.play_animation(release_clip, 0.05)
	var k := float(_thrown) - (shots - 1) * 0.5
	var dir := _aim.rotated(Vector3.UP, deg_to_rad(spread_degrees) * k)
	var from := z.global_position + Vector3.UP * 1.7 * z.data.body_scale + dir * 0.9
	var target := from + dir * 30.0
	target.y = z.target.global_position.y + 1.0
	var p := EnemyProjectile.launch(z.get_parent(), from, target, speed, damage * z.damage_scale, color, 0.0, size, z)
	p.life = 3.5
	for child in p.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).visible = false
	var spin := ClockSpinner.new()
	spin.axis = Vector3.UP
	spin.degrees_per_second = 900.0
	p.add_child(spin)
	var blade := MeshInstance3D.new()
	blade.mesh = _gear_mesh()
	blade.scale = Vector3.ONE * size * 2.2
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spin.add_child(blade)
	Sfx.play_at(throw_sound, from, 0.0, randf_range(0.95, 1.1))


## A flat brass gear one unit across (built once, shared).
static func _gear_mesh() -> ArrayMesh:
	if _gear:
		return _gear
	_gear_mat = StandardMaterial3D.new()
	_gear_mat.albedo_color = Color(1.0, 0.78, 0.4)
	_gear_mat.metallic = 0.7
	_gear_mat.roughness = 0.3
	_gear_mat.emission_enabled = true
	_gear_mat.emission = Color(1.0, 0.6, 0.2)
	_gear_mat.emission_energy_multiplier = 1.2
	_gear_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var teeth := 10
	var outline: Array[Vector2] = []
	for i in teeth:
		var a := TAU * i / teeth
		var s := TAU / teeth
		outline.append(Vector2(cos(a), sin(a)) * 0.4)
		outline.append(Vector2(cos(a + s * 0.2), sin(a + s * 0.2)) * 0.5)
		outline.append(Vector2(cos(a + s * 0.45), sin(a + s * 0.45)) * 0.5)
		outline.append(Vector2(cos(a + s * 0.65), sin(a + s * 0.65)) * 0.4)
	for i in outline.size():
		var p0 := outline[i]
		var p1 := outline[(i + 1) % outline.size()]
		for v in [Vector3.ZERO, Vector3(p0.x, 0, p0.y), Vector3(p1.x, 0, p1.y)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	_gear = st.commit()
	_gear.surface_set_material(0, _gear_mat)
	return _gear
