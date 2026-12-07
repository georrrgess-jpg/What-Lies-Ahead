extends RefCounted
## Loop-de-Loop check (a --shot-run script for a level scene): full-size
## stills of the held Loop-de-Loop saved next to <shot> as <shot>_<name>.png,
## and the Lift Hill's numbers printed as "[loop]":
##   rest       at rest, the train full
##   ramp_<t>   the trigger held on the staged zombies (made tough so they
##              last), t seconds in: the bulbs chase faster, the train runs on
##   loop       just after a Loop Round, its neon loop in the air
##   reload_<k> the reload k of the way through
##   inspect / ride   sheets of the inspect and of the rare ride
## The rate is printed every quarter second while the trigger is held.
## Run with the reference zombies staged:
##
##   godot --path . --fixed-fps 30 --resolution 1600x900 -- --shot=ld.png --shot-weapon=loop_de_loop --shot-zombies=1 --shot-hud=0 --shot-run=res://scripts/dev/loop_de_loop_probe.gd

const RAMP_SHOTS := [0.2, 0.6, 1.0, 1.6]
const HOLD := 2.6
const RELOAD_FRAMES := [0.1, 0.25, 0.4, 0.5, 0.62, 0.72, 0.8, 0.9]
const INSPECT_STEP := 0.25
const COLUMNS := 4
const CELL := Vector2i(800, 450)
const CROP := Rect2(0.25, 0.2, 0.75, 0.8)


func run(shot: Node, director: RunDirector) -> void:
	var player := director.player
	var w := player.weapons
	var mode := w.mode as LoopDeLoopMode
	if mode == null:
		print("[loop] the held weapon is not the Loop-de-Loop")
		return
	await shot._wait(30)
	await _save(shot, "rest")
	for z in director.get_tree().get_nodes_in_group("zombies"):
		if z is Zombie:
			(z as Zombie).health = 1.0e6
	player.set_physics_process(true)
	player.controls_enabled = true
	shot._aim_at_nearest(director, player)
	Input.action_press("fire")
	var ticks := 0
	var mag0 := w.magazine()
	var last := mag0
	var shots_at := RAMP_SHOTS.duplicate()
	var loop_saved := false
	var arcs := 0
	while ticks / 30.0 < HOLD:
		await shot.get_tree().process_frame
		ticks += 1
		shot._aim_at_nearest(director, player)
		if ticks % 8 == 0:
			print("[loop] t=%.2f lift=%.2f rate=%.1f/s fired %d (last 8 frames %d) crest rounds %d" % [ticks / 30.0, mode.lift, mode.rate(),
				mag0 - w.magazine(), last - w.magazine(), mode.crest_shots])
			last = w.magazine()
		arcs = maxi(arcs, _arcs(director))
		if not shots_at.is_empty() and ticks / 30.0 >= float(shots_at[0]):
			await _save(shot, "ramp_%.1f" % float(shots_at.pop_front()))
		if not loop_saved and mode.since_loop > 0.2 and mode.since_loop < 0.26:
			loop_saved = true
			await _save(shot, "loop")
	Input.action_release("fire")
	print("[loop] held %.1f s: %d rounds, %d Loop Rounds flying at most at once, lift %.2f" % [HOLD, mag0 - w.magazine(), arcs, mode.lift])
	await shot._wait(12)
	print("[loop] 0.4 s after letting go: lift %.2f, rate %.1f/s" % [mode.lift, mode.rate()])
	await _save(shot, "after")
	w._ammo[w.current.id]["mag"] = 6
	await shot._wait(10)
	if not w.start_reload():
		print("[loop] reload did not start")
		return
	var d := w.current.reload_time
	ticks = 0
	var frames: Array[Image] = []
	for k in RELOAD_FRAMES:
		while ticks / 30.0 < k * d:
			await shot.get_tree().process_frame
			ticks += 1
		await _save(shot, "reload_%02d" % int(k * 100))
		frames.append(_crop(shot))
	_sheet(frames, _path(shot, "reload"))
	while w.is_reloading():
		await shot.get_tree().process_frame
	await shot._wait(30)
	await _save(shot, "reloaded")
	await _inspect_sheet(shot, player.view, false, "inspect")
	await shot._wait(30)
	await _inspect_sheet(shot, player.view, true, "ride")


func _arcs(director: RunDirector) -> int:
	var n := 0
	for c in director.get_parent().get_children():
		if c is LoopDeLoopArc:
			n += 1
	return n


## The inspect, a frame every INSPECT_STEP seconds of its clock, as one sheet (and full frames).
func _inspect_sheet(shot: Node, view: WeaponView, rare: bool, label: String) -> void:
	view.inspect_force_rare = rare
	if not view.inspect():
		print("[loop] the %s did not start" % label)
		return
	var frames: Array[Image] = []
	var t := 0.2
	while view.is_inspecting() and frames.size() < 12:
		while view.is_inspecting() and view._inspect.clock < t:
			await shot.get_tree().process_frame
		await RenderingServer.frame_post_draw
		if frames.size() % 3 == 1:
			shot.get_viewport().get_texture().get_image().save_png(_path(shot, "%s_%02d" % [label, frames.size()]))
		frames.append(_crop(shot))
		t += INSPECT_STEP
	_sheet(frames, _path(shot, label))
	print("[loop] saved the %s strip (%d frames)" % [label, frames.size()])


func _sheet(frames: Array[Image], path: String) -> void:
	var rows := ceili(frames.size() / float(COLUMNS))
	var sheet := Image.create(CELL.x * COLUMNS, CELL.y * rows, false, frames[0].get_format())
	for i in frames.size():
		sheet.blit_rect(frames[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % COLUMNS * CELL.x, i / COLUMNS * CELL.y))
	sheet.save_png(path)


func _crop(shot: Node) -> Image:
	var full := shot.get_viewport().get_texture().get_image()
	var size := Vector2(full.get_size())
	var img := full.get_region(Rect2i(Vector2i(CROP.position * size), Vector2i(CROP.size * size)))
	img.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
	return img


func _save(shot: Node, label: String) -> void:
	await RenderingServer.frame_post_draw
	shot.get_viewport().get_texture().get_image().save_png(_path(shot, label))


func _path(shot: Node, label: String) -> String:
	return String(shot.path).get_basename() + "_%s.png" % label
