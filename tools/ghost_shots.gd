extends SceneTree
## For each flagged collider (ghost.json from ghost_walls.gd): the view from
## player height 5 m out, plain and with the collider tinted red, as rows of
## a contact sheet (ROWS per sheet).
##   xvfb-run -a -s "-screen 0 1280x2160x24" godot --rendering-driver opengl3 --path . --resolution 1280x2160 \\
##       --script res://tools/ghost_shots.gd -- res://scenes/levels/<id>.tscn out.json <out prefix> [first] [count]

const ROWS := 6
const TILE := Vector2i(640, 360)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var args := OS.get_cmdline_user_args()
	var scene := load(args[0]) as PackedScene
	var items: Array = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	var prefix := args[2]
	var first := int(args[3]) if args.size() > 3 else 0
	var count := int(args[4]) if args.size() > 4 else items.size()
	items = items.slice(first, first + count)
	var sheet_i := 0
	var i := 0
	while i < items.size():
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 0)
		grid.add_theme_constant_override("v_separation", 0)
		root.add_child(grid)
		var batch := items.slice(i, i + ROWS)
		for item in batch:
			for tinted in [false, true]:
				_tile(grid, scene, item, tinted)
		for f in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s_%d.png" % [prefix, sheet_i])
		print("[shots] %s_%d.png: %s" % [prefix, sheet_i, ", ".join(batch.map(func(e): return String(e["body"]).get_file()))])
		grid.queue_free()
		await process_frame
		sheet_i += 1
		i += ROWS
	quit()


func _tile(grid: GridContainer, scene: PackedScene, item: Dictionary, tinted: bool) -> void:
	var holder := SubViewportContainer.new()
	holder.custom_minimum_size = TILE
	grid.add_child(holder)
	var vp := SubViewport.new()
	vp.size = TILE
	vp.own_world_3d = true
	holder.add_child(vp)
	var level := scene.instantiate()
	# No run: the director would spawn a player, a HUD and its own camera.
	var director := level.get_node_or_null("RunDirector")
	if director:
		level.remove_child(director)
		director.free()
	vp.add_child(level)
	var body := level.get_node(NodePath(item["body"])) as StaticBody3D
	var shapes: Array[CollisionShape3D] = []
	for c in body.get_children():
		if c is CollisionShape3D:
			shapes.append(c)
	var at := Vector3(item["at"][0], item["at"][1], item["at"][2])
	var out := at - body.global_position
	if item.has("dir"):
		out = Vector3(item["dir"][0], 0, item["dir"][2])
	out.y = 0.0
	out = out.normalized() if out.length() > 0.01 else Vector3.BACK
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.05
	vp.add_child(cam)
	var eye := at + out * 5.0
	eye.y = at.y + 0.6
	cam.look_at_from_position(eye, Vector3(at.x, at.y, at.z))
	cam.current = true
	var label := Label.new()
	label.text = "%s  %s" % [String(item["body"]).get_file(), str(item["at"])] if not tinted else "collider (red)"
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	holder.add_child(label)
	if tinted:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1, 0.1, 0.1, 0.45)
		for cs in shapes:
			var mi := MeshInstance3D.new()
			if cs.shape is BoxShape3D:
				var bm := BoxMesh.new()
				bm.size = (cs.shape as BoxShape3D).size
				mi.mesh = bm
			else:
				var cm := CylinderMesh.new()
				cm.top_radius = (cs.shape as CylinderShape3D).radius
				cm.bottom_radius = cm.top_radius
				cm.height = (cs.shape as CylinderShape3D).height
				mi.mesh = cm
			mi.material_override = mat
			level.add_child(mi)
			mi.global_transform = cs.global_transform
