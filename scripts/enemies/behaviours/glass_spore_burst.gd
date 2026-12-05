class_name GlassSporeBurstBehaviour
extends EnemyBehaviour
## Spore Bloat (Night Conservatory): a walking spore sack. Within
## `trigger_range` of the player (and in sight) it stops and swells for
## `swell` seconds: it squats, puffs up and wobbles while a hiss rises (the
## tell), then bursts. It also bursts when it is shot down, wherever it is.
## The burst leaves a spore cloud (GlassSporeCloud) that slows and stings
## anyone inside: pop it at range, and step out of the ring.

@export var trigger_range := 3.2
@export var swell := 1.0
@export var radius := 3.6
@export var burst_damage := 9.0
@export var cloud_seconds := 5.5
@export var damage_per_second := 3.0
@export_range(0.1, 1.0) var slow := 0.5
@export var swell_clip: StringName = &"Crouch"
@export var swell_sound: StringName = &"glass_bloat_swell"

var _swelling := 0.0
var _base_scale := Vector3.ONE


func on_physics(z: Zombie, delta: float) -> bool:
	if _swelling > 0.0:
		_swelling -= delta
		var k := clampf(1.0 - _swelling / swell, 0.0, 1.0)
		var wobble := 0.04 * sin(k * 40.0) * k
		z.model_root.scale = _base_scale * Vector3(1.0 + 0.3 * k + wobble, 1.0 + 0.12 * k - wobble, 1.0 + 0.3 * k + wobble)
		z.move_with(Vector3.ZERO)
		if _swelling <= 0.0:
			z.take_hit(z.health + 1.0, z.global_position + Vector3.UP * z.data.body_scale, Vector3.ZERO, &"spore_burst", false)
		return true
	if z.state != Zombie.State.CHASE or not z.target.alive:
		return false
	var to := z.target.global_position - z.global_position
	if Vector2(to.x, to.z).length() <= trigger_range and absf(to.y) < 2.0 and z.has_line_of_sight():
		_swelling = swell
		_base_scale = z.model_root.scale
		z.play_animation(swell_clip, 0.1)
		Sfx.play_at(swell_sound, z.global_position + Vector3.UP, 0.0, randf_range(0.95, 1.08))
		return true
	return false


func on_death(z: Zombie) -> void:
	_swelling = 0.0
	var cloud := GlassSporeCloud.new()
	cloud.radius = radius
	cloud.burst_damage = burst_damage
	cloud.cloud_seconds = cloud_seconds
	cloud.damage_per_second = damage_per_second
	cloud.slow = slow
	z.get_parent().add_child(cloud)
	cloud.global_position = z.global_position


func is_winding_up() -> bool:
	return _swelling > 0.0
