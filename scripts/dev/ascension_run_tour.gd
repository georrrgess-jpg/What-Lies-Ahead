extends RefCounted
## Ascension in a run, as stills (a --shot-run script for a level scene, see
## scripts/dev/screenshot.gd): the HUD weapon chips with their stars, a kill
## popup with the killing weapon's star, the award-feed line and the
## ASCENSION READY toast, the inspect plaque, and the results rows. Run it on
## a copy of tools/fixtures/profiles/mastered.json with --fixed-fps 30:
##
##   gdx --resolution 1600x900 --fixed-fps 30 -- --profile=<copy> --shot=<out.png> \
##       --shot-weapon=ion_carbine --shot-run=res://scripts/dev/ascension_run_tour.gd \
##       [--shot-tour-steps=hud,kill,ready,inspect,results]
##
## Stills are saved as <out>_<step>.png.

const ALL_STEPS := "hud,kill,ready,inspect,results"
## Seconds into the toast when it is photographed (fully in, confetti flying).
const TOAST_AT := 0.9
## Seconds into the inspect when the plaque is photographed.
const INSPECT_AT := 1.2

var _shot: Node
var _director: RunDirector
var _tree: SceneTree


func run(shot: Node, director: RunDirector) -> void:
	_shot = shot
	_director = director
	_tree = shot.get_tree()
	await shot._wait(30)
	for step in String(shot._arg("tour-steps", ALL_STEPS)).split(",", false):
		match step:
			"hud":
				await _snap("hud")
			"kill":
				await _kill()
			"ready":
				await _ready_toast()
			"inspect":
				await _inspect()
			"results":
				await _results()
	print("[runtour] done")


## A zombie popped by the held weapon, then one by the other weapon: the
## popups carry a gold star and a prismatic one.
func _kill() -> void:
	var player := _director.player
	var zombies := _director.alive_enemies().filter(func(z): return is_instance_valid(z) and not z.is_dead())
	zombies.sort_custom(func(a, b): return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
	var weapons: Array[StringName] = [player.weapons.current.id, Loadout.slot(1)]
	for i in mini(2, zombies.size()):
		_director.hud._on_enemy_killed(zombies[i], weapons[i], i == 0, 150 + 100 * i)
	await _after(0.35)
	await _snap("kill")
	await _after(1.2)


## The lap filled in play: the award-feed line at once, the toast when the
## wave is over, and the ready socket on the weapon chip.
func _ready_toast() -> void:
	var id: StringName = _director.player.weapons.current.id
	var missing := Mastery.lap_length() - Mastery.lap_xp(id)
	_director._grant(id, missing + 40, 12)
	await _after(0.5)
	await _snap("ready_feed")
	_director._set_state(RunDirector.State.BREAK)
	await _after(TOAST_AT + 0.2)
	await _snap("ready_toast")
	# Until the toast has gone.
	await _after(1.8)


## The plaque on the held weapon while it is inspected.
func _inspect() -> void:
	var view := _director.player.view
	if not view.inspect():
		print("[runtour] the inspect did not start")
		return
	while view.is_inspecting() and view._inspect.clock < INSPECT_AT:
		await _tree.process_frame
	await _snap("inspect")
	while view.is_inspecting():
		await _tree.process_frame


## The results screen with a starred weapon, an All-Time Great and a weapon
## that became ready in the run.
func _results() -> void:
	_director._grant(Loadout.slot(1), 420, 30)
	_director._grant(&"glow_blade", 640, 9)
	_director.total_kills = 91
	_director.elapsed = 412.0
	_director.wave_number = 8
	_director.waves_cleared = 8
	_director.state = RunDirector.State.CLEARED
	var screen: Node = (load(RunDirector.RESULTS_SCENE) as PackedScene).instantiate()
	_director.get_parent().add_child(screen)
	screen.show_result(_director.result())
	_director.hud.visible = false
	await _after(2.6)
	await _snap("results")


func _after(seconds: float) -> void:
	await _tree.create_timer(seconds).timeout


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var file: String = String(_shot.path).get_basename() + "_" + name + ".png"
	var err := _shot.get_viewport().get_texture().get_image().save_png(file)
	print("[runtour] saved %s error=%d" % [file, err])
