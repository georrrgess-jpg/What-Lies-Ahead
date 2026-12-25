extends Node
## The developer menu's engine (scripts/ui/dev_menu.gd is its face): cheats
## and account tools, behind an access code asked for in Settings.
##
## Everything here lasts for the session: nothing is written to the profile
## except what an account button does on purpose (Sparks, level, worlds,
## cosmetics). While a gameplay cheat is on, a DEV chip shows at the top of the
## screen and best scores and records are not kept, so a modded run never
## stands next to an honest one.
##
## The access code is a convenience lock, not security: the game's files are
## on the player's own machine.

signal changed

## SHA-256 of the access code.
const CODE_HASH := "70fd140a7871d7e07936b4c21cfdbedf67e980905e8b0cac724353a1286bd660"
const CODE_LENGTH := 4
## Gravity factor of "Moon jump".
const MOON_GRAVITY := 0.32
const TIME_SCALE_RANGE := Vector2(0.1, 3.0)

## The code was entered this session: the menu opens without asking again.
var session_unlocked := false
var god_mode := false
var infinite_ammo := false
## Multiplies the damage every hit deals to a zombie (1 = off).
var damage_scale := 1.0
## Zombies stand still (they still take hits).
var freeze_zombies := false
## Multiplies the player's walk and sprint speed.
var speed_scale := 1.0
var moon_jump := false
## Every requirement counts as met: worlds, weapons, cosmetics.
var unlock_all := false
var show_fps := false

var _badge_layer: CanvasLayer
var _badge: KitChip
var _fps: Label
## Base walk speed, sprint speed and gravity of the player seen last, so a
## change scales from the real values and "off" puts them back.
var _base := {}


static func is_code(code: String) -> bool:
	return code.sha256_text() == CODE_HASH


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.run_started.connect(func(_d: Node): _apply_to_player_soon())
	changed.connect(_refresh_badge)


func _process(_delta: float) -> void:
	if _fps and _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()


## True while a cheat that changes a run is on (best scores are not kept).
func cheating() -> bool:
	return god_mode or infinite_ammo or damage_scale > 1.0 or freeze_zombies or speed_scale > 1.0 \
		or moon_jump or unlock_all or not is_equal_approx(Engine.time_scale, 1.0)


## Short names of what is on, for the chip and the menu.
func active_list() -> PackedStringArray:
	var out := PackedStringArray()
	if god_mode:
		out.append("GOD")
	if infinite_ammo:
		out.append("AMMO")
	if damage_scale >= 1000.0:
		out.append("1-HIT")
	elif damage_scale > 1.0:
		out.append("DMG x%s" % _short(damage_scale))
	if freeze_zombies:
		out.append("FROZEN")
	if speed_scale > 1.0:
		out.append("SPEED x%s" % _short(speed_scale))
	if moon_jump:
		out.append("MOON")
	if unlock_all:
		out.append("UNLOCKED")
	if not is_equal_approx(Engine.time_scale, 1.0):
		out.append("TIME x%s" % _short(Engine.time_scale))
	return out


static func _short(v: float) -> String:
	return ("%.2f" % v).rstrip("0").rstrip(".")


## Switches a cheat and lets the menu and the chip know.
func set_flag(key: StringName, value) -> void:
	match key:
		&"god_mode": god_mode = bool(value)
		&"infinite_ammo": infinite_ammo = bool(value)
		&"damage_scale": damage_scale = maxf(1.0, float(value))
		&"freeze_zombies": freeze_zombies = bool(value)
		&"speed_scale": speed_scale = clampf(float(value), 1.0, 3.0)
		&"moon_jump": moon_jump = bool(value)
		&"unlock_all": unlock_all = bool(value)
		&"show_fps": show_fps = bool(value)
		&"time_scale": Engine.time_scale = clampf(float(value), TIME_SCALE_RANGE.x, TIME_SCALE_RANGE.y)
	_apply_to_player_soon()
	changed.emit()


## Every cheat off.
func reset_all() -> void:
	god_mode = false
	infinite_ammo = false
	damage_scale = 1.0
	freeze_zombies = false
	speed_scale = 1.0
	moon_jump = false
	unlock_all = false
	show_fps = false
	Engine.time_scale = 1.0
	_apply_to_player_soon()
	changed.emit()


# --- the run in progress ---------------------------------------------------

func player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func director() -> RunDirector:
	return get_tree().get_first_node_in_group("run_director") as RunDirector


func in_run() -> bool:
	return player() != null and director() != null


func _apply_to_player_soon() -> void:
	if is_inside_tree():
		_apply_to_player.call_deferred()


## Speed and gravity are the player's own settings: scale them from the base
## values and put them back when the cheat goes off.
func _apply_to_player() -> void:
	var p := player()
	if p == null:
		return
	if _base.get("id") != p.get_instance_id():
		_base = {"id": p.get_instance_id(), "walk": p.walk_speed, "sprint": p.sprint_speed, "gravity": p.gravity}
	p.walk_speed = float(_base["walk"]) * speed_scale
	p.sprint_speed = float(_base["sprint"]) * speed_scale
	p.gravity = float(_base["gravity"]) * (MOON_GRAVITY if moon_jump else 1.0)


## Called every physics frame by the weapon controller while infinite ammo is on.
func keep_ammo_full(weapons: WeaponController) -> void:
	if weapons.current and (weapons.magazine() < weapons.current.magazine_size or weapons.reserve() < weapons.current.reserve_max):
		weapons.top_up()


func heal_full() -> void:
	var p := player()
	if p == null or not p.alive:
		return
	p.heal(p.max_health)
	if p.max_shield > 0.0:
		p.set_shield(p.max_shield, p.max_shield)


func refill_ammo() -> void:
	var p := player()
	if p:
		p.weapons.top_up()


## Kills every zombie standing (they die as from a hit, so the wave goes on
## as it would).
func kill_all() -> int:
	var count := 0
	for z: Node in get_tree().get_nodes_in_group("zombies"):
		var zombie := z as Zombie
		if zombie and zombie.state != Zombie.State.DEAD:
			zombie.take_hit(1.0e7, zombie.global_position + Vector3.UP, Vector3.DOWN, &"dev", false)
			count += 1
	return count


func add_tickets(amount: int) -> void:
	var d := director()
	var p := player()
	if d and p:
		d.add_tickets(amount, "DEV", p.global_position)


## Starts the next wave when the run waits in a break. False otherwise.
func next_wave() -> bool:
	var d := director()
	if d == null or not d.is_intermission():
		return false
	d.start_next_wave()
	return true


func zombies_alive() -> int:
	var count := 0
	for z: Node in get_tree().get_nodes_in_group("zombies"):
		var zombie := z as Zombie
		if zombie and zombie.state != Zombie.State.DEAD:
			count += 1
	return count


# --- the account (saved) ---------------------------------------------------

func add_sparks(amount: int) -> void:
	Wallet.earn(amount, &"dev")
	Profile.save_profile()


## Sets the player level (and the XP that comes with it).
func set_level(level: int) -> void:
	level = clampi(level, 1, Progression.MAX_LEVEL)
	Profile.section("progression")["xp"] = Progression.xp_for_level(level)
	Progression.xp_changed.emit(Progression.xp())
	Profile.save_profile()


## Marks every world cleared (opens the worlds that wait on one).
func clear_all_worlds() -> int:
	var count := 0
	for world in GameData.worlds():
		for l in world.levels:
			var entry := Profile.level_entry(l.id)
			if not bool(entry["completed"]):
				entry["completed"] = true
				count += 1
	Profile.save_profile()
	return count


## Unlocks one weapon for good (as buying it would). False if it already was.
func grant_weapon(w: WeaponData) -> bool:
	if GameData.is_weapon_unlocked(w):
		return false
	Unlocks.grant(StringName("weapon:" + String(w.id)))
	Profile.save_profile()
	changed.emit()
	return true


## Unlocks every weapon. Returns how many were new.
func grant_all_weapons() -> int:
	var count := 0
	for w in GameData.weapons():
		if not GameData.is_weapon_unlocked(w):
			Unlocks.grant(StringName("weapon:" + String(w.id)))
			count += 1
	Profile.save_profile()
	changed.emit()
	return count


## Owns every cosmetic. Returns how many were new.
func grant_all_cosmetics() -> int:
	var count := 0
	for it in GameData.cosmetics():
		if not Cosmetics.is_owned_anywhere(it):
			Cosmetics.grant(it)
			count += 1
	Profile.save_profile()
	return count


# --- Ascension (saved) --------------------------------------------------------

## Brings the weapon's shown rank to the top, ready to ascend, through the
## real grant (rank rewards and rank Tokens come with it). Returns the XP added.
func master_weapon(w: WeaponData) -> int:
	var short := maxi(0, Mastery.lap_length() - Mastery.lap_xp(w.id))
	if short > 0:
		Mastery.grant(w.id, short, 0)
	Profile.save_profile()
	changed.emit()
	return short


## Sets the weapon's Ascension stars (0 to Mastery.max_stars()) without the
## press: lifetime XP is raised to what the stars need (it never goes down)
## and nothing is paid. `save` false keeps it to this session (the bot).
func set_stars(w: WeaponData, count: int, save := true) -> void:
	count = clampi(count, 0, Mastery.max_stars())
	# No stars on a weapon that has none changes nothing (and writes nothing).
	if count == 0 and Mastery.stars(w.id) == 0:
		return
	var entry: Dictionary = Profile.data["mastery"].get(String(w.id), {"xp": 0, "kills": 0})
	entry["xp"] = maxi(int(entry.get("xp", 0)), count * Mastery.lap_length())
	Profile.data["mastery"][String(w.id)] = entry
	Mastery.set_saved_stars(w.id, count)
	# What the stars unlock is owned from now on, not news for the next run.
	Cosmetics.check_new_unlocks()
	if save:
		Profile.save_profile()
	changed.emit()


# --- the DEV chip and the FPS counter ----------------------------------------

func _refresh_badge() -> void:
	var list := active_list()
	var on := not list.is_empty()
	if _badge_layer == null and (on or show_fps):
		_build_badge()
	if _badge_layer == null:
		return
	_badge.visible = on
	if on:
		_badge.set_text("DEV  " + "  ".join(list))
	_fps.visible = show_fps


func _build_badge() -> void:
	_badge_layer = CanvasLayer.new()
	_badge_layer.layer = 120
	_badge_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_badge_layer)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.position.y = 6
	box.alignment = BoxContainer.ALIGNMENT_BEGIN
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_layer.add_child(box)
	_badge = UiKit.chip("DEV", UiKit.PINK, 18)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_badge)
	_fps = UiKit.label("", 20, UiKit.AMBER, true)
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps.visible = false
	box.add_child(_fps)
