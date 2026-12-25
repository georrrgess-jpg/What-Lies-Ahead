extends RefCounted
## Star Turn staging (a --shot-run script for a level scene): a set of stills
## of the rifle and of its moons in one run, saved as <shot>_<name>.png. Run
## it with --fixed-fps 60 so the moments are the same on every machine:
##
##   godot --path . --resolution 1672x941 --fixed-fps 60 -- --shot=out/st.png --shot-weapon=star_turn \
##       --shot-zombies=0 --shot-run=res://scripts/dev/star_turn_stage.gd [--shot-set=view|rule]
##
##   view   the viewmodel at field of view 60 and 100: at rest (with the glow
##          effect on and off), aimed, a shot leaving, three moments of the
##          reload (HUD hidden)
##   rule   a heavy in a crowd with one moon and with three, then an alpha
##          with three moons and two bystanders, each with the glow effect on
##          and off; prints what the planets and the moons dealt
##   (default: both)

const FOVS: Array[float] = [60.0, 100.0]
## Frames (at 60 a second) into a five-planet reload for its three stills.
const RELOAD_FRAMES: Array[int] = [20, 62, 108]
## The crowd: a heavy with shamblers round it, metres ahead of the player
## (x to the right, z further away).
const CROWD_AHEAD := 9.0
const CROWD: Array[Vector2] = [Vector2(-2.1, 0.3), Vector2(1.9, -0.6), Vector2(0.4, 2.2), Vector2(-1.2, -1.9), Vector2(2.6, 1.7),
	Vector2(-3.4, 1.9), Vector2(3.9, -0.4)]


func run(shot: Node, director: RunDirector) -> void:
	var what: String = shot._arg("set", "all")
	if what in ["all", "view"]:
		await _view_set(shot, director)
	if what in ["all", "rule"]:
		await _rule_set(shot, director)


# --- the viewmodel ---------------------------------------------------------------

func _view_set(shot: Node, director: RunDirector) -> void:
	var player := director.player
	director.hud.visible = false
	for fov in FOVS:
		_set_fov(player, fov)
		var tag := "%d" % int(fov)
		player.ads = 0.0
		_refill(player)
		await shot._wait(50)
		await _save_pair(shot, "rest_" + tag)
		player.ads = 1.0
		await shot._wait(40)
		await _save(shot, "aim_" + tag)
		player.ads = 0.0
		await shot._wait(30)
		_fire(player)
		await shot._wait(2)
		await _save(shot, "fire_" + tag)
		await shot._wait(50)
		# A reload that makes five planets (one is left in the magazine).
		player.weapons._ammo[player.weapons.current.id]["mag"] = 1
		player.weapons.ammo_changed.emit(1, player.weapons.reserve())
		await shot._wait(30)
		player.weapons.start_reload()
		var frame := 0
		for k in RELOAD_FRAMES.size():
			await shot._wait(RELOAD_FRAMES[k] - frame)
			frame = RELOAD_FRAMES[k]
			await _save(shot, "reload%d_%s" % [k + 1, tag])
		await shot._wait(80)
	director.hud.visible = true


# --- the rule ----------------------------------------------------------------------

func _rule_set(shot: Node, director: RunDirector) -> void:
	var player := director.player
	_set_fov(player, 75.0)
	player.ads = 0.0
	_refill(player)
	# A heavy in a crowd.
	var host := _spawn(director, player, &"boardwalk_bruiser", Vector2.ZERO, CROWD_AHEAD)
	var crowd: Array[Zombie] = []
	for at in CROWD:
		crowd.append(_spawn(director, player, &"tourist_shambler", at, CROWD_AHEAD))
	await shot._wait(30)
	var before := _health(crowd)
	_aim_at(player, host)
	_fire(player)
	await shot._wait(56)
	await _save_pair(shot, "crowd1")
	_aim_at(player, host)
	_fire(player)
	await shot._wait(34)
	if is_instance_valid(host) and not host.is_dead():
		_aim_at(player, host)
		_fire(player)
	await shot._wait(50)
	await _save_pair(shot, "crowd3")
	await shot._wait(240)
	print("[star_turn] crowd: three planets at the heavy; the moons dealt %.0f to the %d shamblers round it (%d fell)" % [
		before - _health(crowd), crowd.size(), crowd.filter(func(z: Zombie) -> bool: return not is_instance_valid(z) or z.is_dead()).size()])
	_clear(director)
	await shot._wait(30)
	# An alpha with three moons and two bystanders.
	_refill(player)
	var alpha := _spawn(director, player, &"alpha_bruiser", Vector2.ZERO, CROWD_AHEAD)
	var near: Array[Zombie] = [_spawn(director, player, &"tourist_shambler", Vector2(-2.2, 0.4), CROWD_AHEAD),
		_spawn(director, player, &"tourist_shambler", Vector2(2.4, 1.1), CROWD_AHEAD)]
	await shot._wait(30)
	var alpha_before := alpha.health
	before = _health(near)
	for i in 3:
		_aim_at(player, alpha)
		_fire(player)
		await shot._wait(34)
	await shot._wait(30)
	await _save_pair(shot, "heavy3")
	await shot._wait(300)
	print("[star_turn] alpha: three planets dealt %.0f to it (its own moons never strike it); the moons dealt %.0f to the two beside it" % [
		alpha_before - alpha.health, before - _health(near)])
	_clear(director)


## The summed health of the zombies of `list` still standing.
func _health(list: Array[Zombie]) -> float:
	var total := 0.0
	for z in list:
		if is_instance_valid(z) and not z.is_dead():
			total += z.health
	return total


## One standing zombie `at` (x right, z away) from the point `ahead` metres in front of the player.
func _spawn(director: RunDirector, player: Player, id: StringName, at: Vector2, ahead: float) -> Zombie:
	var z: Zombie = (load(RunDirector.ZOMBIE_SCENE) as PackedScene).instantiate()
	z.setup(GameData.enemy(id), player, 1.0)
	var forward := -player.global_basis.z
	z.position = player.global_position + forward * (ahead + at.y) + player.global_basis.x * at.x
	director._enemies_root.add_child(z)
	director._alive.append(z)
	var to_player := player.global_position - z.global_position
	z.rotation.y = atan2(to_player.x, to_player.z)
	z.speed = 0.0
	z.died.connect(director._on_zombie_died)
	return z


func _clear(director: RunDirector) -> void:
	for z in director.alive_enemies():
		if is_instance_valid(z):
			z.queue_free()
	director._alive.clear()
	for moon in StarTurnMoon.live(director.player.weapons):
		moon.retire()


func _aim_at(player: Player, z: Zombie) -> void:
	if not is_instance_valid(z):
		return
	var to := z.global_position + Vector3.UP * 1.1 * z.data.body_scale - player.camera.global_position
	player.set_look(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))


func _fire(player: Player) -> void:
	player.weapons._cooldown = 0.0
	player.weapons._fire()


func _refill(player: Player) -> void:
	var w := player.weapons.current
	player.weapons._ammo[w.id]["mag"] = w.magazine_size
	player.weapons.ammo_changed.emit(w.magazine_size, player.weapons.reserve())


func _set_fov(player: Player, fov: float) -> void:
	Profile.data["settings"]["fov"] = fov
	player._apply_settings()
	player.camera.fov = fov


## Saves <shot>_<name>_glow.png and, with the glow effect off (the Low preset), <shot>_<name>_plain.png.
func _save_pair(shot: Node, name: String) -> void:
	await _save(shot, name + "_glow")
	var envs := shot.get_tree().root.find_children("*", "WorldEnvironment", true, false)
	for e in envs:
		(e as WorldEnvironment).environment.glow_enabled = false
	await shot._wait(2)
	await _save(shot, name + "_plain")
	for e in envs:
		(e as WorldEnvironment).environment.glow_enabled = true


func _save(shot: Node, name: String) -> void:
	await RenderingServer.frame_post_draw
	var file := "%s_%s.png" % [shot.path.get_basename(), name]
	shot.get_viewport().get_texture().get_image().save_png(file)
	print("[star_turn] saved ", file)
