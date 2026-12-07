extends RefCounted
## Checks the developer cheats inside a run (a --shot-run script for a level
## scene, headless is fine): god mode, one-hit kills, freezing, infinite ammo,
## speed and gravity, and that "off" puts them back. Prints "[probe] ok|FAIL".

var _checks := 0
var _failed := 0


func run(shot: Node, director: RunDirector) -> void:
	var tree := shot.get_tree()
	var p := director.player
	await shot._wait(30)
	var walk := p.walk_speed
	var gravity := p.gravity
	_check(DevTools.in_run(), "DevTools sees the run")
	DevTools.set_flag(&"god_mode", true)
	var before := p.health
	p.take_damage(40.0, p.global_position + Vector3.FORWARD)
	_check(is_equal_approx(p.health, before), "god mode: damage does nothing")
	DevTools.set_flag(&"god_mode", false)
	p.take_damage(10.0, p.global_position + Vector3.FORWARD)
	_check(p.health < before, "god mode off: damage lands again")
	DevTools.heal_full()
	_check(is_equal_approx(p.health, p.max_health), "heal fills health")
	DevTools.set_flag(&"speed_scale", 2.0)
	DevTools.set_flag(&"moon_jump", true)
	await shot._wait(3)
	_check(is_equal_approx(p.walk_speed, walk * 2.0), "speed x2 applies")
	_check(p.gravity < gravity, "moon jump lowers gravity")
	DevTools.reset_all()
	await shot._wait(3)
	_check(is_equal_approx(p.walk_speed, walk) and is_equal_approx(p.gravity, gravity), "reset restores speed and gravity")
	var w := p.weapons
	w._ammo[w.current.id]["mag"] = 1
	w._ammo[w.current.id]["reserve"] = 0
	DevTools.set_flag(&"infinite_ammo", true)
	await shot._wait(5)
	_check(w.magazine() == w.current.magazine_size and w.reserve() == w.current.reserve_max, "infinite ammo refills")
	DevTools.reset_all()
	for i in 600:
		if DevTools.zombies_alive() > 0:
			break
		if director.is_intermission():
			director.start_next_wave()
		await shot._wait(1)
	var zs := tree.get_nodes_in_group("zombies")
	_check(not zs.is_empty(), "a wave sent zombies")
	if not zs.is_empty():
		var z := zs[0] as Zombie
		DevTools.set_flag(&"freeze_zombies", true)
		var at := z.global_position
		await shot._wait(30)
		_check(z.global_position.distance_to(at) < 0.3, "frozen zombies stay put")
		DevTools.set_flag(&"freeze_zombies", false)
		DevTools.set_flag(&"damage_scale", 9999.0)
		z.take_hit(1.0, z.global_position + Vector3.UP, Vector3.DOWN, &"dev", false)
		_check(z.state == Zombie.State.DEAD, "one hit kills at 9999x")
		DevTools.reset_all()
		DevTools.kill_all()
		await shot._wait(5)
		_check(DevTools.zombies_alive() == 0, "kill all clears the field")
	print("[probe] DONE %d checks, %d failed" % [_checks, _failed])
	tree.quit()


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("[probe] %s %s" % ["ok" if ok else "FAIL", what])
