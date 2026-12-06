class_name ThrowEffects
extends RefCounted
## What each throwable does when it goes off (ThrowableData.effect):
##
##   BLAST   WeaponController's splash (damage falling off to the edge,
##           knockback, scenery shields, kills credited to the throwable)
##   SNARE   a TaffyPuddle: roots zombies that step in, then slows them
##   FLASH   a whirl of firework sparks: every zombie in splash_radius with a
##           clear line to it is stunned for effect_time (an alpha only
##           flinches) and marked through walls while it lasts
##   DECOY   (start_lure on landing) every zombie in lure_radius goes for the
##           duck for its effect_time; then it pops: a small BLAST

## An alpha's stun is this share of a regular's, a heavy's this.
const BOSS_STUN := 0.0
const HEAVY_STUN := 0.6
## The pinwheel's white pop never grows past this radius (metres).
const FLASH_MAX := 1.6


static func go_off(controller: ThrowController, data: ThrowableData, at: Vector3, dir: Vector3, item: ThrownItem) -> void:
	var level := item.get_parent() if item else controller.player.get_parent()
	match data.effect:
		ThrowableData.Effect.BLAST:
			controller.player.weapons.projectile_detonated(data, at + Vector3.UP * 0.15, null, dir)
		ThrowableData.Effect.SNARE:
			Sfx.play_at(data.effect_sound, at, 2.0, randf_range(0.9, 1.0), 12.0)
			TaffyPuddle.spawn(level, at, data)
		ThrowableData.Effect.FLASH:
			_flash(controller, data, at, level)
		ThrowableData.Effect.DECOY:
			ThrowStatus.end_lures(item)
			WeaponFx.debris_stars(level, at + Vector3.UP * 0.3, data.tracer_color, 7)
			controller.player.weapons.projectile_detonated(data, at + Vector3.UP * 0.2, null, dir)


static func _flash(controller: ThrowController, data: ThrowableData, at: Vector3, level: Node) -> void:
	var centre := at + Vector3.UP * 0.6
	Sfx.play_at(data.effect_sound, centre, 3.0, randf_range(0.95, 1.05), 16.0)
	# A quick white pop at the pinwheel: the stun reach is far wider than the
	# flash, which would otherwise wall off the view as a dome.
	WeaponFx.flash(level, centre, data.tracer_color, minf(data.splash_radius * 0.3, FLASH_MAX), 0.2)
	WeaponFx.shockwave(level, at + Vector3.UP * 0.05, data.tracer_color, data.splash_radius)
	var colours := [Color(1.0, 0.25, 0.42), Color(1.0, 0.82, 0.25), data.tracer_color, Color(0.55, 0.4, 1.0)]
	WeaponFx.burst(level, centre, Vector3.UP, colours, 40, 7.0, 0.6, 0.08)
	if is_instance_valid(controller.player):
		var d := controller.player.global_position.distance_to(at)
		controller.player.add_shake(clampf(0.3 - d * 0.02, 0.0, 0.25))
	var space := (level as Node3D).get_world_3d().direct_space_state if level is Node3D else controller.player.get_world_3d().direct_space_state
	for node in controller.get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z.is_dead():
			continue
		var chest := z.global_position + Vector3.UP * 1.1 * z.data.body_scale
		if chest.distance_to(centre) > data.splash_radius:
			continue
		var q := PhysicsRayQueryParameters3D.create(centre, chest, WeaponController.MASK_WORLD)
		if not space.intersect_ray(q).is_empty():
			continue
		var time := data.effect_time
		if z.rank != &"":
			time *= BOSS_STUN
		elif z.data.heavy:
			time *= HEAVY_STUN
		ThrowStatus.of(z).stun(time, data.effect_time)


## A decoy has settled: zombies in reach go for it until it pops.
static func start_lure(item: ThrownItem) -> void:
	for node in item.get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z.is_dead() or z.rank != &"":
			continue
		if z.global_position.distance_to(item.global_position) <= item.data.lure_radius:
			ThrowStatus.of(z).lure(item, item.data.effect_time + 0.5)
