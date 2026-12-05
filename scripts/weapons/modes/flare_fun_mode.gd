class_name FlareFunMode
extends WeaponMode
## Flare Fun: a break-action flare pistol. Every shot is a blazing flare
## (FlareFunFlare) fired from the muzzle at the point under the crosshair: it
## arcs a little (WeaponData.projectile_gravity), strikes the first zombie it
## touches like a ray shot (headshots and confirms) and sets it on fire
## (FlareFunBurn: damage over time that catches on zombies shambling close
## by). Then it drops to the floor and burns there for FlareFunFlare.GROUND_TIME,
## lighting the area and setting alight whatever walks through it.

## The Arsenal's trait tag (ArsenalStats.mode_trait).
const TRAIT := "SETS ZOMBIES ON FIRE"


## The Arsenal's DPS counts the burn on a target that is kept alight.
func arsenal_dps(base: float) -> float:
	return base + FlareFunBurn.BURN_DPS


func launch(from: Vector3, dir: Vector3, scale: float) -> bool:
	var eye := controller.player.aim_transform().origin
	var query := PhysicsRayQueryParameters3D.create(eye, eye + dir * data.max_range, WeaponController.MASK_WORLD | WeaponController.MASK_ENEMIES)
	query.exclude = [controller.player.get_rid()]
	var hit := controller.player.get_world_3d().direct_space_state.intersect_ray(query)
	var aim_at: Vector3 = hit["position"] if not hit.is_empty() else eye + dir * data.max_range
	var to := aim_at - from
	FlareFunFlare.launch(controller, from, to.normalized() if to.length() > 0.5 else dir, data, scale)
	return true
