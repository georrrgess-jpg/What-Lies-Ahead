extends RefCounted
## String Theory stills (a --shot-run script for a level scene): full-size
## frames of the whip at rest and frozen at chosen moments of its lashes, at
## several fields of view, in one run. Stage the zombies with the harness
## (--shot-zombies=1 --shot-enemies=... --shot-enemy-dist=...); run with
## --fixed-fps 30 so the moments land the same every time:
##
##   godot --path . --fixed-fps 30 --resolution 1600x900 -- --shot=/tmp/out/st.png \
##       --shot-weapon=string_theory --shot-zombies=1 --shot-enemies=tourist_shambler \
##       --shot-enemy-dist=4.6 --shot-run=res://scripts/dev/string_theory_shots.gd \
##       [--shot-set=swing|heavy|rest|equip|inspect|rare|all] [--shot-fovs=60,100] [--shot-low=1]
##
## Saves <shot>_fov<deg>_<moment>.png: swing = rest, cock, roll, contact,
## after, slack; heavy = whirl (twice), over, crack, follow; equip = five
## frames of the draw; inspect and rare = seven frames of each inspect; rest
## = the coil alone; gimmick = the lash (roll, contact) and the heavy's crack
## against a crowd and against a bruiser, with glow and then on the Low
## graphics preset (it stages its own zombies). Sets may be listed with
## commas. --shot-low=1 uses the Low graphics preset (no glow) throughout.
## Zombies are healed and put back between sets, and cannot be killed unless
## --shot-tough=0.

## [input held, phase, share of it, name] in the order they are frozen.
const SETS := {
	"rest": [],
	"swing": [
		["fire", MeleeMode.Phase.LIGHT, 0.08, "cock"],
		["fire", MeleeMode.Phase.LIGHT, 0.26, "roll"],
		["fire", MeleeMode.Phase.LIGHT, 0.37, "contact"],
		["fire", MeleeMode.Phase.LIGHT, 0.5, "after"],
		["fire", MeleeMode.Phase.LIGHT, 0.8, "slack"],
	],
	"heavy": [
		["aim", MeleeMode.Phase.WINDUP, 0.45, "whirl_a"],
		["aim", MeleeMode.Phase.WINDUP, 1.0, "whirl_b"],
		["", MeleeMode.Phase.HEAVY, 0.14, "over"],
		["", MeleeMode.Phase.HEAVY, 0.23, "crack"],
		["", MeleeMode.Phase.HEAVY, 0.4, "follow"],
	],
}
## The gimmick set: who stands in front of the whip ([name, enemy ids, metres apart]),
## how far away, and the moments caught of each.
const STAGES := [
	["crowd", "tourist_shambler,lifeguard_runner,tourist_shambler", "1.25"],
	["bruiser", "boardwalk_bruiser", "1.0"],
]
const STAGE_DIST := "4.3"
const GIMMICK := [
	["fire", MeleeMode.Phase.LIGHT, 0.26, "roll"],
	["fire", MeleeMode.Phase.LIGHT, 0.37, "contact"],
	["aim", MeleeMode.Phase.WINDUP, 1.0, ""],
	["", MeleeMode.Phase.HEAVY, 0.23, "crack"],
]
## Seconds after the draw at which the equip set takes its frames.
const EQUIP_TIMES := [0.3, 0.45, 0.56, 0.74, 0.86]
## Seconds into the inspect (the rare one) at which those sets take their frames.
const INSPECT_TIMES := {
	"inspect": [0.9, 1.5, 2.0, 2.6, 3.05, 3.5, 4.4],
	"rare": [0.8, 1.2, 1.6, 2.1, 2.5, 3.2, 4.2],
}
## Seconds for the cable to be gathered and still after a set.
const SETTLE := 2.6

var _shot: Node
var _homes := {}


func run(shot: Node, director: RunDirector) -> void:
	_shot = shot
	var tree := shot.get_tree()
	var player := director.player
	player.invulnerable = true
	if shot._arg("low", "0") == "1":
		Profile.data["settings"]["graphics"] = "low"
		Settings.apply_all()
	for z: Zombie in director.alive_enemies():
		_homes[z] = z.global_transform
		if shot._arg("tough", "1") == "1":
			# They stand through every lash, so each set meets the same crowd.
			z.max_health = 100000.0
			z.health = z.max_health
	var wanted := String(shot._arg("set", "swing"))
	var sets: Array = ["equip", "swing", "heavy"] if wanted == "all" else Array(wanted.split(","))
	for fov_text in String(shot._arg("fovs", "60,100")).split(","):
		var fov := float(fov_text)
		Profile.data["settings"]["fov"] = fov
		player._apply_settings()
		player.camera.fov = fov
		_go(player, true)
		for set_name: String in sets:
			if set_name == "equip":
				await _equip(tree, player, fov)
				continue
			if INSPECT_TIMES.has(set_name):
				await _inspect(tree, player, fov, set_name)
				continue
			if set_name == "gimmick":
				await _gimmick(tree, director, player, fov)
				continue
			_restore(director)
			shot._aim_at_nearest(director, player)
			await _seconds(tree, SETTLE)
			if set_name == "swing" or set_name == "rest":
				await _save(tree, player, fov, "rest")
			for moment: Array in SETS.get(set_name, []):
				_go(player, true)
				await _freeze_at(tree, player, moment[0], moment[1], moment[2])
				await _save(tree, player, fov, moment[3])
			_go(player, true)
			shot._press("fire", false)
			shot._press("aim", false)
	print("[st] done")


## The lash and the heavy against each of STAGES, with glow and then without.
func _gimmick(tree: SceneTree, director: RunDirector, player: Player, fov: float) -> void:
	for low: bool in [false, true]:
		Profile.data["settings"]["graphics"] = "low" if low else "high"
		Settings.apply_all()
		for stage: Array in STAGES:
			_stage(director, player, stage[1], stage[2])
			_shot._aim_at_nearest(director, player)
			_go(player, true)
			await _seconds(tree, SETTLE)
			for moment: Array in GIMMICK:
				_go(player, true)
				await _freeze_at(tree, player, moment[0], moment[1], moment[2])
				if moment[3] != "":
					await _save(tree, player, fov, "%s_%s_%s" % [stage[0], "low" if low else "glow", moment[3]])
			_go(player, true)
			_shot._press("fire", false)
			_shot._press("aim", false)


## Clears the zombies and stages `ids` (commas) `gap` metres apart in front of the player.
func _stage(director: RunDirector, player: Player, ids: String, gap: String) -> void:
	for z: Zombie in director.alive_enemies():
		z.queue_free()
	director._alive.clear()
	_homes.clear()
	_shot.args["enemies"] = ids
	_shot.args["enemy-gap"] = gap
	_shot.args["enemy-dist"] = STAGE_DIST
	_shot._stage_zombies(director, player)
	for z: Zombie in director.alive_enemies():
		_homes[z] = z.global_transform
		z.max_health = 100000.0
		z.health = z.max_health


## Away and back: the draw, frozen at EQUIP_TIMES.
func _equip(tree: SceneTree, player: Player, fov: float) -> void:
	var id := player.weapons.current.id
	player.weapons.equip(&"pulse_pistol")
	await _seconds(tree, 0.8)
	player.weapons.equip(id)
	var clock := 0.0
	for i in EQUIP_TIMES.size():
		while clock < float(EQUIP_TIMES[i]):
			await tree.physics_frame
			clock += 1.0 / Engine.physics_ticks_per_second
		await _grab(fov, "equip%d" % i)


## The inspect (the rare one for the "rare" set), caught at INSPECT_TIMES as it plays.
func _inspect(tree: SceneTree, player: Player, fov: float, set_name: String) -> void:
	var view := player.view
	var tricks: StringTheoryTricks = view._view_driver.tricks
	tricks.force = StringTheoryTricks.Trick.SKIP if set_name == "rare" else StringTheoryTricks.Trick.CORKSCREW
	_go(player, true)
	await _seconds(tree, SETTLE)
	if not view.inspect():
		print("[st] the inspect could not start")
		return
	var times: Array = INSPECT_TIMES[set_name]
	for i in times.size():
		while view.is_inspecting() and view._inspect.clock < float(times[i]):
			await tree.process_frame
		await _grab(fov, "%s%d" % [set_name, i])
	while view.is_inspecting():
		await tree.process_frame
	tricks.force = -1


## Holds `action` until the melee mode is `share` of the way through `phase`
## (a wind-up: its charge), then freezes the weapon and the player.
func _freeze_at(tree: SceneTree, player: Player, action: String, phase: int, share: float) -> void:
	if action != "":
		_shot._press(action, true)
	for i in 300:
		await tree.physics_frame
		var mode := player.weapons.mode as MeleeMode
		if mode == null:
			break
		if action == "" and mode.phase == MeleeMode.Phase.WINDUP:
			_shot._press("aim", false)
		if action == "fire" and mode.phase == MeleeMode.Phase.LIGHT:
			_shot._press("fire", false)
		var k := mode.charge if phase == MeleeMode.Phase.WINDUP else mode.progress()
		if int(mode.phase) == phase and k >= share:
			break
	_go(player, false)


func _go(player: Player, on: bool) -> void:
	player.weapons.set_physics_process(on)
	player.set_physics_process(on)
	player.controls_enabled = on


func _restore(director: RunDirector) -> void:
	for z: Zombie in director.alive_enemies():
		if _homes.has(z):
			z.global_transform = _homes[z]
			z.health = z.max_health


func _seconds(tree: SceneTree, seconds: float) -> void:
	var clock := 0.0
	while clock < seconds:
		await tree.physics_frame
		clock += 1.0 / Engine.physics_ticks_per_second


## Freezes the weapon and saves the frame.
func _save(tree: SceneTree, player: Player, fov: float, name: String) -> void:
	_go(player, false)
	await tree.process_frame
	await tree.process_frame
	await _grab(fov, name)


## Saves the frame being drawn now (nothing is frozen).
func _grab(fov: float, name: String) -> void:
	await RenderingServer.frame_post_draw
	var file := "%s_fov%d_%s.png" % [String(_shot.path).get_basename(), int(fov), name]
	var img: Image = _shot.get_viewport().get_texture().get_image()
	img.save_png(file)
	print("[st] saved %s (%dx%d)" % [file, img.get_width(), img.get_height()])
