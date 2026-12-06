class_name SpeedwayKartRam
extends BossCharge
## The Derby King's ram, used only while he drives his kart (phases up to
## `max_phase`). The tell: he stops, the kart's headlamps flare and the engine
## revs (SpeedwayDerbyKartBehaviour lights them while this winds up) as the
## lane grows toward the player and locks. Then the kart launches down it.
## The lane never runs through a wall (it stops short of the first one, so
## the kart can never crush the player against it), and the ram ends the
## moment it clips the player, who is thrown clear to the side.

@export var max_phase := 0
## The lane stops this far short of a wall.
@export var wall_margin := 1.5


func can_start(z: Zombie, distance: float) -> bool:
	return boss.phase() <= max_phase and super.can_start(z, distance)


func _aim(z: Zombie) -> void:
	super._aim(z)
	var from := z.global_position + Vector3.UP * 0.6
	var q := PhysicsRayQueryParameters3D.create(from, from + _dir * (_length + wall_margin), 1)
	q.exclude = [z.get_rid()]
	var hit := z.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		_length = maxf(2.0, from.distance_to(hit["position"]) - wall_margin)


func _contact(z: Zombie) -> void:
	var before := _hit
	super._contact(z)
	if _hit and not before:
		# Stop dead on the hit: the kart never carries the player on into scenery.
		_dash = 0.0
		Sfx.play_at(&"speedway_kart_crunch", z.global_position + Vector3.UP, 2.0, randf_range(0.95, 1.05), 14.0)
