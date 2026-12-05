class_name SpeedwayPitCrewPackBehaviour
extends EnemyBehaviour
## Pit Crew: they work as a team. Every crew mate running within `pack_radius`
## adds `pack_bonus` to its chase speed (up to `max_mates`), so a pack closes
## much faster than a straggler: thin a pack out before it arrives.

@export var pack_radius := 8.0
@export var pack_bonus := 0.09
@export var max_mates := 3

var _mates := 0
var _scan := 0.0


func on_ready(_z: Zombie) -> void:
	_scan = randf_range(0.0, 0.4)


func on_physics(z: Zombie, delta: float) -> bool:
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.4
		_mates = _count_mates(z)
	if _mates > 0:
		z.speed_multiplier *= 1.0 + pack_bonus * _mates
	return false


## Living crew mates (same enemy type) within the pack radius.
func _count_mates(z: Zombie) -> int:
	var n := 0
	for other in z.get_tree().get_nodes_in_group("zombies"):
		var mate := other as Zombie
		if mate == null or mate == z or mate.data.id != z.data.id or mate.state == Zombie.State.DEAD:
			continue
		if mate.global_position.distance_squared_to(z.global_position) <= pack_radius * pack_radius:
			n += 1
			if n >= max_mates:
				break
	return n
