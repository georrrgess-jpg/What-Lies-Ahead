class_name ClockTimePulse
extends BossShockwave
## The Timekeeper winds the room: it plants its feet and winds (a ring glows at
## its feet, the threat ring warns), then strikes the floor `waves` times; each
## strike sends a ring of slowed time rolling outward. A ring that catches a
## player on the floor stings a little and slows them to `slow_factor` for
## `slow_seconds` (a blue tint at the screen's edges while it lasts). Jump the
## rings, or be further away than they roll.

@export_range(0.1, 1.0) var slow_factor := 0.5
@export var slow_seconds := 2.6
@export var slow_sound: StringName = &"clock_time_slow"


func _roll(z: Zombie, delta: float) -> void:
	var player := z.target
	var flat := player.global_position - _centre
	flat.y = 0.0
	var d := flat.length()
	for i in range(_rings.size() - 1, -1, -1):
		var r := _radii[i] + speed * delta
		_radii[i] = r
		var ring := _rings[i]
		if r >= max_radius or not is_instance_valid(ring):
			if is_instance_valid(ring):
				ring.queue_free()
			_rings.remove_at(i)
			_radii.remove_at(i)
			_hit.remove_at(i)
			continue
		ring.scale = Vector3(r, 3.0, r)
		(ring.material_override as StandardMaterial3D).albedo_color.a = 0.95 * (1.0 - r / max_radius) + 0.05
		if not _hit[i] and player.alive and absf(d - r) <= thickness and player.is_on_floor() \
				and absf(player.global_position.y - _centre.y) < 1.5:
			_hit[i] = true
			player.take_damage(damage * z.damage_scale, _centre)
			ClockSlowField.apply(player, slow_factor, slow_seconds, color)
			Sfx.play_at(slow_sound, player.global_position + Vector3.UP, 0.0, randf_range(0.95, 1.05))
