extends RefCounted
## Night Conservatory monsters check (a --shot-run script for the level scene):
## stills of each new monster, saved next to <shot> as <shot>_<name>.png.
##   thorn_idle, thorn_windup, thorn_attack   the Thorn Shambler
##   thorn_root                               its root round the player's feet
##   bloat_idle, bloat_swell, bloat_cloud     the Spore Bloat, its tell and its cloud
##   queen_idle, queen_attack                 the Venus Queen posed
##   queen_planted, queen_fight, queen_uproot, queen_bloom   the live boss fight
##   trap_idle, trap_tell, trap_snap          a flytrap in the beds
## The player is invulnerable throughout. Run in the rotunda; --shot-parts picks
## the sections (thorn, bloat, queen, fight, trap; default all):
##
##   godot --path . -- --shot=/tmp/m.png --shot-level=night_conservatory --shot-zombies=0 --shot-hud=0
##       --shot-pos=0,0,12 --shot-yaw=0 --shot-run=res://scripts/dev/glass_monster_probe.gd [--shot-parts=queen,fight]

var _cam: Camera3D
var _parts := PackedStringArray(["thorn", "bloat", "queen", "fight", "trap"])


func run(shot: Node, director: RunDirector) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-parts="):
			_parts = a.trim_prefix("--shot-parts=").split(",")
	var player := director.player
	player.invulnerable = true
	var root := director.get_parent()
	_cam = Camera3D.new()
	_cam.fov = 50.0
	root.add_child(_cam)
	_cam.make_current()
	player.view.visible = false
	var base := player.global_position
	var ahead := base + Vector3(0, 0, -3.6)
	if "thorn" in _parts:
		await _thorn(shot, director, base, ahead)
	if "bloat" in _parts:
		await _bloat(shot, director, base, ahead)
	if "queen" in _parts:
		await _queen(shot, director, base)
	if "fight" in _parts:
		await _fight(shot, director, base)
	if "trap" in _parts:
		await _trap(shot, director, root)


func _thorn(shot: Node, director: RunDirector, base: Vector3, ahead: Vector3) -> void:
	var player := director.player
	var t := _spawn(director, &"glass_thorn_shambler", ahead)
	_look(base + Vector3(1.3, 1.4, -0.4), ahead + Vector3.UP * 1.0)
	await _pose(shot, t, &"Idle", 0.5)
	await _save(shot, "thorn_idle")
	await _pose(shot, t, &"Attack", 0.28)
	await _save(shot, "thorn_windup")
	await _pose(shot, t, &"Attack", 0.58)
	await _save(shot, "thorn_attack")
	_look(base + Vector3(2.6, 1.2, 0.4), ahead + Vector3.UP * 1.0)
	await _pose(shot, t, &"Idle", 0.5)
	await _save(shot, "thorn_side")
	t.queue_free()
	GlassSnare.root(player, 3.0)
	_look(base + Vector3(0.0, 1.9, -2.6), base + Vector3.UP * 0.3)
	await shot._wait(10)
	await _save(shot, "thorn_root")
	await shot._wait(20)


func _bloat(shot: Node, director: RunDirector, base: Vector3, ahead: Vector3) -> void:
	var b := _spawn(director, &"glass_spore_bloat", ahead)
	_look(base + Vector3(1.3, 1.4, -0.4), ahead + Vector3.UP * 1.0)
	await _pose(shot, b, &"Idle", 0.5)
	await _save(shot, "bloat_idle")
	_look(base + Vector3(2.8, 1.5, 0.6), ahead + Vector3.UP * 1.0)
	await _pose(shot, b, &"Walk", 0.3)
	await _save(shot, "bloat_side")
	_look(base + Vector3(1.3, 1.4, -0.4), ahead + Vector3.UP * 1.0)
	var burst: GlassSporeBurstBehaviour = null
	for beh in b.behaviours:
		if beh is GlassSporeBurstBehaviour:
			burst = beh
	_resume(b)
	burst._swelling = burst.swell
	burst._base_scale = b.model_root.scale
	b.play_animation(burst.swell_clip, 0.1)
	await shot._wait(int(burst.swell * 60.0 * 0.75))
	await _save(shot, "bloat_swell")
	await shot._wait(50)
	_look(base + Vector3(0.0, 3.2, 3.6), ahead + Vector3.UP * 0.6)
	await shot._wait(20)
	await _save(shot, "bloat_cloud")


func _queen(shot: Node, director: RunDirector, base: Vector3) -> void:
	var q := _spawn(director, &"alpha_venus_queen", base + Vector3(0, 0, -7.0))
	_look(base + Vector3(2.0, 2.0, 0.5), q.global_position + Vector3.UP * 2.0)
	await _pose(shot, q, &"Idle", 0.5)
	await _save(shot, "queen_idle")
	await _pose(shot, q, &"Attack", 0.55)
	await _save(shot, "queen_attack")
	q.queue_free()
	await shot._wait(4)


## The live fight: she walks in from the side of the rotunda (in sight of the
## player, so she plants), fights, and is hurt into each phase.
func _fight(shot: Node, director: RunDirector, base: Vector3) -> void:
	var boss := _spawn(director, &"alpha_venus_queen", base + Vector3(-11.0, 0, -4.0))
	boss.speed = boss.data.move_speed
	boss.state = Zombie.State.CHASE
	director.boss = boss
	director.boss_changed.emit(boss)
	var alpha: GlassQueenBehaviour = null
	for beh in boss.behaviours:
		if beh is GlassQueenBehaviour:
			alpha = beh
			beh.callout.connect(func(text: String): print("[glass] callout: ", text))
	_look(base + Vector3(3.0, 2.4, 2.0), boss.global_position + Vector3.UP * 2.0)
	var waited := 0
	while not alpha.is_planted() and waited < 400:
		await shot._wait(10)
		waited += 10
		_look(base + Vector3(3.0, 2.4, 2.0), boss.global_position + Vector3.UP * 2.0)
	print("[glass] planted=%s after %.1f s at %s (%.1f m from the player)" % [alpha.is_planted(), waited / 60.0, boss.global_position, boss.global_position.distance_to(base)])
	await shot._wait(40)
	var to_boss := (boss.global_position - base) * Vector3(1, 0, 1)
	_look(base + to_boss * 0.45 + to_boss.normalized().cross(Vector3.UP) * 3.0 + Vector3.UP * 3.2, boss.global_position + Vector3.UP * 0.8)
	await _save(shot, "queen_planted")
	for i in 12:
		await shot._wait(15)
		if boss.is_winding_up():
			break
	await _save(shot, "queen_fight")
	await shot._wait(60)
	await _save(shot, "queen_fight2")
	boss.take_hit(boss.max_health * 0.36, boss.global_position + Vector3.UP * 2.0, Vector3.FORWARD, &"ion_carbine", false)
	await shot._wait(20)
	await _save(shot, "queen_uproot")
	await shot._wait(150)
	_look(base + Vector3(2.5, 2.6, 2.0), boss.global_position + Vector3.UP * 1.6)
	await _save(shot, "queen_hunt")
	boss.take_hit(boss.max_health * 0.34, boss.global_position + Vector3.UP * 2.0, Vector3.FORWARD, &"ion_carbine", false)
	await shot._wait(130)
	_look(base + Vector3(2.5, 2.6, 2.0), boss.global_position + Vector3.UP * 1.6)
	await _save(shot, "queen_bloom")
	for i in 16:
		await shot._wait(15)
		if boss.is_winding_up():
			break
	await shot._wait(40)
	await _save(shot, "queen_bloom2")
	print("[glass] queen moves used: ", alpha.uses)
	boss.take_hit(boss.health + 1.0, boss.global_position + Vector3.UP * 2.0, Vector3.FORWARD, &"ion_carbine", false)
	await shot._wait(30)


func _trap(shot: Node, director: RunDirector, root: Node) -> void:
	var player := director.player
	var trap: Node3D = null
	for n in root.find_children("Flytrap*", "Node3D", true, false):
		if n.has_method("is_telling"):
			trap = n
			break
	if trap:
		player.global_position = trap.global_position + Vector3(0, 0, 5.0)
		var at := trap.global_position
		_look(at + Vector3(2.6, 2.4, 3.4), at + Vector3.UP * 0.9)
		await shot._wait(20)
		await _save(shot, "trap_idle")
		player.global_position = at + Vector3(0, 0, 2.0)
		var waited_trap := 0
		while not trap.is_telling() and waited_trap < 120:
			await shot._wait(2)
			waited_trap += 2
		await shot._wait(int(trap.tell * 60.0 * 0.7))
		await _save(shot, "trap_tell")
		await shot._wait(int(trap.tell * 60.0 * 0.3) + 3)
		await _save(shot, "trap_snap")


func _spawn(director: RunDirector, id: StringName, at: Vector3) -> Zombie:
	var z: Zombie = (load(RunDirector.ZOMBIE_SCENE) as PackedScene).instantiate()
	z.setup(GameData.enemy(id), director.player, 1.0)
	z.position = at
	director._enemies_root.add_child(z)
	director._alive.append(z)
	var to_player := director.player.global_position - at
	z.rotation.y = atan2(to_player.x, to_player.z)
	z.speed = 0.0
	return z


func _look(from: Vector3, to: Vector3) -> void:
	_cam.look_at_from_position(from, to)


## Freezes the zombie's AnimationPlayer at `fraction` of `clip`.
func _pose(shot: Node, z: Zombie, clip: StringName, fraction: float) -> void:
	z.set_physics_process(false)
	z.model_root.visible = true
	var anim := z.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var name := z._anim_name(clip)
	if anim and anim.has_animation(name):
		anim.play(name)
		anim.seek(anim.get_animation(name).length * fraction, true)
		anim.pause()
	await shot._wait(3)


func _resume(z: Zombie) -> void:
	z.set_physics_process(true)
	var anim := z.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim:
		anim.play()


func _save(shot: Node, label: String) -> void:
	await RenderingServer.frame_post_draw
	var file := "%s_%s.png" % [String(shot.path).get_basename(), label]
	shot.get_viewport().get_texture().get_image().save_png(file)
	print("[glass] saved ", file)
