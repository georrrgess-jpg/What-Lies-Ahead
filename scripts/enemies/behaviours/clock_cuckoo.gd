class_name ClockCuckooBehaviour
extends EnemyBehaviour
## Cuckoo (The Gearworks): it does not come in through the doors. As it spawns
## it picks a cuckoo hatch (ClockHatch, group "clock_hatch") at a fair distance
## from the player, preferring one on the player's level, and bursts out of it
## with a cry while the hatch doors fly open. It skitters fast; at mid range
## with a clear run it crouches and cries out (the telegraph: the Crouch clip,
## the call, the threat ring), then darts in a straight line at high speed,
## steering only a little, so a sidestep makes it overshoot. A dart that
## connects hurts and shoves; after a dart it stops to shake itself off.

enum Phase { NONE, WINDUP, DART, RECOVER }

## Hatch distance from the player: not closer than `hatch_min`, at most `hatch_max`.
@export var hatch_min := 9.0
@export var hatch_max := 30.0
## A hatch rests this long after a cuckoo comes out of it.
@export var hatch_rest := 2.5
@export var min_range := 4.0
@export var max_range := 15.0
@export var windup := 0.55
@export var dart_speed := 12.0
@export var dart_time := 0.85
@export var steer_degrees := 24.0
@export var recover_time := 0.9
@export var cooldown := 4.0
@export var damage := 13.0
@export var hit_radius := 1.25
@export var shove := 7.0
@export var call_sound: StringName = &"clock_cuckoo_call"
@export var dart_sound: StringName = &"clock_cuckoo_dart"

var _phase := Phase.NONE
var _time := 0.0
var _cool := 2.0
var _dir := Vector3.FORWARD
var _hit := false


func on_ready(z: Zombie) -> void:
	_cool = randf_range(1.2, cooldown)
	var hatch := _pick_hatch(z)
	if hatch == null:
		return
	hatch.pop()
	var into := hatch.global_basis.z.normalized()
	z.global_position = hatch.global_position + into * 0.4
	z.rotation.y = atan2(into.x, into.z)
	z.reset_stall(false)


func on_physics(z: Zombie, delta: float) -> bool:
	_cool -= delta
	match _phase:
		Phase.WINDUP:
			return _windup(z, delta)
		Phase.DART:
			return _dart(z, delta)
		Phase.RECOVER:
			return _recover(z, delta)
	if _cool <= 0.0 and z.state == Zombie.State.CHASE and z.target.alive:
		var d := z.distance_to_target()
		if d >= min_range and d <= max_range and absf(z.target.global_position.y - z.global_position.y) < 1.2 \
				and z.has_line_of_sight() and _clear_path(z):
			_phase = Phase.WINDUP
			_time = windup
			_dir = _flat(z.target.global_position - z.global_position).normalized()
			z.play_animation(&"Crouch", 0.08)
			Sfx.play_at(call_sound, z.global_position + Vector3.UP * 1.6, 0.0, randf_range(1.05, 1.2))
			return true
	return false


func is_winding_up() -> bool:
	return _phase == Phase.WINDUP or _phase == Phase.DART


## Breaks the wind-up (not a dart already under way).
func interrupt(z: Zombie) -> void:
	if _phase == Phase.WINDUP:
		_phase = Phase.NONE
		_cool = cooldown * 0.5
		z.play_animation(z.data.move_animation, 0.15)


## A free hatch on the player's level and at a fair distance (the nearest
## such), else any free hatch in range, else none (it uses its spawn door).
func _pick_hatch(z: Zombie) -> ClockHatch:
	if z.target == null:
		return null
	var player := z.target.global_position
	var best: ClockHatch = null
	var best_score := INF
	for node in z.get_tree().get_nodes_in_group("clock_hatch"):
		var h := node as ClockHatch
		if h == null or not h.is_free(hatch_rest):
			continue
		var d := _flat(h.global_position - player).length()
		if d < hatch_min or d > hatch_max:
			continue
		var score := d + absf(h.global_position.y - player.y) * 6.0 + randf() * 6.0
		if score < best_score:
			best_score = score
			best = h
	return best


func _windup(z: Zombie, delta: float) -> bool:
	_time -= delta
	var to := _flat(z.target.global_position - z.global_position)
	if to.length() > 0.1:
		_dir = to.normalized()
	z.face_toward(_dir, delta * 4.0)
	z.move_with(Vector3.ZERO)
	if _time <= 0.0:
		_phase = Phase.DART
		_time = dart_time
		_hit = false
		z.play_animation(&"Dart", 0.06)
		Sfx.play_at(dart_sound, z.global_position + Vector3.UP, 1.0, randf_range(0.95, 1.05))
	return true


func _dart(z: Zombie, delta: float) -> bool:
	_time -= delta
	var to := _flat(z.target.global_position - z.global_position)
	if to.length() > 0.5 and not _hit:
		var angle := _dir.signed_angle_to(to.normalized(), Vector3.UP)
		var step := deg_to_rad(steer_degrees) * delta
		_dir = _dir.rotated(Vector3.UP, clampf(angle, -step, step))
	z.face_toward(_dir, delta * 10.0)
	z.move_with(_dir * dart_speed)
	if not _hit and z.target.alive and to.length() <= hit_radius and absf(z.target.global_position.y - z.global_position.y) < 1.5:
		_hit = true
		z.target.take_damage(damage * z.damage_scale, z.global_position)
		z.target.velocity += _dir * shove + Vector3.UP * 2.0
		Sfx.play_at(&"zombie_swipe", z.global_position + Vector3.UP, 0.0, 1.3)
		_time = minf(_time, 0.15)
	var blocked := _time < dart_time - 0.25 and _flat(z.get_real_velocity()).length() < dart_speed * 0.3
	if _time <= 0.0 or blocked:
		_phase = Phase.RECOVER
		_time = recover_time
		z.play_animation(&"Stagger", 0.1)
	return true


func _recover(z: Zombie, delta: float) -> bool:
	_time -= delta
	z.move_with(_dir * dart_speed * 0.2 * clampf(_time / recover_time - 0.5, 0.0, 1.0))
	if _time <= 0.0:
		_phase = Phase.NONE
		_cool = cooldown
		z.play_animation(z.data.move_animation, 0.2)
	return true


## Nothing solid at knee height between the cuckoo and the player.
func _clear_path(z: Zombie) -> bool:
	var from := z.global_position + Vector3.UP * 0.5
	var to := z.target.global_position + Vector3.UP * 0.5
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = [z.get_rid()]
	return z.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
