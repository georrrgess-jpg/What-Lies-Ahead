class_name KaleidoscopeMode
extends WeaponMode
## Kaleidoscope: a prism hand cannon that fires one heavy glass marble a pull
## (KaleidoscopeMarble). The marble leaves the muzzle for the point under the
## crosshair with a little loft (WeaponData.projectile_loft) and drops
## (projectile_gravity), so it rises a hair and comes back onto the crosshair
## at mid range; it shatters in a kaleidoscopic nova on what it meets:
## damage + direct_hit_bonus to the zombie it strikes, damage falling off to
## the rim of splash_radius on the rest, and six prismatic shards
## (KaleidoscopeShard) that fan out and ricochet once.
##
## The tube's spin and the cartridge drum's turn are drawn by
## scripts/weapons/views/kaleidoscope_view.gd, which reads since_shot.

## Seconds since the last marble left (the view spins the tube on it).
var since_shot := 10.0


func trigger(_spinning: bool, delta: float) -> bool:
	since_shot += delta
	return true


func launch(from: Vector3, dir: Vector3, _scale: float) -> bool:
	var level := controller.player.get_parent()
	var eye := controller.player.aim_transform().origin
	KaleidoscopeMarble.launch(level, from, _aim_dir(eye, from, dir), controller.player.camera.global_position, data, controller)
	since_shot = 0.0
	return true


## One marble on one target: the direct hit (30 % of them on the head for the
## bonus); the nova and the shards spare the zombie struck.
func arsenal_dps(_base: float) -> float:
	var direct := data.damage + data.direct_hit_bonus * lerpf(1.0, data.headshot_multiplier, 0.3)
	return direct * data.magazine_size / (data.magazine_size * data.fire_interval + data.reload_time)


## From the muzzle toward the point under the crosshair (the eye's ray), with
## the weapon's loft added.
func _aim_dir(eye: Vector3, from: Vector3, dir: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(eye, eye + dir * data.max_range, WeaponController.MASK_WORLD | WeaponController.MASK_ENEMIES)
	q.exclude = [controller.player.get_rid()]
	var hit := controller.player.get_world_3d().direct_space_state.intersect_ray(q)
	var at: Vector3 = hit["position"] if not hit.is_empty() else eye + dir * data.max_range
	var to := at - from
	var straight := to.normalized() if to.length() > 1.0 else dir
	return (straight * data.projectile_speed + Vector3.UP * data.projectile_loft).normalized()
