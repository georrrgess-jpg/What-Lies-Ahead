extends RefCounted
## Full-size frames of one shot of the held weapon (a --shot-run script for a
## level scene), for checking a projectile in flight and what it does when it
## lands (the Kaleidoscope's nova): aims at the nearest staged zombie (or, with
## --shot-aim-drop=m, that many metres under its middle, to land the shot on
## the floor in front of it), fires once and saves <shot>_<t>.png, the whole
## screen, at each of --shot-times (seconds after the shot). Run with
## --fixed-fps 60 so the times are game time.
##
##   godot --path . --fixed-fps 60 --resolution 1920x1080 -- --shot=out.png --shot-weapon=kaleidoscope
##       --shot-enemies=tourist_shambler,tourist_shambler --shot-run=res://scripts/dev/shot_frames.gd --shot-times=0.1,0.3


func run(shot: Node, director: RunDirector) -> void:
	var player := director.player
	await shot._wait(30)
	player.set_physics_process(true)
	player.controls_enabled = true
	shot._aim_at_nearest(director, player)
	var drop := float(shot._arg("aim-drop", "0"))
	if drop > 0.0:
		player.set_look(player.rotation.y, player.look_pitch() - atan2(drop, 8.0))
	await shot._wait(2)
	player.weapons._cooldown = 0.0
	player.weapons._fire()
	var clock := 0.0
	for ts in String(shot._arg("times", "0.3")).split(","):
		var t := float(ts)
		while clock < t:
			await shot.get_tree().process_frame
			clock += shot.get_process_delta_time()
		await RenderingServer.frame_post_draw
		var file := "%s_%s.png" % [String(shot.path).get_basename(), ts]
		shot.get_viewport().get_texture().get_image().save_png(file)
		print("[frames] saved ", file)
