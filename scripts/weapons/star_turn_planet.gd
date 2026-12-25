class_name StarTurnPlanet
extends Node3D
## One planet flung by the Star Turn (scripts/weapons/modes/star_turn_mode.gd).
##
## It flies dead straight at WeaponData.projectile_speed (no drop) for
## max_range, drawing a short streak of its own light. The first zombie it
## meets takes the weapon's damage (headshot_multiplier on the head) and
## keeps the planet as a moon (StarTurnMoon.capture): it circles that zombie
## and knocks the others it sweeps through. A zombie the hit kills hands the
## moon straight on. Scenery breaks the planet in a puff of glass.

const MASK_WORLD := 1
const MASK_ENEMIES := 4
## The streak: points kept, its width at the planet (m) and its opacity.
const TRAIL := 5
const TRAIL_WIDTH := 0.2
const TRAIL_ALPHA := 0.8
## Near the camera the planet is drawn smaller, so the muzzle is not hidden.
const NEAR_EYE := 2.0
const HIT_SOUND := &"stt_knock"
const BREAK_SOUND := &"stt_break"

var weapon: WeaponData
var controller: WeaponController
## Which of the six planets this is (0-5, firing order).
var index := 0
var velocity := Vector3.ZERO
var _age := 0.0
var _flown := 0.0
var _cast_from := Vector3.ZERO
var _body: StarTurnBody
var _trail: MeshInstance3D
var _trail_mesh: ImmediateMesh
var _history := PackedVector3Array()
var _query: PhysicsRayQueryParameters3D


## Flings planet `planet_index` of `w` from `from` along `dir`; its first
## step is cast from `eye` (so a zombie right at the muzzle is struck).
static func launch(parent: Node, from: Vector3, dir: Vector3, eye: Vector3, planet_index: int, w: WeaponData,
		owner_controller: WeaponController) -> StarTurnPlanet:
	var p := StarTurnPlanet.new()
	p.weapon = w
	p.controller = owner_controller
	p.index = planet_index
	p.velocity = dir.normalized() * w.projectile_speed
	p._cast_from = eye
	parent.add_child(p)
	p.global_position = from
	return p


func _ready() -> void:
	_body = StarTurnBody.make(index, weapon.projectile_size)
	add_child(_body)
	_trail_mesh = ImmediateMesh.new()
	_trail = MeshInstance3D.new()
	_trail.mesh = _trail_mesh
	_trail.top_level = true
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)
	_trail.global_transform = Transform3D.IDENTITY
	_query = PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.FORWARD, MASK_WORLD | MASK_ENEMIES)
	_query.exclude = [controller.player.get_rid()]


func _physics_process(delta: float) -> void:
	if not is_instance_valid(controller) or not is_instance_valid(controller.player):
		queue_free()
		return
	_age += delta
	var from := global_position
	var to := from + velocity * delta
	_query.from = from if _age > delta else _cast_from
	_query.to = to
	var hit := get_world_3d().direct_space_state.intersect_ray(_query)
	if not hit.is_empty():
		var z := hit["collider"] as Zombie
		if z and not z.is_dead():
			_strike(z, hit["position"])
		else:
			_break(hit["position"], hit["normal"])
		return
	_flown += from.distance_to(to)
	global_position = to
	if _flown >= weapon.max_range:
		queue_free()


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var near := clampf(cam.global_position.distance_to(global_position) / NEAR_EYE, 0.3, 1.0) if cam else 1.0
	_body.size = near
	_draw_trail(cam)


## The direct hit on `z` at `at`; the planet stays as its moon.
func _strike(z: Zombie, at: Vector3) -> void:
	var dir := velocity.normalized()
	var head := z.is_head_hit(at, at - dir * 0.6)
	var dmg := weapon.damage * (weapon.headshot_multiplier if head else 1.0)
	var around := z.global_position
	controller.ring_hit(weapon, z, at, dir, dmg, head)
	Sfx.play_at(HIT_SOUND, at, -2.0, randf_range(0.96, 1.04), 14.0)
	WeaponFx.flash(get_parent(), at, StarTurnBody.light(index), 0.45, 0.14)
	StarTurnMoon.capture(controller, weapon, z, at, around, dir, index)
	queue_free()


## Broken on scenery: a puff of glass in the planet's colours.
func _break(at: Vector3, normal: Vector3) -> void:
	var look: Array = StarTurnBody.LOOKS[index]
	WeaponFx.burst(get_parent(), at + normal * 0.05, normal, [look[2], look[0], Color.WHITE], 9, 3.2, 0.3, 0.035, 70.0)
	WeaponFx.flash(get_parent(), at + normal * 0.08, look[2], 0.35, 0.12)
	Sfx.play_at(BREAK_SOUND, at, -6.0, randf_range(0.95, 1.06), 12.0)
	queue_free()


## A short streak of the planet's light behind it.
func _draw_trail(cam: Camera3D) -> void:
	if _history.is_empty():
		_history.resize(TRAIL)
		_history.fill(global_position)
	for i in range(TRAIL - 1, 0, -1):
		_history[i] = _history[i - 1]
	_history[0] = global_position
	var c := StarTurnBody.light(index)
	c.a = TRAIL_ALPHA if cam and cam.global_position.distance_to(global_position) > NEAR_EYE * 0.6 else 0.0
	StarTurnBody.draw_trail(_trail_mesh, _history, Vector2(TRAIL_WIDTH, TRAIL_WIDTH * 0.25), c, cam.global_position if cam else Vector3.ZERO)
