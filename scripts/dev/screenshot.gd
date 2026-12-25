extends Node
## Stages a still and saves it as a PNG (used to compare against the art
## reference and to check menus). Launched by dev_driver.gd:
##
##   godot --path . --resolution 1672x941 -- --shot=out.png [options]
##
## Options (all optional):
##   --shot-level=<id>     level to load (default prize_pier)
##   --shot-scene=level|intro|menu|results|defeat|pause|kiosk|kit|loading|<any menu page id: play, settings, locker, arsenal, career, ...>
##                         (kit = the UI kit gallery, scripts/ui/kit/kit_gallery.gd)
##   --shot-kit=<page>[:<stage>]   the UI kit gallery on that page (basics, cards, meters,
##                         feedback, spend ...: KitGallery.PAGES), with one of the page's stages run
##                         (feedback:toasts, spend:dialog). Every page, stage and size in one
##                         run: --shot-scene=menu --shot-run=res://scripts/dev/kit_gallery_shots.gd
##   --shot-keys=a,b,...   on a menu page: press these in turn before the capture and print the
##                         page and the focused control after each (keyboard-only navigation
##                         check). Each is an input action (ui_down, ui_accept, ui_cancel) or
##                         a key as key:<name> (key:E, key:PageDown)
##   --shot-locker=<slot>  with --shot-scene=locker: open that tab (avatar, weapon_finish, gloves...)
##   --shot-item=<id>      with --shot-scene=locker or shop: select that cosmetic (opens its tab)
##   --shot-filter=owned|locked|sale   with --shot-scene=locker: the tray's SHOW filter
##   --shot-sparks=n       menu scenes: set the Sparks balance first
##   --shot-tour=all|buy   with --shot-scene=locker: several stills in one run, saved as <shot>_<name>.png:
##                         all = every category; buy = --shot-item before, in the confirm dialog, bought, equipped
##   --shot-run=<file.gd>  instead of a still, run that script's `run(shot, menu)` (headless
##                         probes; see scripts/dev/meta_pages_probe.gd), then quit. In a level
##                         scene (results, defeat, pause, kiosk) it runs `run(shot, director)` once
##                         the scene is staged (scripts/dev/ui_layout_probe.gd)
##   --shot-stress=1       with --shot-scene=results or defeat: every weapon used, an alpha and two
##                         bounties (capsules), a big score: the fullest results screen
##                         with --shot-scene=kiosk, pause or level: every in-run widget at once
##                         (a break; Endless chips, a bench tier, two power-up timers, a notice;
##                         kiosk/pause at the station, level away from it: contracts and its marker)
##   --shot-grant=a,b,...  with --shot-stress=1: also a results row for each of these weapon ids
##   --shot-pos=x,y,z      player feet position
##   --shot-yaw=deg        0 looks down -Z, positive turns left
##   --shot-pitch=deg
##   --shot-fov=deg        vertical field of view
##   --shot-weapon=id      (with --shot-scene=arsenal: the weapon or throwable shown on the stand)
##   --shot-zombies=0|1    stage the four reference zombies
##   --shot-enemies=a,b    with --shot-zombies=1: stage these enemy ids instead, in a row
##                         --shot-enemy-dist m ahead (default 7), --shot-enemy-gap m apart (3)
##   --shot-hud=0|1
##   --shot-frames=n       frames to wait before capturing
##   --shot-reload=1       start a reload just before the wait (to check reload animations)
##   --shot-saw=1          hold the melee action (Ripsaw saw) with a zombie stepped into reach
##   --shot-swing=light|windup|heavy   with a melee weapon (--shot-weapon=glow_blade): a zombie
##                         steps into reach, then a light swing, a heavy wind-up held, or a full
##                         heavy released, frozen --shot-swing-at=k (0-1, default 0.4) of the way
##                         through the swing (the wind-up: its charge)
##   --shot-portal=1       open the portal and light the exit route
##   --shot-fire=n         fire n shots at the nearest staged zombie, then wait --shot-frames
##   --shot-spray=n[,deg]  fire n shots from the pose at walls and floors (the aim wanders up to
##                         deg degrees, default 6; impact marks check), then wait --shot-frames
##   --shot-marks=0        clear the impact marks just before the capture (a "before" still)
##   --shot-hurt=1         hit the player from the left (damage feedback check)
##   --shot-cam=x,y,z>tx,ty,tz   free camera from x,y,z looking at tx,ty,tz (hides the viewmodel)
##   --shot-cam=eye        free camera at the player's eye (no viewmodel; zoom with --shot-fov)
##   --shot-anim=Clip:t    pose every staged zombie at time t (seconds) of Clip
##   --shot-near=1         stage one zombie of each kind close to the player instead of four
##   --shot-fx=confetti|pop|burst|tracer|muzzle   spawn one effect 3 m in front of the camera
##   --shot-stutter=1      kill three zombies one at a time and print every frame's duration
##   --shot-move=1         movement probe: jump height, slide speed, rail wall
##   --shot-ads=1          hold aim-down-sights (0.5 = half-way through raising the sight)
##   --shot-sight=<id>     fit this sight (data/cosmetics/sights) to the weapon for the shot
##   --shot-scene=showreel --shot-time=s   the showreel (scripts/cinematics/) over the menu, captured
##                         s seconds in (it starts at the shot containing s)
##   --shot-times=a,b,...  with --shot-scene=intro or showreel: one capture per time (seconds), saved
##                         as <shot>_<time>.png
##   --shot-threat=1       a zombie behind-right of the player starts its windup (threat warning check)
##   --shot-scene=tutorial|first_run|coach|hint   onboarding stills (--shot-step, --shot-card,
##                         --shot-page: see scripts/onboarding/tutorial_shots.gd)
##   --shot-banner=wave|final|cleared|boss|portal|victory|defeat   play that HUD banner before the capture

var path := ""
var args := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _arg(key: String, default_value: String) -> String:
	return String(args.get(key, default_value))


## A break with the station open; `inside`: the player stands at it with a boost loaded.
func _stage_station(director: RunDirector, player: Player, inside: bool) -> void:
	director.wave_number = 3
	director.countdown = 18.0
	director._set_state(RunDirector.State.BREAK)
	director.kiosk.set_open(true)
	director.kiosk.player_inside = inside
	director.tickets = 260
	director.tickets_changed.emit(260)
	director._set_damage_boost(RunDirector.Boost.READY)
	player.health = 60.0
	player.health_changed.emit(60.0, 100.0)


## Fills the HUD: a notice and, in Endless, a bench tier and two power-up timers.
func _stress_hud(director: RunDirector, player: Player) -> void:
	director.notice.emit("DOUBLE TICKETS  ·  20 s", &"good")
	var endless := director.endless
	if endless == null:
		return
	endless.upgrades.upgrade(player.weapons.current)
	endless.powerups._begin(EndlessPowerups.DOUBLE)
	endless.powerups._begin(EndlessPowerups.RAPID)


func _vec(text: String) -> Vector3:
	var parts := text.split(",")
	return Vector3(float(parts[0]), float(parts[1]), float(parts[2]))


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


## The menu's live world loads in the background: wait (up to 30 s) until it is up.
func _wait_backdrop(menu: Node) -> void:
	var backdrop = menu.get("_backdrop")
	var since := Time.get_ticks_msec()
	while backdrop and not backdrop.is_settled() and Time.get_ticks_msec() - since < 30000:
		await get_tree().process_frame


## Presses a sequence of actions or keys on the menu, one at a time, and
## prints where each left the page and the keyboard focus.
func _press_keys(menu: Node, keys: String) -> void:
	await _wait(20)
	for token in keys.split(",", false):
		for pressed in [true, false]:
			Input.parse_input_event(_key_event(token, pressed))
			await _wait(2)
		await _wait(24)
		var focus := menu.get_viewport().gui_get_focus_owner()
		var what := "none"
		if focus:
			what = "%s %s" % [focus.get_class(), focus.get("text") if focus.get("text") else focus.name]
		print("[keys] %-14s page=%-9s focus=%s" % [token, menu._current_page, what])


func _key_event(token: String, pressed: bool) -> InputEvent:
	if token.begins_with("key:"):
		var key := InputEventKey.new()
		key.physical_keycode = OS.find_keycode_from_string(token.trim_prefix("key:"))
		key.keycode = key.physical_keycode
		key.pressed = pressed
		return key
	var action := InputEventAction.new()
	action.action = token
	action.pressed = pressed
	return action


func _run() -> void:
	var scene_kind := _arg("scene", "level")
	# --shot-kit names a gallery page: the scene is the kit gallery.
	if args.has("kit"):
		scene_kind = "kit"
	await _wait(3)
	if scene_kind == "intro":
		# Startup intro at a given time (--shot-frames at 60 fps).
		await _wait(10)
		var intro := IntroOverlay.new()
		var menu := get_tree().current_scene
		await _wait_backdrop(menu)
		# As on a real start: the home page and top bar wait for the intro.
		menu._pages["title"].visible = false
		menu._top_bar.modulate.a = 0.0
		menu.add_child(intro)
		if args.has("times"):
			await _capture_times(func(): return intro._time)
			return
		await _capture(int(_arg("frames", "120")))
		return
	if scene_kind == "showreel":
		await _wait(10)
		var times := _arg("times", _arg("time", "1")).split(",")
		var reel := Showreel.play(get_tree().current_scene)
		reel.start_at = float(times[0])
		if not args.has("times"):
			args["times"] = times[0]
		await _capture_times(func(): return reel.clock())
		return
	if scene_kind in ["tutorial", "first_run", "welcome_back", "coach", "hint"]:
		await TutorialShots.run(self, scene_kind)
		return
	# Anything that is not an in-level scene is treated as a menu page id.
	if not scene_kind in ["level", "results", "defeat", "pause", "kiosk"]:
		await _wait(10)
		var menu := get_tree().current_scene
		await _wait_backdrop(menu)
		if scene_kind == "kit":
			# The UI kit's gallery: every component, one page per family.
			KitGallery.open(menu, _arg("kit", ""))
		elif scene_kind == "loading":
			# The loading card over the menu, caught before the level swaps in.
			LoadingScreen.start(get_tree(), GameData.level(StringName(_arg("level", "prize_pier"))))
		elif scene_kind != "menu":
			menu._show(scene_kind)
		_stage_wallet()
		if scene_kind == "locker":
			_stage_locker(menu.page("locker"))
		if scene_kind == "shop" and _arg("item", "") != "":
			menu.page("shop").select_item(StringName(_arg("item", "")))
		if scene_kind == "arsenal" and args.has("weapon"):
			var shown_id := StringName(_arg("weapon", ""))
			menu.page("arsenal")._select(GameData.weapon(shown_id) if GameData.weapon(shown_id) else ThrowableCatalog.find(shown_id))
		if args.has("keys"):
			await _press_keys(menu, _arg("keys", ""))
		if _arg("run", "") != "":
			await (load(_arg("run", "")) as GDScript).new().run(self, menu)
			get_tree().quit()
		elif _arg("tour", "") != "":
			await _tour_locker(menu.page("locker"), _arg("tour", ""))
			get_tree().quit()
		else:
			await _capture(int(_arg("frames", "30")))
		return

	if _arg("sight", "") != "":
		WeaponSights.wear_for_session(StringName(_arg("weapon", "ion_carbine")), StringName(_arg("sight", "")))
	Game.start_level(StringName(_arg("level", "prize_pier")), StringName(_arg("weapon", "ion_carbine")))
	var director: RunDirector = null
	while director == null or director.player == null:
		await get_tree().process_frame
		director = get_tree().get_first_node_in_group("run_director") as RunDirector
	var player := director.player
	await _wait(2)

	# Freeze the run so nothing moves while the still is staged.
	director.set_process(false)
	director.set_process_unhandled_input(false)
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	player.set_process_input(false)

	var pos := _vec(_arg("pos", "5.0,0.0,15.5"))
	player.global_position = pos
	player.set_look(deg_to_rad(float(_arg("yaw", "12"))), deg_to_rad(float(_arg("pitch", "0"))))
	var fov := float(_arg("fov", "62"))
	Profile.data["settings"]["fov"] = fov
	player._apply_settings()
	player.camera.fov = fov

	var stress := _arg("stress", "0") == "1"
	if scene_kind == "kiosk":
		_stage_station(director, player, true)
		if stress:
			_stress_hud(director, player)
	elif scene_kind in ["results", "defeat"]:
		director._grant(&"ion_carbine", 880, 61)
		director._grant(&"pulse_pistol", 420, 30)
		if _arg("stress", "0") == "1":
			for w in GameData.weapons().slice(2, 6):
				director._grant(w.id, 2600, 48)
			for id in _arg("grant", "").split(",", false):
				director._grant(StringName(id), 2600, 48)
			director._bosses_defeated = 1
			director._bounties_claimed = 2
			director.score.score = 78090
		director.total_kills = 91
		director.elapsed = 412.0
		director.wave_number = 8 if scene_kind == "results" else 6
		director.waves_cleared = 8 if scene_kind == "results" else 5
		director.state = RunDirector.State.CLEARED if scene_kind == "results" else RunDirector.State.DEFEAT
		# A defeat past a checkpoint offers CONTINUE FROM WAVE 5.
		Game.checkpoint_wave = 5 if scene_kind == "defeat" else 0
		var screen = (load(RunDirector.RESULTS_SCENE) as PackedScene).instantiate()
		director.get_parent().add_child(screen)
		screen.show_result(director.result())
		director.hud.visible = false
	elif scene_kind == "pause":
		director.wave_number = 3
		if stress:
			# Paused at the station with every chip up: the HUD must not show through.
			_stage_station(director, player, true)
			_stress_hud(director, player)
			await _wait(30)
		director.pause()
	elif stress:
		# A break away from the station: contracts, chips, timers and the station marker at once.
		_stage_station(director, player, false)
		_stress_hud(director, player)
	else:
		director.wave_number = 3
		director._set_state(RunDirector.State.WAVE)
		director.hud._wave.text = "WAVE 03"
		director.hud._notice.text = ""
		director.kiosk.set_open(false)
		if _arg("zombies", "1") == "1":
			_stage_zombies(director, player)
		if _arg("portal", "0") == "1":
			director.portal.activate()

	if _arg("hud", "1") == "0":
		director.hud.visible = false
	player.ads = clampf(float(_arg("ads", "0")), 0.0, 1.0)
	if _arg("reload", "0") == "1":
		player.weapons._ammo[player.weapons.current.id]["mag"] = 1
		player.weapons.start_reload()
	if _arg("cam", "") != "":
		var parts := _arg("cam", "").split(">")
		var cam := Camera3D.new()
		cam.fov = float(_arg("fov", "50"))
		director.get_parent().add_child(cam)
		if parts[0] == "eye":
			cam.global_transform = player.aim_transform()
		else:
			cam.look_at_from_position(_vec(parts[0]), _vec(parts[1]))
		cam.make_current()
		player.view.visible = false
	if _arg("move", "0") == "1":
		await _move_probe(player)
		return
	if _arg("stutter", "0") == "1":
		await _stutter_test(director, player)
		return
	var shots := int(_arg("fire", "0"))
	if shots > 0:
		await _wait(10)
		player.set_physics_process(true)
		player.controls_enabled = true
		for i in shots:
			_aim_at_nearest(director, player)
			player.weapons._cooldown = 0.0
			player.weapons._fire()
			await _wait(4)
			var hp := []
			for z in director.alive_enemies():
				if is_instance_valid(z):
					hp.append("%s %.0f%s" % [z.data.id, z.health, " dead" if z.is_dead() else ""])
			print("[shot] after shot %d: %s  look_pitch=%.2f head_pitch=%.2f" % [i + 1, hp, player.look_pitch(), player.head.rotation.x])
		player.set_physics_process(false)
	if _arg("saw", "0") == "1":
		await _saw(director, player, int(_arg("frames", "20")))
	if _arg("swing", "") != "":
		await _swing(director, player, _arg("swing", ""), float(_arg("swing-at", "0.4")))
	if _arg("spray", "") != "":
		await _spray(player, _arg("spray", ""))
	if _arg("marks", "1") == "0":
		ImpactMarks.clear(director.get_parent())
	var fx := _arg("fx", "")
	if fx != "":
		var at := player.camera.global_position - player.camera.global_transform.basis.z * 3.0
		match fx:
			"confetti": Fx.confetti(director.get_parent(), at)
			"pop": Fx.hit_pop(director.get_parent(), at, -player.camera.global_transform.basis.z, true)
			"burst": Fx.kill_burst(director.get_parent(), at)
			"muzzle":
				player.view.on_fired(player.weapons.current)
				Fx.tracer(director.get_parent(), player.view.muzzle_position(), at - player.camera.global_transform.basis.z * 12.0, player.weapons.current.tracer_color, player.weapons.current.tracer_width)
			"tracer": Fx.tracer(director.get_parent(), player.view.muzzle_position(), at - player.camera.global_transform.basis.z * 12.0, Color(0.3, 0.95, 1.0), 0.035)
	if _arg("threat", "0") == "1":
		var z: Zombie = (load(RunDirector.ZOMBIE_SCENE) as PackedScene).instantiate()
		z.setup(GameData.enemy(&"tourist_shambler"), player, 1.0)
		z.position = player.global_position + player.global_transform.basis * Vector3(1.6, 0, 1.4)
		director._enemies_root.add_child(z)
		director._alive.append(z)
		z.speed = 0.0
		await _wait(2)
		z._begin_attack()
	if _arg("banner", "") != "":
		await _wait(20)
		_stage_banner(director, _arg("banner", ""))
	if _arg("hurt", "0") == "1":
		await _wait(5)
		player.take_damage(20.0, player.global_position - player.global_transform.basis.x * 4.0)
	if _arg("run", "") != "":
		await (load(_arg("run", "")) as GDScript).new().run(self, director)
		get_tree().quit()
		return
	await _capture(int(_arg("frames", "45")))


## --shot-banner: plays one of the HUD's big moments the way the run sends it.
func _stage_banner(director: RunDirector, kind: String) -> void:
	var total := director.total_waves()
	match kind:
		"wave":
			director.wave_started.emit(4, total, "WAVE 4 — RUNNERS INCOMING")
		"final":
			director.wave_started.emit(total, total, "FINAL WAVE — LIFEGUARD RUSH")
		"cleared":
			director.score.on_wave_cleared(3)
			director.notice.emit("WAVE 3 CLEARED  +12 energy", &"banner")
		"boss":
			director.wave_started.emit(5, total, "")
			director.notice.emit("BOSS — BIG TOP BRUISER", &"banner_boss")
		"portal":
			director._set_state(RunDirector.State.EXTRACTION)
			director.notice.emit("PORTAL OPEN — FOLLOW THE LIGHTS", &"banner")
		"victory", "defeat":
			director.wave_number = 6
			director.state = RunDirector.State.CLEARED if kind == "victory" else RunDirector.State.DEFEAT
			director.hud._on_run_finished(director.result())


## Locker page: weapon (--shot-weapon), tab (--shot-locker), item (--shot-item).
func _stage_locker(page: Node) -> void:
	if page == null:
		return
	if _arg("weapon", "") != "":
		page.select_weapon(StringName(_arg("weapon", "")))
	if _arg("locker", "") != "":
		page.show_category(StringName(_arg("locker", "")))
	if _arg("item", "") != "":
		page.select_item(StringName(_arg("item", "")))
	if _arg("filter", "") != "":
		page.set_show_filter(StringName(_arg("filter", "")))


## --shot-sparks: the balance the menu pages see.
func _stage_wallet() -> void:
	if _arg("sparks", "") == "":
		return
	Profile.section("wallet")["balance"] = int(_arg("sparks", "0"))
	Wallet.balance_changed.emit(Wallet.balance())


## --shot-tour: several Locker stills in one run (the launch is the slow part).
func _tour_locker(page: Node, tour: String) -> void:
	var frames := int(_arg("frames", "40"))
	if tour == "buy":
		var item := Cosmetics.item(StringName(_arg("item", "")))
		await _snap("1_before", frames)
		page._activate(item)
		await _snap("2_confirm", 24)
		for node in get_tree().current_scene.get_children():
			if node is KitDialog:
				node._close(true)
		await _snap("3_bought", 22)
		await _wait(120)
		page._activate(item)
		await _snap("4_equipped", 30)
		return
	for slot in LockerFilters.all_tabs():
		page.show_category(slot)
		await _snap(String(slot), frames)


## Saves a still next to the --shot path, as <shot>_<suffix>.png, and carries on.
func _snap(suffix: String, frames: int) -> void:
	await _wait(frames)
	await RenderingServer.frame_post_draw
	var file := "%s_%s.png" % [path.get_basename(), suffix]
	var err := get_viewport().get_texture().get_image().save_png(file)
	print("[shot] saved %s error=%d" % [file, err])


## Holds the melee action (the Ripsaw's saw) for `frames` with the nearest
## staged zombie stepped into reach in front of the player.
func _saw(director: RunDirector, player: Player, frames: int) -> void:
	await _wait(10)
	var alive := director.alive_enemies()
	if not alive.is_empty():
		var z: Zombie = alive[0]
		var ahead := -player.global_transform.basis.z
		z.global_position = player.global_position + Vector3(ahead.x, 0.0, ahead.z).normalized() * 1.55
		z.rotation.y = atan2(-ahead.x, -ahead.z)
	player.set_physics_process(true)
	player.controls_enabled = true
	_aim_at_nearest(director, player)
	_press(WeaponController.MELEE_ACTION, true)
	await _wait(frames)
	for z in director.alive_enemies():
		if is_instance_valid(z):
			print("[shot] after sawing: %s %.0f%s" % [z.data.id, z.health, " dead" if z.is_dead() else ""])


## A melee swing with the nearest staged zombie stepped into reach: "light"
## clicks fire, "windup" holds aim, "heavy" holds aim for a full wind-up and
## releases it. The weapon stops (its physics is paused, the view keeps
## drawing) once the swing is `at` of the way through (the wind-up: charged
## that far), so the still shows that moment however slowly frames render.
func _swing(director: RunDirector, player: Player, kind: String, at: float) -> void:
	await _wait(10)
	var alive := director.alive_enemies()
	if not alive.is_empty():
		var z: Zombie = alive[0]
		var ahead := -player.global_transform.basis.z
		z.global_position = player.global_position + Vector3(ahead.x, 0.0, ahead.z).normalized() * 1.7
		z.rotation.y = atan2(-ahead.x, -ahead.z)
	player.set_physics_process(true)
	player.controls_enabled = true
	_aim_at_nearest(director, player)
	await _wait(20)
	var w := player.weapons
	_press("aim" if kind != "light" else "fire", true)
	for i in 600:
		await get_tree().physics_frame
		var mode := w.mode as MeleeMode
		if mode == null:
			break
		if kind == "heavy" and mode.phase == MeleeMode.Phase.WINDUP and mode.charge >= 1.0:
			_press("aim", false)
		if kind == "light" and mode.phase == MeleeMode.Phase.LIGHT:
			_press("fire", false)
		var phase := MeleeMode.Phase.WINDUP if kind == "windup" else (MeleeMode.Phase.LIGHT if kind == "light" else MeleeMode.Phase.HEAVY)
		var k := mode.charge if kind == "windup" else mode.progress()
		if mode.phase == phase and k >= at:
			break
	w.set_physics_process(false)
	player.set_physics_process(false)
	await _wait(8)
	for z in director.alive_enemies():
		if is_instance_valid(z):
			print("[shot] after the swing: %s %.0f%s" % [z.data.id, z.health, " dead" if z.is_dead() else ""])


func _press(action: String, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	Input.parse_input_event(e)


func _move_probe(player: Player) -> void:
	player.set_physics_process(true)
	player.controls_enabled = true
	await _wait(10)
	# 1. Jump in place.
	var y0 := player.global_position.y
	var top := y0
	_press("jump", true)
	for f in 60:
		await get_tree().physics_frame
		top = maxf(top, player.global_position.y)
		if f == 2:
			_press("jump", false)
	print("[move] jump height %.2f m, back on floor: %s" % [top - y0, player.is_on_floor()])
	# 2. Sprint, then slide.
	player.set_look(0.0, 0.0)
	_press("move_forward", true)
	_press("sprint", true)
	for f in 40:
		await get_tree().physics_frame
	var sprint := player.horizontal_speed()
	_press("slide", true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_press("slide", false)
	var peak := 0.0
	for f in 20:
		await get_tree().physics_frame
		peak = maxf(peak, player.horizontal_speed())
	print("[move] sprint %.1f m/s, slide peak %.1f m/s, sliding=%s, camera y %.2f" % [sprint, peak, player.sliding, player.head.position.y])
	_press("move_forward", false)
	_press("sprint", false)
	for f in 60:
		await get_tree().physics_frame
	# 3. Try to jump over the ocean rail (x = 14).
	player.global_position = Vector3(12.5, 0.1, 5.0)
	player.velocity = Vector3.ZERO
	player.set_look(-PI * 0.5, 0.0)
	await get_tree().physics_frame
	_press("move_forward", true)
	_press("sprint", true)
	for f in 90:
		if f % 20 == 2:
			_press("jump", true)
		if f % 20 == 5:
			_press("jump", false)
		await get_tree().physics_frame
	_press("move_forward", false)
	_press("sprint", false)
	print("[move] rail test: x=%.2f (rail at 14.0) -> %s" % [player.global_position.x, "BLOCKED" if player.global_position.x < 14.0 else "ESCAPED"])
	get_tree().quit(0)


## Measures frame times around kills: the first kill of a session is where
## one-off costs (shader compiles, font atlases, first audio) show up.
func _stutter_test(director: RunDirector, player: Player) -> void:
	await _wait(30)
	player.set_physics_process(true)
	player.controls_enabled = true
	var scene: PackedScene = load(RunDirector.ZOMBIE_SCENE)
	for round_i in 3:
		var z: Zombie = scene.instantiate()
		z.setup(GameData.enemy(&"tourist_shambler"), player, 1.0)
		z.position = player.global_position + player.global_transform.basis * Vector3(0, 0, -5)
		director._enemies_root.add_child(z)
		director._alive.append(z)
		z.speed = 0.0
		z.died.connect(director._on_zombie_died)
		await _wait(20)
		var times: Array[int] = []
		var last := Time.get_ticks_usec()
		var shots := 0
		for f in 70:
			if is_instance_valid(z) and not z.is_dead() and f % 6 == 0:
				_aim_at_nearest(director, player)
				player.weapons._cooldown = 0.0
				player.weapons._fire()
				shots += 1
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append(now - last)
			last = now
		var sorted := times.duplicate()
		sorted.sort()
		var median: int = sorted[sorted.size() / 2]
		var worst: int = sorted[-1]
		print("[stutter] kill %d: median %.1f ms, worst %.1f ms (%.1fx), shots %d  frames>%.0fms: %s" % [round_i + 1, median / 1000.0, worst / 1000.0, float(worst) / maxf(1.0, median), shots,
			median * 2.0 / 1000.0, times.map(func(t): return int(t / 1000)).filter(func(t): return t > median * 2.0 / 1000.0)])
	get_tree().quit(0)


## --shot-spray: fires from the staged pose, the aim wandering around it.
func _spray(player: Player, spec: String) -> void:
	var parts := spec.split(",")
	var wander := deg_to_rad(float(parts[1]) if parts.size() > 1 else 6.0)
	var yaw := player.rotation.y
	var pitch := player.look_pitch()
	await _wait(10)
	player.controls_enabled = true
	for i in int(parts[0]):
		player.set_look(yaw + randf_range(-wander, wander), pitch + randf_range(-wander, wander) * 0.6)
		player.weapons._cooldown = 0.0
		player.weapons._ammo[player.weapons.current.id]["mag"] = 99
		player.weapons._fire()
		await _wait(3)
	player.set_look(yaw, pitch)


func _aim_at_nearest(director: RunDirector, player: Player) -> void:
	var best: Zombie = null
	for z in director.alive_enemies():
		if is_instance_valid(z) and not z.is_dead() and (best == null or z.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
			best = z
	if best == null:
		return
	var to := best.global_position + Vector3(0, 1.0, 0) - player.camera.global_position
	player.set_look(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))


## Four zombies placed roughly where the reference image has them.
func _stage_zombies(director: RunDirector, player: Player) -> void:
	var staged := [
		[&"tourist_shambler", Vector3(1.2, 0, 10.6), 0.30, Color(1.0, 0.33, 0.62)],
		[&"tourist_shambler", Vector3(-2.6, 0, 8.2), 0.75, Color(0.62, 0.3, 0.86)],
		[&"tourist_shambler", Vector3(1.6, 0, 6.4), 0.55, Color(1.0, 0.76, 0.18)],
		[&"lifeguard_runner", Vector3(8.6, 0, 7.4), 0.40, Color.WHITE],
	]
	if _arg("near", "0") == "1":
		staged = [
			[&"tourist_shambler", player.global_position + Vector3(-1.1, 0, -4.2), 0.3, Color(1.0, 0.33, 0.62)],
			[&"lifeguard_runner", player.global_position + Vector3(1.4, 0, -4.6), 0.4, Color.WHITE],
		]
	if _arg("enemies", "") != "":
		var ids := _arg("enemies", "").split(",")
		var ahead := -player.global_basis.z * float(_arg("enemy-dist", "7"))
		var side := player.global_basis.x
		staged = []
		for k in ids.size():
			var offset := (k - (ids.size() - 1) * 0.5) * float(_arg("enemy-gap", "3"))
			staged.append([StringName(ids[k]), player.global_position + ahead + side * offset, 0.4, Color.WHITE])
	var pose := _arg("anim", "")
	var scene: PackedScene = load(RunDirector.ZOMBIE_SCENE)
	for entry in staged:
		var data: EnemyData = GameData.enemy(entry[0]).duplicate()
		if entry[0] == &"tourist_shambler":
			data.shirt_colors = [entry[3]] as Array[Color]
		var z: Zombie = scene.instantiate()
		z.setup(data, player, 1.0)
		z.position = entry[1]
		director._enemies_root.add_child(z)
		director._alive.append(z)
		var to_player: Vector3 = player.global_position - z.global_position
		z.rotation.y = atan2(to_player.x, to_player.z)
		# Stand still but stay live, so hit flashes clear, knockback and deaths
		# play out, and kills are counted by the run like in real play.
		z.speed = 0.0
		z.died.connect(director._on_zombie_died)
		var anim := z.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim and pose != "":
			var bits := pose.split(":")
			var clip := bits[0] if anim.has_animation(bits[0]) else bits[0] + "-loop"
			if anim.has_animation(clip):
				anim.play(clip)
				anim.seek(float(bits[1]), true)
				anim.pause()
		elif anim and anim.current_animation != "":
			anim.seek(anim.current_animation_length * float(entry[2]), true)
			anim.pause()


## Saves <path>_<t>.png when `clock` (a callable returning seconds) passes
## each of --shot-times, then quits.
func _capture_times(clock: Callable) -> void:
	for t in _arg("times", "").split(","):
		while float(clock.call()) < float(t):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var file := "%s_%s.png" % [path.get_basename(), t]
		get_viewport().get_texture().get_image().save_png(file)
		print("[shot] saved ", file)
	get_tree().quit()


func _capture(frames: int) -> void:
	await _wait(frames)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("[shot] saved %s (%dx%d) error=%d" % [path, img.get_width(), img.get_height(), err])
	get_tree().quit(0 if err == OK else 1)
