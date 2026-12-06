class_name SpeedwayGreaseThrowBehaviour
extends EnemyBehaviour
## Grease Monkey: hangs back at range and hurls junk from the pits. It stops,
## pulls a tyre or a spanner off its belt and rears back with it over its head
## (the telegraph: the held junk, a grunt, the threat ring), then throws:
## tyres are slow, heavy lobs that lead where the player is going; spanners
## are fast and flat, aimed straight at the player. Every third throw is a
## tyre. A headshot during the wind-up knocks the junk out of its hands.
## Between throws it holds its ground at mid range with a line of sight
## (go and get it), and still swings a spanner up close.

@export var min_range := 6.0
@export var max_range := 26.0
## Between throws it stands its ground (no closer) inside this range while it
## can see the player.
@export var hold_range := 15.0
@export var cooldown := 3.4
@export var windup := 0.85
@export var tyre_damage := 12.0
@export var tyre_speed := 13.0
@export var tyre_arc := 0.7
@export var spanner_damage := 8.0
@export var spanner_speed := 21.0
@export var spanner_arc := 0.08
## How much of the player's motion a tyre leads (0 = aims at the feet).
@export var lead := 0.5
@export var windup_sound: StringName = &"speedway_grease_heave"
@export var throw_sound: StringName = &"speedway_junk_throw"

## Fraction of the Throw clip at which the arms come forward.
const RELEASE_FRACTION := 15.0 / 28.0
## The right forearm bone, as the glTF import may name it.
const HAND_BONES: Array[String] = ["ForeArm.R", "ForeArm_R"]
## From the forearm bone's head to just past the hand, along the bone.
const HAND_REACH := 0.46

var _cool := 2.0
var _winding := 0.0
var _throws := 0
var _kind := SpeedwayJunk.Kind.SPANNER
var _anim: AnimationPlayer
var _held: Node3D


func on_ready(z: Zombie) -> void:
	_anim = z.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_cool = randf_range(1.0, cooldown)
	_throws = randi() % 3


func on_physics(z: Zombie, delta: float) -> bool:
	_cool -= delta
	if _winding > 0.0:
		_winding -= delta
		var to := z.target.global_position - z.global_position
		z.face_toward(Vector3(to.x, 0, to.z), delta * 2.0)
		z.move_with(Vector3.ZERO)
		if _winding <= 0.0:
			_release(z)
		return true
	if z.state != Zombie.State.CHASE or not z.target.alive:
		return false
	var d := z.distance_to_target()
	if d < min_range or d > max_range:
		return false
	var sight := z.has_line_of_sight()
	if _cool <= 0.0 and sight:
		_begin(z)
		return true
	if sight and d <= hold_range:
		var to := z.target.global_position - z.global_position
		z.face_toward(Vector3(to.x, 0, to.z), delta)
		z.move_with(Vector3.ZERO)
		return true
	return false


func on_hit(z: Zombie, amount: float, _hit_position: Vector3, headshot: bool) -> float:
	if headshot:
		interrupt(z)
	return amount


func interrupt(z: Zombie) -> void:
	if _winding <= 0.0:
		return
	_winding = 0.0
	_cool = cooldown * 0.6
	_drop_held()
	z.play_animation(&"Stagger", 0.05)
	Sfx.play_at(&"speedway_junk_clank", z.global_position + Vector3.UP * 2.0, -4.0, 1.2)


func on_death(_z: Zombie) -> void:
	_drop_held()


func is_winding_up() -> bool:
	return _winding > 0.0


func _begin(z: Zombie) -> void:
	_cool = cooldown * z.special_scale
	_winding = windup
	_throws += 1
	_kind = SpeedwayJunk.Kind.TYRE if _throws % 3 == 0 else SpeedwayJunk.Kind.SPANNER
	if _anim and _anim.has_animation("Throw"):
		var clip := _anim.get_animation("Throw")
		_anim.play("Throw", 0.1)
		_anim.speed_scale = clip.length * RELEASE_FRACTION / windup
	Sfx.play_at(windup_sound, z.global_position + Vector3.UP * 1.7, 0.0, randf_range(0.92, 1.08))
	_held = SpeedwayJunk.make_model(_kind)
	_mount_held(z)


## Puts the held junk in the right hand (at the end of the forearm bone), so
## the wind-up reads as "about to throw"; above the head if the rig has no such bone.
func _mount_held(z: Zombie) -> void:
	var skeletons := z.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		var skeleton := skeletons[0] as Skeleton3D
		for bone_name in HAND_BONES:
			var bone := skeleton.find_bone(bone_name)
			if bone < 0:
				continue
			var holder := BoneAttachment3D.new()
			holder.bone_name = bone_name
			skeleton.add_child(holder)
			holder.add_child(_held)
			_held.position = Vector3(0.0, HAND_REACH, 0.0)
			return
	z.add_child(_held)
	_held.position = Vector3(0, 2.2 * z.data.body_scale, -0.1)


func _drop_held() -> void:
	if is_instance_valid(_held):
		var holder := _held.get_parent()
		if holder is BoneAttachment3D:
			holder.queue_free()
		else:
			_held.queue_free()
	_held = null


func _release(z: Zombie) -> void:
	var from := _held.global_position if is_instance_valid(_held) else z.global_position + Vector3.UP * 2.2 * z.data.body_scale
	_drop_held()
	var aim := z.target.global_position + Vector3.UP * 0.9
	if _kind == SpeedwayJunk.Kind.TYRE:
		var t := clampf(z.distance_to_target() / tyre_speed, 0.0, 1.6)
		aim += z.target.velocity * Vector3(1, 0, 1) * t * lead
		SpeedwayJunk.hurl(z.get_parent(), from, aim, tyre_speed, tyre_damage * z.damage_scale, _kind, tyre_arc, z)
	else:
		SpeedwayJunk.hurl(z.get_parent(), from, aim, spanner_speed, spanner_damage * z.damage_scale, _kind, spanner_arc, z)
	Sfx.play_at(throw_sound, from, 0.0, randf_range(0.9, 1.05))
	z.play_animation(z.data.move_animation, 0.35)
