extends SceneTree
## Finds colliders the player bumps into with nothing drawn on them ("ghost
## walls") in a level scene. Every visible mesh (MeshInstance3D and each
## MultiMesh instance) is turned into a trimesh on a private physics layer;
## then each player-blocking box/cylinder is sampled on its sides, at player
## height, where a player could stand next to it, and a sample is "bare" when
## no drawn triangle lies within REACH of it. A collider with half or more of
## its samples bare is listed in <out json> and counted on the last line.
## Run it with a renderer (MultiMesh data is empty under --headless):
##
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/ghost_walls.gd -- res://scenes/levels/<id>.tscn out.json
##
## Then look at each one, plain and tinted red, with tools/ghost_shots.gd.
## Expected entries: a collider the game fills at run time (an Upgrade Bench's
## footprint), a shut gate's blocker, roof caps out of reach. Everything else
## is an invisible wall: fit the collider to the model (build_endless_city.gd
## _fitted_collider) or draw what stops the player (a railing, a cordon).

const VIS_LAYER := 1 << 19
const PLAYER_MASK := 1 | 16
const REACH := 0.35
const STEP := 0.45
const BAND := [0.35, 1.0, 1.65]

var _space: RID
var _out := []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path := args[0]
	var out_path := args[1]
	var level := (load(scene_path) as PackedScene).instantiate()
	root.add_child(level)
	for i in 3:
		await physics_frame
	_space = level.get_world_3d().space
	var tris := 0
	var vis_root := StaticBody3D.new()
	vis_root.collision_layer = VIS_LAYER
	vis_root.collision_mask = 0
	root.add_child(vis_root)
	for node in level.find_children("*", "GeometryInstance3D", true, false):
		if not (node as Node3D).is_visible_in_tree():
			continue
		if node is MeshInstance3D and (node as MeshInstance3D).mesh:
			tris += _add_faces(vis_root, (node as MeshInstance3D).mesh, (node as Node3D).global_transform)
		elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh:
			var mm := (node as MultiMeshInstance3D).multimesh
			if mm.mesh == null:
				continue
			var faces := mm.mesh.get_faces()
			for k in mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count:
				tris += _add_face_array(vis_root, faces, (node as Node3D).global_transform * mm.get_instance_transform(k))
	print("[ghost] visual triangles: %d" % tris)
	for i in 3:
		await physics_frame
	var checked := 0
	for body in level.find_children("*", "StaticBody3D", true, false):
		var sb := body as StaticBody3D
		if sb.collision_layer & PLAYER_MASK == 0:
			continue
		for cs in sb.get_children():
			if not (cs is CollisionShape3D) or (cs as CollisionShape3D).disabled:
				continue
			var shape := (cs as CollisionShape3D).shape
			var xf := (cs as Node3D).global_transform
			if shape is BoxShape3D:
				checked += 1
				_check_box(level, sb, xf, (shape as BoxShape3D).size)
			elif shape is CylinderShape3D:
				checked += 1
				_check_cylinder(level, sb, xf, shape as CylinderShape3D)
	print("[ghost] RESULT colliders checked: %d, flagged: %d -> %s" % [checked, _out.size(), out_path])
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(_out, "  "))
	quit()


func _add_faces(owner: StaticBody3D, mesh: Mesh, xf: Transform3D) -> int:
	return _add_face_array(owner, mesh.get_faces(), xf)


func _add_face_array(owner: StaticBody3D, faces: PackedVector3Array, xf: Transform3D) -> int:
	if faces.is_empty():
		return 0
	var moved := PackedVector3Array()
	moved.resize(faces.size())
	for i in faces.size():
		moved[i] = xf * faces[i]
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(moved)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	owner.add_child(cs)
	return faces.size() / 3


## True when a player could stand at `p` (feet height `p.y`, a floor under it
## and nothing solid in the way).
func _standable(feet: Vector3) -> bool:
	var down := PhysicsRayQueryParameters3D.create(feet + Vector3(0, 0.6, 0), feet + Vector3(0, -1.2, 0), 1)
	var hit := PhysicsServer3D.space_get_direct_state(_space).intersect_ray(down)
	if hit.is_empty():
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.6
	q.shape = cap
	q.collision_mask = PLAYER_MASK
	q.transform = Transform3D(Basis.IDENTITY, (hit["position"] as Vector3) + Vector3(0, 0.85, 0))
	return PhysicsServer3D.space_get_direct_state(_space).intersect_shape(q, 1).is_empty()


func _floor_y(at: Vector3) -> float:
	var down := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0), at + Vector3(0, -1.5, 0), 1)
	var hit := PhysicsServer3D.space_get_direct_state(_space).intersect_ray(down)
	return (hit["position"] as Vector3).y if not hit.is_empty() else INF


func _drawn_near(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = REACH
	q.shape = s
	q.collision_mask = VIS_LAYER
	q.transform = Transform3D(Basis.IDENTITY, p)
	return not PhysicsServer3D.space_get_direct_state(_space).intersect_shape(q, 1).is_empty()


## Samples the four sides of a box: for each column along a side, the floor
## just outside it; if a player can stand there, the side at BAND heights
## above that floor (inside the box's height) is checked for drawn geometry.
func _check_box(level: Node, body: StaticBody3D, xf: Transform3D, size: Vector3) -> void:
	var half := size * 0.5
	var bare := 0
	var total := 0
	var where := Vector3.ZERO
	for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var along := Vector3(side.z, 0, side.x).abs()
		var extent := absf(along.dot(half))
		var depth := absf(side.dot(half))
		var cols := maxi(1, int(ceil(extent * 2.0 / STEP)))
		for c in cols:
			var t := -extent + (c + 0.5) * extent * 2.0 / cols
			var local: Vector3 = side * depth + along * t
			var outside: Vector3 = xf * (local + side * 0.45 - Vector3(0, half.y, 0))
			var out_dir: Vector3 = (xf.basis * side).normalized()
			# The floor beside the box near its bottom.
			var fy := _floor_y(Vector3(outside.x, xf.origin.y - xf.basis.y.length() * half.y + 1.0, outside.z))
			if fy == INF or not _standable(Vector3(outside.x, fy, outside.z)):
				continue
			for h in BAND:
				var y: float = fy + h
				var bottom := (xf * Vector3(0, -half.y, 0)).y
				var top := (xf * Vector3(0, half.y, 0)).y
				if y < bottom or y > top:
					continue
				var p: Vector3 = xf * local
				p.y = y
				total += 1
				if not _drawn_near(p):
					bare += 1
					where = p
	if total >= 2 and bare * 2 >= total:
		_out.append({"body": str(level.get_path_to(body)), "bare": bare, "samples": total, "at": [snappedf(where.x, 0.1), snappedf(where.y, 0.1), snappedf(where.z, 0.1)],
			"size": [snappedf(size.x, 0.01), snappedf(size.y, 0.01), snappedf(size.z, 0.01)], "layer": body.collision_layer})


func _check_cylinder(level: Node, body: StaticBody3D, xf: Transform3D, cyl: CylinderShape3D) -> void:
	var bare := 0
	var total := 0
	var where := Vector3.ZERO
	for k in 8:
		var a := TAU * k / 8.0
		var dir := Vector3(cos(a), 0, sin(a))
		var p0 := xf.origin + dir * cyl.radius
		var fy := _floor_y(Vector3(p0.x, xf.origin.y - cyl.height * 0.5 + 1.0, p0.z) + dir * 0.45)
		if fy == INF:
			continue
		for h in BAND:
			var y: float = fy + h
			if y < xf.origin.y - cyl.height * 0.5 or y > xf.origin.y + cyl.height * 0.5:
				continue
			total += 1
			var p := Vector3(p0.x, y, p0.z)
			if not _drawn_near(p):
				bare += 1
				where = p
	if total >= 2 and bare * 2 >= total:
		_out.append({"body": str(level.get_path_to(body)), "bare": bare, "samples": total, "at": [snappedf(where.x, 0.1), snappedf(where.y, 0.1), snappedf(where.z, 0.1)],
			"size": [cyl.radius, cyl.height], "layer": body.collision_layer})
