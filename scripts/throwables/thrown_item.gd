class_name ThrownItem
extends Node3D
## A throwable in flight and on the ground: the item from its model (the
## arms left out) at world_scale, spinning as it flies under throw_gravity,
## bouncing off what it hits (bounce_keep, at most `bounces` times) and then
## lying where it settled. Its effect (ThrowEffects) goes off when its fuse
## runs out, or on landing for an item without one (fuse 0): the Taffy Snare
## splats where it first lands; the Decoy Duck sits up and squeaks to lure,
## then pops.

const MASK := 5
const STEP_MAX := 1.0 / 60.0
## Nothing flies for ever (seconds).
const LIFE_MAX := 8.0

var data: ThrowableData
var controller: ThrowController
var velocity := Vector3.ZERO
var fuse_left := 0.0
var landed := false

var _model: Node3D
var _spin_axis := Vector3.RIGHT
var _bounced := 0
var _age := 0.0
var _done := false
var _lure_left := 0.0
var _squeak := 0.0


## Throws `t` from `from` with `vel`; `cooked` seconds of its fuse already burnt.
static func launch(parent: Node, owner_controller: ThrowController, t: ThrowableData, from: Vector3, vel: Vector3, cooked := 0.0) -> ThrownItem:
	var item := ThrownItem.new()
	item.data = t
	item.controller = owner_controller
	item.velocity = vel
	item.fuse_left = maxf(0.05, t.fuse - cooked) if t.fuse > 0.0 else 0.0
	parent.add_child(item)
	item.global_position = from
	return item


func _ready() -> void:
	_model = ThrownItem.item_model(data)
	if _model:
		add_child(_model)
		_model.scale = Vector3.ONE * data.world_scale
	_spin_axis = Vector3(1.0, randf_range(-0.2, 0.2), randf_range(-0.2, 0.2)).normalized()
	look_at_velocity()
	if data.effect == ThrowableData.Effect.BLAST:
		_fuse_sparks()


## The item alone from a throwable's model (the hand and arm removed).
static func item_model(t: ThrowableData) -> Node3D:
	if t == null or t.viewmodel == null:
		return null
	var full := t.viewmodel.instantiate() as Node3D
	var item := full.find_child("Item", true, false) as Node3D
	if item == null:
		return full
	full.remove_child(item)
	full.free()
	item.transform = Transform3D.IDENTITY
	for node in item.find_children("GripShape*", "Node3D", true, false):
		node.queue_free()
	_no_shadows(item)
	return item


static func _no_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_no_shadows(c)


func look_at_velocity() -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if flat.length() > 0.1:
		basis = Basis.looking_at(flat.normalized(), Vector3.UP)


func _physics_process(delta: float) -> void:
	if _done:
		return
	_age += delta
	if fuse_left > 0.0:
		fuse_left -= delta
		if fuse_left <= 0.0:
			_go_off()
			return
	if _lure_left > 0.0:
		_lure(delta)
		return
	if landed:
		return
	if _age > LIFE_MAX:
		_go_off()
		return
	var left := delta
	while left > 0.0 and not landed and not _done:
		var step := minf(left, STEP_MAX)
		left -= step
		_fly(step)
	if _model and not landed:
		_model.rotate(_spin_axis, deg_to_rad(data.spin) * delta)


func _fly(step: float) -> void:
	var nv := velocity + Vector3.DOWN * data.throw_gravity * step
	var to := global_position + nv * step
	var q := PhysicsRayQueryParameters3D.create(global_position, to, MASK)
	if controller and controller.player:
		q.exclude = [controller.player.get_rid()]
	var hit := controller.player.get_world_3d().direct_space_state.intersect_ray(q) if controller and controller.player else {}
	if hit.is_empty():
		global_position = to
		velocity = nv
		return
	var normal: Vector3 = hit["normal"]
	global_position = Vector3(hit["position"]) + normal * 0.04
	var struck := hit["collider"] as Zombie
	if data.fuse <= 0.0 and data.effect != ThrowableData.Effect.DECOY:
		# A snare splats where it first lands (on a zombie: at its feet).
		_go_off(struck)
		return
	Sfx.play_at(data.land_sound, global_position, -4.0, randf_range(0.92, 1.08), 8.0)
	if _bounced < data.bounces and nv.length() > 2.5 and struck == null:
		_bounced += 1
		velocity = nv.bounce(normal) * data.bounce_keep
		return
	if normal.y > 0.5 or struck != null or _bounced >= data.bounces:
		_settle(normal if normal.y > 0.5 else Vector3.UP)
	else:
		velocity = nv.bounce(normal) * data.bounce_keep


## Lies still where it landed (a decoy sits up and starts squeaking).
func _settle(up: Vector3) -> void:
	landed = true
	velocity = Vector3.ZERO
	# Down onto the floor below (it may have stopped against a zombie or a wall).
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.3, global_position + Vector3.DOWN * 3.0, WeaponController.MASK_WORLD))
	if not hit.is_empty():
		global_position = Vector3(hit["position"]) + Vector3.UP * 0.05 * data.world_scale
		up = hit["normal"]
	if _model:
		var fwd := -global_basis.z
		fwd = (fwd - up * fwd.dot(up)).normalized() if absf(fwd.dot(up)) < 0.95 else up.cross(Vector3.RIGHT).normalized()
		_model.global_basis = Basis.looking_at(fwd, up).scaled(Vector3.ONE * data.world_scale)
		_model.position = Vector3(0.0, 0.03 * data.world_scale, 0.0)
	if data.effect == ThrowableData.Effect.DECOY:
		_lure_left = data.effect_time
		ThrowEffects.start_lure(self)


## The decoy's few seconds on the ground: it rocks and squeaks, then pops.
func _lure(delta: float) -> void:
	_lure_left -= delta
	_squeak -= delta
	if _model:
		var k := sin(_age * 14.0)
		_model.rotation.z = k * 0.18
		_model.position.y = 0.03 * data.world_scale + absf(k) * 0.02
	if _squeak <= 0.0:
		_squeak = randf_range(0.45, 0.7)
		Sfx.play_at(&"toy_plush_squash", global_position, -2.0, randf_range(1.3, 1.6), 14.0)
	if _lure_left <= 0.0:
		_go_off()


func _go_off(struck: Zombie = null) -> void:
	if _done:
		return
	_done = true
	var at := global_position
	if struck:
		at = Vector3(struck.global_position.x, global_position.y, struck.global_position.z)
	if controller and is_instance_valid(controller):
		ThrowEffects.go_off(controller, data, at, velocity.normalized() if velocity.length() > 0.1 else Vector3.FORWARD, self)
	queue_free()


## Sparks off the burning fuse while it flies.
func _fuse_sparks() -> void:
	var tip := _model.find_child("FuseTip", true, false) as Node3D if _model else null
	var p := GPUParticles3D.new()
	p.amount = 18
	p.lifetime = 0.35
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 70.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 1.6
	m.gravity = Vector3(0, -3.0, 0)
	m.scale_min = 0.5
	m.scale_max = 1.0
	m.color = Color(1.0, 0.8, 0.3)
	p.process_material = m
	var quad := QuadMesh.new()
	quad.size = Vector2(0.03, 0.03)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1.0, 0.85, 0.4)
	quad.material = mat
	p.draw_pass_1 = quad
	(tip if tip else self).add_child(p)
