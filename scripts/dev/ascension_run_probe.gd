extends RefCounted
## Star Power through the real hit path (a --shot-run script for a level
## scene; headless is enough):
##
##   godot --headless --path . --fixed-fps 60 -- --profile=<copy> --shot=/tmp/x.png \
##       --shot-scene=level --shot-zombies=0 --shot-run=res://scripts/dev/ascension_run_probe.gd
##
## Stages a zombie that cannot die and hurts it with no stars and with every
## star held, with a gun (the Ion Carbine, fired), a melee weapon (the Glow
## Blade, a light swing through the fire input) and a lingering effect (the
## Lava Lampoon's puddle, which deals its own damage). Each must deal exactly
## 1 + stars x star_damage as much (docs/ASCENSION.md), and exactly the same
## when star_damage is 0 (pure prestige). Also: a projectile's weapon keeps
## its own bonus after a switch (damage_scale_of asks the dealing weapon), and
## the station's damage boost multiplies with Star Power.
##
## Prints "[starpower] PASS|FAIL <check>: detail" and
## "[starpower] DONE <n> checks, <m> failed".

const GUN := &"ion_carbine"
const MELEE := &"glow_blade"
const PUDDLE := &"lava_lampoon"
const START := Vector3(5.0, 0.0, 15.5)
const HEALTH := 1.0e6
## Height above the zombie's feet the gun is aimed at (a body hit).
const BELLY := 0.7
## How far apart two damage ratios may be and still count as the same.
const TOLERANCE := 0.002

var _shot: Node
var _player: Player
var _director: RunDirector
var _checks := 0
var _failed := 0


func run(shot: Node, director: RunDirector) -> void:
	_shot = shot
	_director = director
	_player = director.player
	_player.invulnerable = true
	_player.set_physics_process(true)
	_player.controls_enabled = true
	var top := Mastery.max_stars()
	var per_star := Mastery.curve.star_damage
	var want := 1.0 + per_star * top
	for id: StringName in [GUN, MELEE, PUDDLE]:
		var w := GameData.weapon(id)
		var plain := await _measure(w, 0)
		var starred := await _measure(w, top)
		var ratio := starred / maxf(plain, 0.0001)
		_check("%s deals x%.2f with %d stars" % [w.display_name, want, top], plain > 0.0 and absf(ratio - want) <= TOLERANCE,
			"%.3f -> %.3f, x%.4f" % [plain, starred, ratio])
		Mastery.curve.star_damage = 0.0
		var prestige := await _measure(w, top)
		Mastery.curve.star_damage = per_star
		_check("%s deals the same with star_damage 0" % w.display_name, absf(prestige / maxf(plain, 0.0001) - 1.0) <= TOLERANCE,
			"%.3f -> %.3f" % [plain, prestige])
	var weapons := _player.weapons
	DevTools.set_stars(GameData.weapon(GUN), top, false)
	DevTools.set_stars(GameData.weapon(PUDDLE), 0, false)
	await _equip(PUDDLE)
	_check("a hit keeps its own weapon's bonus whatever is held", is_equal_approx(weapons.damage_scale_of(GameData.weapon(GUN)), want)
		and is_equal_approx(weapons.damage_scale_of(GameData.weapon(PUDDLE)), 1.0))
	weapons.damage_multiplier = 1.5
	_check("the station's damage boost multiplies with Star Power", is_equal_approx(weapons.damage_scale_of(GameData.weapon(GUN)), 1.5 * want),
		"x%.3f" % weapons.damage_scale_of(GameData.weapon(GUN)))
	weapons.damage_multiplier = 1.0
	DevTools.set_stars(GameData.weapon(GUN), 0, false)
	print("[starpower] DONE %d checks, %d failed" % [_checks, _failed])


func _check(what: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("[starpower] %s %s%s" % ["PASS" if ok else "FAIL", what, (": " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for i in n:
		await _shot.get_tree().physics_frame


func _equip(id: StringName) -> void:
	var w := _player.weapons
	if w.current and w.current.id == id:
		return
	var slot := 1 if w.active_slot == 0 else 0
	w.slots[slot] = id
	w.switch_to_slot(slot)
	await _frames(int((w.current.equip_time + 0.6) * 60.0))


## A zombie that stands still `ahead` metres in front of the player and cannot die.
func _spawn(ahead: float) -> Zombie:
	var data: EnemyData = GameData.enemy(&"tourist_shambler").duplicate()
	data.behaviours = [] as Array[EnemyBehaviour]
	var z: Zombie = (load(RunDirector.ZOMBIE_SCENE) as PackedScene).instantiate()
	z.setup(data, _player, 1.0)
	z.position = START + Vector3(0.0, 0.0, -ahead)
	_director._enemies_root.add_child(z)
	z.rotation.y = 0.0
	z.speed = 0.0
	z.max_health = HEALTH
	z.health = HEALTH
	return z


## The damage one use of `w` deals with `star_count` stars: the smallest hit
## of a few (a body hit every time, whatever the spread does).
func _measure(w: WeaponData, star_count: int) -> float:
	DevTools.set_stars(w, star_count, false)
	for action in ["fire", "aim"]:
		_shot._press(action, false)
	_player.global_position = START
	_player.velocity = Vector3.ZERO
	_player.set_look(0.0, 0.0)
	await _equip(w.id)
	var dealt := 0.0
	if w.id == PUDDLE:
		dealt = await _puddle(w)
	elif w.is_melee():
		dealt = await _swing()
	else:
		dealt = await _shoot()
	DevTools.set_stars(w, 0, false)
	return dealt


func _shoot() -> float:
	var z := _spawn(4.0)
	await _frames(4)
	var least := INF
	for i in 5:
		# Aimed at the belly again before every shot: recoil must not walk it up to the head.
		var to := z.global_position + Vector3(0.0, BELLY, 0.0) - _player.camera.global_position
		_player.set_look(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
		await _frames(8)
		var before := z.health
		_player.weapons._cooldown = 0.0
		_player.weapons._fire()
		await _frames(6)
		if z.health < before:
			least = minf(least, before - z.health)
	z.queue_free()
	await _frames(2)
	return least if least < INF else 0.0


func _swing() -> float:
	var z := _spawn(1.2)
	await _frames(6)
	var melee := _player.weapons.mode as MeleeMode
	var start_index := melee.swing_index
	_shot._press("fire", true)
	await _frames(2)
	_shot._press("fire", false)
	var guard := 0
	while (melee.phase != MeleeMode.Phase.IDLE or melee.swing_index == start_index) and guard < 240:
		await _frames(1)
		guard += 1
	var dealt := HEALTH - z.health
	z.queue_free()
	await _frames(2)
	return dealt


## A second of the Lava Lampoon's puddle under the zombie's feet.
func _puddle(w: WeaponData) -> float:
	var z := _spawn(6.0)
	await _frames(4)
	LavaPuddle.spawn(_player.weapons, z.global_position, w)
	await _frames(60)
	var dealt := HEALTH - z.health
	z.queue_free()
	await _frames(int(LavaPuddle.LIFE * 60.0) + 10)
	return dealt
