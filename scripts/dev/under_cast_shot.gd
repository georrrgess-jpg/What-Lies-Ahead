extends RefCounted
## The Undercroft cast stills (a --shot-run script for a level scene): each
## new monster staged in the Ossuary Hall in front of a still camera, idle,
## attacking and showing its tell (the Mushroom Creeper's flaring caps, the
## Bone Knight's shield rap), then the Ossuary Lord idle and a short fight
## from the player's eye.
##
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900 -- --profile=<copy> \
##       --shot=/tmp/cast.png --shot-level=bone_catacombs --shot-hud=1 --shot-run=res://scripts/dev/under_cast_shot.gd
##
## Saves <shot>_<enemy>_idle.png, _attack.png, _tell.png, <shot>_boss_idle.png
## and <shot>_fight<n>.png.

const STAGE := Vector3(0.0, 0.0, 6.0)
const FAR := Vector3(0.0, 0.1, 27.0)
const CAST: Array[StringName] = [&"under_mushroom_creeper", &"under_bone_knight"]


func run(shot: Node, director: RunDirector) -> void:
	var tree := director.get_tree()
	var player := tree.get_first_node_in_group("player") as Player
	var level := player.get_parent()
	var base: String = String(shot.get("path")).get_basename()
	# The player waits in the shrine, out of every special's range.
	player.global_position = FAR
	var player_cam := tree.root.get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.fov = 50.0
	level.add_child(cam)
	cam.look_at_from_position(STAGE + Vector3(1.4, 1.3, 3.6), STAGE + Vector3(0, 0.8, 0))
	cam.make_current()
	for id in CAST:
		var z := _stage(director, player, id, STAGE)
		await _wait(tree, 1.0)
		await _save(tree, "%s_%s_idle.png" % [base, id])
		z.play_animation(&"Attack", 0.05)
		await _wait(tree, 0.45)
		await _save(tree, "%s_%s_attack.png" % [base, id])
		z.play_animation(z.data.move_animation, 0.05)
		await _wait(tree, 0.5)
		var b: EnemyBehaviour = z.behaviours[0] if not z.behaviours.is_empty() else null
		if b is UnderCreeperGlowBehaviour:
			z.play_animation(&"Crouch", 0.05)
			for i in 20:
				b.call(&"_set_glow", true, 0.016)
				await tree.process_frame
		elif b is UnderBoneKnightBehaviour:
			b.call(&"_begin", z)
			await _wait(tree, 0.55)
		await _save(tree, "%s_%s_tell.png" % [base, id])
		z.queue_free()
		director._alive.erase(z)
		await _wait(tree, 0.2)
	# The Ossuary Lord: a portrait, then he comes for the player.
	cam.look_at_from_position(STAGE + Vector3(2.6, 2.2, 6.5), STAGE + Vector3(0, 1.6, 0))
	var lord := _stage(director, player, &"alpha_ossuary_lord", STAGE)
	await _wait(tree, 1.2)
	await _save(tree, "%s_boss_idle.png" % base)
	player.global_position = STAGE + Vector3(0, 0.1, 12.0)
	lord.speed = lord.data.move_speed
	player.rotation.y = 0.0
	player_cam.make_current()
	for n in 6:
		await _wait(tree, 1.8)
		player.health = player.max_health
		await _save(tree, "%s_fight%d.png" % [base, n])


func _stage(director: RunDirector, player: Player, id: StringName, at: Vector3) -> Zombie:
	var scene: PackedScene = load(RunDirector.ZOMBIE_SCENE)
	var z: Zombie = scene.instantiate()
	z.setup(GameData.enemy(id), player, 1.0)
	z.position = at
	director._enemies_root.add_child(z)
	director._alive.append(z)
	z.speed = 0.0
	z.skip_emerge()
	return z


func _wait(tree: SceneTree, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await tree.process_frame
		t += tree.root.get_process_delta_time()


func _save(tree: SceneTree, file: String) -> void:
	await RenderingServer.frame_post_draw
	tree.root.get_viewport().get_texture().get_image().save_png(file)
	print("[cast] saved ", file)
