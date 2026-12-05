extends SceneTree
## Stills of the throwables' first-person animation, to look at full size
## (tools/dev/check.py's `throwables` suite makes contact sheets of them with
## tools/dev/sheet.py). Needs a renderer:
##
##   xvfb-run -a godot --audio-driver Dummy --rendering-driver opengl3 --path . \
##       --resolution 960x540 --script res://tools/throw_sheet.gd -- <out dir> [--items=a,b] [--gun=<weapon id>]
##
## Writes, per throwable, into <out dir>/<id>/:
##   fov<N>_<k>_<moment>.png  the throw frame by frame at field of view 60, 72
##                            and 100 (ThrowView.seek: the draw from the belt,
##                            the hold, the wind-up, the whip, the release, the
##                            follow-through, the drop), the gun dipping away
##   grip_<pose>_<angle>.png  the hand on the item in each key pose (held,
##                            windup, release) from three angles: from the eye,
##                            from the thumb's side and from below the palm
##
## Script mode compiles this file before the autoloads exist, so it only uses
## untyped references to game classes.

const DATA_DIR := "res://data/throwables"
const WEAPON_VIEW := "res://scripts/player/weapon_view.gd"
const THROW_VIEW := "res://scripts/throwables/throw_view.gd"
const FOVS: Array[int] = [60, 72, 100]
## The hold of the full throw in the frames (seconds THROW is held past the wind-up).
const HOLD := 0.2
const GRIP_SIZE := Vector2i(720, 720)
## Where each grip view looks from (view space, from the item).
const ANGLES := {"eye": Vector3(-0.35, 0.3, 1.0), "thumb": Vector3(-1.0, 0.35, -0.25), "palm": Vector3(0.45, -1.0, -0.35)}

var out_dir := ""
var opts := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.trim_prefix("--").split("=", true, 1)
			opts[kv[0]] = kv[1]
		elif out_dir == "":
			out_dir = a
	create_timer(1500.0).timeout.connect(func(): quit(2))
	_run.call_deferred()


func _run() -> void:
	await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var wanted := String(opts.get("items", "")).split(",", false)
	var gun = load("res://data/weapons/%s.tres" % String(opts.get("gun", "pulse_pistol")))
	var count := 0
	for f in DirAccess.get_files_at(DATA_DIR):
		if not f.ends_with(".tres"):
			continue
		var t = load(DATA_DIR + "/" + f)
		if not wanted.is_empty() and not String(t.id) in wanted:
			continue
		var dir := "%s/%s" % [out_dir, t.id]
		DirAccess.make_dir_recursive_absolute(dir)
		count += await _frames(t, gun, dir)
		count += await _grips(t, gun, dir)
	print("[throwsheet] DONE %d images in %s" % [count, out_dir])
	quit()


## A world to shoot in: sky, light, ground, a few blocks down range.
func _stage() -> Node3D:
	var stage := Node3D.new()
	root.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.66, 0.6, 0.86)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	for spec in [[Vector3(-42, 150, 0), 1.4, Color(1.0, 0.9, 0.78)], [Vector3(-10, -40, 0), 0.5, Color(0.6, 0.8, 1.0)]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = spec[0]
		l.light_energy = spec[1]
		l.light_color = spec[2]
		stage.add_child(l)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.62, 0.42, 0.36)
	ground.material_override = gm
	stage.add_child(ground)
	var cols := [Color(0.9, 0.3, 0.55), Color(0.2, 0.7, 0.68), Color(0.95, 0.75, 0.3), Color(0.5, 0.35, 0.8)]
	for i in 7:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.6, 2.0 + (i % 3), 1.6)
		b.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = cols[i % cols.size()]
		b.material_override = m
		b.position = Vector3((i - 3) * 3.4, bm.size.y * 0.5, -16.0 - (i % 2) * 3.0)
		stage.add_child(b)
	return stage


## The throw frame by frame at each field of view. Returns the images written.
func _frames(t, gun, dir: String) -> int:
	var stage := _stage()
	var cam := Camera3D.new()
	cam.near = 0.02
	cam.position = Vector3(0, 1.62, 0)
	stage.add_child(cam)
	cam.make_current()
	var view: Node3D = load(WEAPON_VIEW).new()
	cam.add_child(view)
	view.show_weapon(gun)
	view.set_process(false)
	view._raise = 0.0
	var throw_view: Node3D = load(THROW_VIEW).new()
	view.add_child(throw_view)
	throw_view.setup(t)
	throw_view.setup_gloves(gun)
	throw_view.set_process(false)
	var rel: float = throw_view.release_time(HOLD)
	var moments := [
		["belt", 0.06], ["draw", 0.14], ["held", throw_view.DRAW_TIME], ["wind", throw_view.DRAW_TIME + throw_view.WIND_TIME * 0.5],
		["wound", rel - throw_view.RELEASE_TIME], ["whip", rel - throw_view.RELEASE_TIME * 0.4], ["release", rel + 0.01],
		["follow", rel + throw_view.FOLLOW_TIME * 0.6], ["drop", rel + throw_view.FOLLOW_TIME + throw_view.OUT_TIME * 0.5],
		["back", rel + throw_view.FOLLOW_TIME + throw_view.OUT_TIME + 0.14],
	]
	var holder: Node3D = view._holder
	var written := 0
	for fov in FOVS:
		cam.fov = fov
		for k in moments.size():
			var m: Array = moments[k]
			throw_view.seek(m[1], HOLD)
			var dip: float = smoothstep(0.0, 1.0, throw_view.dip)
			holder.position = gun.view_position + view.THROW_DIP_POS * dip
			holder.rotation_degrees = gun.view_rotation_degrees + view.THROW_DIP_ROT * dip
			throw_view.visible = m[1] < rel + throw_view.FOLLOW_TIME + throw_view.OUT_TIME
			await _save("%s/fov%d_%02d_%s.png" % [dir, fov, k, m[0]])
			written += 1
	stage.queue_free()
	await process_frame
	return written


## The hand on the item in each key pose from three angles.
func _grips(t, gun, dir: String) -> int:
	var stage := _stage()
	var throw_view: Node3D = load(THROW_VIEW).new()
	stage.add_child(throw_view)
	throw_view.position = Vector3(0, 1.62, 0)
	throw_view.setup(t)
	throw_view.setup_gloves(gun)
	throw_view.set_process(false)
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.near = 0.01
	stage.add_child(cam)
	cam.make_current()
	var size := root.size
	root.size = GRIP_SIZE
	var written := 0
	for pose in throw_view.KEY_POSES:
		throw_view.pose(pose)
		var hand: Node3D = throw_view.model.find_child("ArmRHand", true, false)
		var item: Node3D = throw_view.model.find_child("Item", true, false)
		var aim: Vector3 = item.global_position.lerp(hand.global_position, 0.35)
		for angle in ANGLES:
			var from: Vector3 = aim + (ANGLES[angle] as Vector3).normalized() * 0.42
			cam.look_at_from_position(from, aim, Vector3.UP if absf((ANGLES[angle] as Vector3).normalized().y) < 0.85 else Vector3.FORWARD)
			await _save("%s/grip_%s_%s.png" % [dir, pose, angle])
			written += 1
	root.size = size
	stage.queue_free()
	await process_frame
	return written


func _save(path: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
