class_name ClockPendulum
extends Node3D
## One of the Gearworks' great pendulums: it hangs from its pivot (this node's
## origin) and swings across a pendulum bridge about its local X axis, so the
## bob sweeps along local Z. A player or zombie the bob passes through is hurt
## and thrown along the swing; the bridge has a gap in its railing where the
## bob crosses, so a hit there can knock you off the bridge to the floor below.
##
## Readable and fair: a tick at the end of every swing, a whoosh as it passes
## the bottom, and a warning strip on the deck that glows brighter the closer
## the bob is to the bridge. The bob has no collider: it moves bodies only by
## giving them velocity, which they spend through their own move_and_slide, so
## it can never push anything through a wall or floor.

@export var length := 23.5
@export var amplitude_degrees := 22.0
@export var bob_radius := 1.3
@export var damage := 16.0
## Velocity (m/s) given along the swing on a hit.
@export var shove := 9.0
@export var zombie_damage := 60.0
## Start of the swing (0..1 of a period), so the two pendulums alternate.
@export var phase := 0.0
## The deck strip that glows as the bob comes near (its own material).
@export var warning: NodePath
@export var tick_sound: StringName = &"clock_tick"
@export var whoosh_sound: StringName = &"clock_pendulum_whoosh"
@export var hit_sound: StringName = &"clock_pendulum_hit"

## Seconds before the same body can be hit again.
const HIT_GAP := 1.2

var _period := 1.0
var _time := 0.0
var _base := Basis()
var _last_angle := 0.0
var _last_speed := 0.0
var _hits := {}
var _warning_mat: StandardMaterial3D
var _director: Node


func _ready() -> void:
	_base = basis
	_period = TAU * sqrt(length / 9.8)
	_time = phase * _period
	var w := get_node_or_null(warning) as MeshInstance3D
	if w:
		_warning_mat = w.material_override as StandardMaterial3D


func _physics_process(delta: float) -> void:
	_time += delta
	var angle := deg_to_rad(amplitude_degrees) * sin(TAU * _time / _period)
	basis = _base * Basis(Vector3.RIGHT, angle)
	var speed := angle - _last_angle
	if speed * _last_speed < 0.0:
		Sfx.play_at(tick_sound, _bob(), -2.0, randf_range(0.97, 1.03), 30.0)
	if _last_angle * angle < 0.0:
		Sfx.play_at(whoosh_sound, _bob(), 0.0, randf_range(0.95, 1.05), 22.0)
	_last_angle = angle
	_last_speed = speed
	if _warning_mat:
		var near := 1.0 - clampf(absf(angle) / deg_to_rad(amplitude_degrees), 0.0, 1.0)
		_warning_mat.emission_energy_multiplier = 0.4 + 3.2 * near * near
	for key in _hits.keys():
		_hits[key] -= delta
		if _hits[key] <= 0.0:
			_hits.erase(key)
	if absf(angle) > deg_to_rad(amplitude_degrees) * 0.5:
		return
	var bob := _bob()
	var along := global_basis.z.normalized() * signf(speed)
	_strike_player(bob, along)
	_strike_zombies(bob, along)


## The bob's centre in world space.
func _bob() -> Vector3:
	return global_transform * Vector3(0.0, -length, 0.0)


func _strike_player(bob: Vector3, along: Vector3) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or not player.alive or _hits.has(player.get_instance_id()):
		return
	var chest := player.global_position + Vector3.UP * 0.9
	if Geometry3D.get_closest_point_to_segment(bob, chest - Vector3.UP * 0.8, chest + Vector3.UP * 0.8).distance_to(bob) > bob_radius + 0.45:
		return
	_hits[player.get_instance_id()] = HIT_GAP
	player.take_damage(damage, bob - along * 2.0)
	player.velocity += along * shove + Vector3.UP * 3.5
	player.add_shake(0.5)
	Sfx.play_at(hit_sound, chest, 3.0, randf_range(0.95, 1.05))


func _strike_zombies(bob: Vector3, along: Vector3) -> void:
	for node in get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z.is_dead() or _hits.has(z.get_instance_id()):
			continue
		var chest := z.global_position + Vector3.UP * 1.0
		if chest.distance_to(bob) > bob_radius + 0.7:
			continue
		_hits[z.get_instance_id()] = HIT_GAP
		z.knockback(along * shove * 1.2 + Vector3.UP * 2.0)
		z.take_hit(zombie_damage, chest, along, &"pendulum", false)
		Sfx.play_at(hit_sound, chest, 0.0, randf_range(0.9, 1.0))
