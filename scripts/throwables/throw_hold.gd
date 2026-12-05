class_name ThrowHold
extends EnemyBehaviour
## The hook a ThrowStatus puts at the front of a zombie's behaviours while a
## throwable holds it (rooted, stunned, lured or slowed): it hands each frame
## to the status, which moves the zombie itself when it must.

var status: ThrowStatus


func on_physics(z: Zombie, delta: float) -> bool:
	return status != null and is_instance_valid(status) and status.drive(z, delta)
