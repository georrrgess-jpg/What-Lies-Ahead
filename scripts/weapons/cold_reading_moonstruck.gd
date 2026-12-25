class_name ColdReadingMoonstruck
extends Node3D
## The Cold Reading's Moon on one zombie (a child of it, made on first use).
## A moonstruck zombie stops where it is, its attack interrupted, and stands
## swaying under a pale crescent for the Moon's time, then walks on. A heavy
## is only slowed (it keeps its attacks); a boss is not affected at all. A
## zombie cannot be struck again until `immune` seconds after the Moon took
## it, so a pack is never held for good.
##
## It holds the zombie the way a throwable does (ThrowStatus): a behaviour at
## the front of the zombie's list takes the frame and keeps it still.

const NODE_NAME := "Moonstruck"
const MOON := Color(0.84, 0.92, 1.0)
const MOON_EDGE := Color(0.13, 0.1, 0.36)
## The sway of the body (radians, cycles a second) and how soon it settles into it.
const SWAY := 0.085
const SWAY_RATE := 2.3
const SETTLE := 0.4
## The crescent: how far over the head it floats, how wide it is (metres) and
## how wide its dark edge is (a share of its width).
const MARK_LIFT := 0.36
const MARK_SIZE := 0.56
const MARK_EDGE := 0.035

var zombie: Zombie
var _left := 0.0
var _immune := 0.0
var _slow := 0.0
var _time := 0.0
var _idle := 0.0
var _rest := Vector3.ZERO
var _hold: Hold
var _mark: MeshInstance3D

static var _mark_mesh: ArrayMesh
static var _mark_mat: StandardMaterial3D


## The behaviour that holds a moonstruck zombie's frame.
class Hold:
	extends EnemyBehaviour

	var status: ColdReadingMoonstruck

	func on_physics(z: Zombie, _delta: float) -> bool:
		return status != null and is_instance_valid(status) and status.drive(z)


## Strikes `z` for `seconds`; it cannot be struck again for `immune` seconds
## from now. A heavy keeps `heavy_slow` of its speed instead of standing
## still. Returns false when it did nothing (a boss, or still immune).
static func cast(z: Zombie, seconds: float, immune: float, heavy_slow: float) -> bool:
	if not is_instance_valid(z) or z.is_dead() or z.rank == Zombie.RANK_BOSS:
		return false
	var m := z.get_node_or_null(NODE_NAME) as ColdReadingMoonstruck
	if m == null:
		m = ColdReadingMoonstruck.new()
		m.name = NODE_NAME
		m.zombie = z
		z.add_child(m)
	if m._immune > 0.0:
		return false
	m._begin(seconds, immune, heavy_slow if z.data.heavy else 0.0)
	return true


## True while `z` is moonstruck.
static func struck(z: Zombie) -> bool:
	var m := z.get_node_or_null(NODE_NAME) as ColdReadingMoonstruck
	return m != null and m._left > 0.0


func _ready() -> void:
	set_physics_process(_left > 0.0)


func _begin(seconds: float, immune: float, slow_share: float) -> void:
	_left = seconds
	_immune = maxf(immune, seconds)
	_slow = slow_share
	_time = 0.0
	_idle = SETTLE
	_rest = zombie.model_root.rotation
	if _slow <= 0.0:
		zombie.interrupt()
	if _hold == null:
		_hold = Hold.new()
		_hold.status = self
	if not zombie.behaviours.has(_hold):
		zombie.behaviours.insert(0, _hold)
	_show_mark(true)
	set_physics_process(true)


## Hold's frame: true when it kept the zombie still itself.
func drive(z: Zombie) -> bool:
	if _left <= 0.0 or z.state == Zombie.State.DEAD or z.state == Zombie.State.EMERGE:
		return false
	if _slow > 0.0:
		z.speed_multiplier *= _slow
		return false
	z.move_with(Vector3.ZERO)
	return true


func _physics_process(delta: float) -> void:
	_immune = maxf(0.0, _immune - delta)
	if _left <= 0.0:
		if _immune <= 0.0:
			set_physics_process(false)
		return
	_left -= delta
	_time += delta
	if zombie.is_dead():
		_left = 0.0
	if _left <= 0.0:
		_release()
		return
	if _slow <= 0.0:
		# A hit staggers it; it settles back into standing.
		_idle -= delta
		if _idle <= 0.0:
			_idle = 0.5
			zombie.play_animation(&"Idle", 0.3)
		var k := smoothstep(0.0, SETTLE, _time) * smoothstep(0.0, 0.3, _left)
		zombie.model_root.rotation = _rest + Vector3(sin(_time * SWAY_RATE * 0.63) * SWAY * 0.5, 0.0, sin(_time * SWAY_RATE) * SWAY) * k
	if _mark:
		var fade := smoothstep(0.0, 0.2, _time) * smoothstep(0.0, 0.3, _left)
		_mark.scale = Vector3.ONE * MARK_SIZE * fade
		_mark.position.y = _mark_height() + sin(_time * 2.0) * 0.03


func _release() -> void:
	zombie.behaviours.erase(_hold)
	zombie.model_root.rotation = _rest
	_show_mark(false)
	if not zombie.is_dead() and _slow <= 0.0:
		zombie.play_animation(zombie.data.move_animation, 0.25)


func _mark_height() -> float:
	return zombie.data.capsule_height * zombie.data.body_scale + MARK_LIFT


func _show_mark(on: bool) -> void:
	if on and _mark == null:
		_mark = MeshInstance3D.new()
		_mark.mesh = _crescent()
		_mark.material_override = _material()
		_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mark)
		_mark.position = Vector3(0.0, _mark_height(), 0.0)
		_mark.scale = Vector3.ONE * 0.001
	if _mark:
		_mark.visible = on


## A crescent moon with two little four-pointed stars beside it, flat, one
## unit wide, each on a dark edge a little bigger than itself (behind it), so
## the mark reads against a pale sky as well as a dark wall.
static func _crescent() -> ArrayMesh:
	if _mark_mesh:
		return _mark_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in 2:
		var grow := MARK_EDGE if layer == 0 else 0.0
		var depth := -0.02 if layer == 0 else 0.0
		st.set_color(MOON_EDGE if layer == 0 else MOON)
		# The crescent: between an outer arc and a smaller circle set to its right.
		var steps := 18
		var middle := Vector2(-0.12, 0.0)
		var inner_centre := middle + Vector2(0.13, 0.05)
		var spread := grow * 120.0
		for i in steps:
			var o: Array[Vector2] = []
			var n: Array[Vector2] = []
			for j in [i, i + 1]:
				var a := deg_to_rad(52.0 - spread + (256.0 + spread * 2.0) * j / steps)
				var b := deg_to_rad(72.0 - spread + (216.0 + spread * 2.0) * j / steps)
				o.append(Vector2.from_angle(a) * (0.36 + grow) + middle)
				n.append(Vector2.from_angle(b) * (0.3 - grow) + inner_centre)
			for p in [o[0], n[0], o[1], o[1], n[0], n[1]]:
				st.add_vertex(Vector3(p.x, p.y, depth))
		for star in [[Vector2(0.3, 0.2), 0.11], [Vector2(0.4, -0.12), 0.07]]:
			var c: Vector2 = star[0]
			var r: float = star[1] + grow * 1.6
			for i in 8:
				var r0 := r if i % 2 == 0 else r * 0.36
				var r1 := r * 0.36 if i % 2 == 0 else r
				st.add_vertex(Vector3(c.x, c.y, depth))
				for p in [c + Vector2.from_angle((i + 1) * TAU / 8.0) * r1, c + Vector2.from_angle(i * TAU / 8.0) * r0]:
					st.add_vertex(Vector3(p.x, p.y, depth))
	_mark_mesh = st.commit()
	return _mark_mesh


## Unlit in the mark's own colours, turned to the camera.
static func _material() -> StandardMaterial3D:
	if _mark_mat == null:
		_mark_mat = StandardMaterial3D.new()
		_mark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mark_mat.vertex_color_use_as_albedo = true
		_mark_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_mark_mat.billboard_keep_scale = true
	return _mark_mat
