class_name ThrowStatus
extends Node3D
## What throwables do to one zombie, added as its child on first use
## (ThrowStatus.of(z)), so enemies need no changes. It puts a ThrowHold
## behaviour at the front of the zombie's behaviours while anything is
## active and takes it out again afterwards:
##
##   root   stuck fast (no chase movement; it can still swipe at arm's length)
##   slow   a chase speed share for this frame (a puddle sets it every frame)
##   stun   no movement or attack: it staggers on the spot (a Pinwheel Flash)
##   mark   a glowing diamond over it, seen through walls (a Pinwheel Flash)
##   lure   it walks to a decoy instead of the player and waits by it

const NODE_NAME := "ThrowStatus"
const MARK_HEIGHT := 2.25
## How close a lured zombie walks to the decoy before it stands over it.
const LURE_NEAR := 1.3
const REPATH := 0.35

var zombie: Zombie
var root_left := 0.0
var stun_left := 0.0
var mark_left := 0.0
var lure_left := 0.0
var lure_target: Node3D
## A chase speed share asked for this frame (1 = none).
var slow := 1.0

var _hold: ThrowHold
var _mark: MeshInstance3D
var _repath := 0.0

static var _mark_mesh: QuadMesh
static var _mark_mat: StandardMaterial3D


## The throw status of `z`, created on first use.
static func of(z: Zombie) -> ThrowStatus:
	var existing := z.get_node_or_null(NODE_NAME) as ThrowStatus
	if existing:
		return existing
	var s := ThrowStatus.new()
	s.name = NODE_NAME
	s.zombie = z
	z.add_child(s)
	return s


## Every zombie lured to `item` goes back to the player.
static func end_lures(item: Node3D) -> void:
	if item == null or not item.is_inside_tree():
		return
	for node in item.get_tree().get_nodes_in_group("zombies"):
		var s := (node as Node).get_node_or_null(NODE_NAME) as ThrowStatus
		if s and s.lure_target == item:
			s.lure_left = 0.0
			s.lure_target = null


func root(seconds: float) -> void:
	root_left = maxf(root_left, seconds)
	_engage()


## Stuns for `seconds` (a stagger on the spot) and marks for `mark_seconds`.
func stun(seconds: float, mark_seconds: float) -> void:
	if seconds > 0.0:
		zombie.interrupt()
		stun_left = maxf(stun_left, seconds)
	else:
		zombie.interrupt()
	mark_left = maxf(mark_left, mark_seconds)
	_show_mark(true)
	_engage()


## Slows it to `share` of its chase speed this frame (a puddle under it).
func slow_to(share: float) -> void:
	slow = minf(slow, share)
	_engage()


func lure(target: Node3D, seconds: float) -> void:
	lure_target = target
	lure_left = seconds
	_repath = 0.0
	_engage()


func _engage() -> void:
	if _hold == null:
		_hold = ThrowHold.new()
		_hold.status = self
	if not zombie.behaviours.has(_hold):
		zombie.behaviours.insert(0, _hold)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	root_left = maxf(0.0, root_left - delta)
	stun_left = maxf(0.0, stun_left - delta)
	lure_left = maxf(0.0, lure_left - delta)
	if lure_target != null and (lure_left <= 0.0 or not is_instance_valid(lure_target)):
		lure_target = null
	if mark_left > 0.0:
		mark_left = maxf(0.0, mark_left - delta)
		if mark_left <= 0.0:
			_show_mark(false)
	if zombie.is_dead():
		_show_mark(false)
	if not active() and mark_left <= 0.0 and slow >= 1.0:
		zombie.behaviours.erase(_hold)
		set_physics_process(false)


## True while it holds the zombie in any way.
func active() -> bool:
	return root_left > 0.0 or stun_left > 0.0 or lure_target != null


## ThrowHold's frame: true when it moved the zombie itself.
func drive(z: Zombie, delta: float) -> bool:
	var speed_share := slow
	slow = 1.0
	if z.state == Zombie.State.DEAD or z.state == Zombie.State.EMERGE:
		return false
	if stun_left > 0.0:
		z.move_with(Vector3.ZERO)
		return true
	if root_left > 0.0:
		z.speed_multiplier *= 0.0
		return false
	if lure_target != null and z.state == Zombie.State.CHASE:
		return _walk_to_lure(z, delta, speed_share)
	if speed_share < 1.0:
		z.speed_multiplier *= speed_share
	return false


func _walk_to_lure(z: Zombie, delta: float, speed_share: float) -> bool:
	var goal := lure_target.global_position
	var to := goal - z.global_position
	to.y = 0.0
	if to.length() < LURE_NEAR:
		z.face_toward(to, delta)
		z.move_with(Vector3.ZERO)
		return true
	_repath -= delta
	if _repath <= 0.0:
		_repath = REPATH
		z.nav.target_position = goal
	var dir := to.normalized()
	if not z.nav.is_navigation_finished():
		var step := z.nav.get_next_path_position() - z.global_position
		step.y = 0.0
		if step.length() > 0.05:
			dir = step.normalized()
	z.face_toward(dir, delta)
	z.move_with(dir * z.speed * speed_share)
	return true


func _show_mark(on: bool) -> void:
	if not on:
		if _mark:
			_mark.queue_free()
			_mark = null
		return
	if _mark:
		return
	if _mark_mesh == null:
		_mark_mesh = QuadMesh.new()
		_mark_mesh.size = Vector2(0.42, 0.42)
		_mark_mat = StandardMaterial3D.new()
		_mark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_mark_mat.no_depth_test = true
		_mark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mark_mat.albedo_texture = _diamond()
		_mark_mat.albedo_color = Color(0.55, 0.98, 1.0, 0.95)
		_mark_mat.render_priority = 2
	_mark = MeshInstance3D.new()
	_mark.mesh = _mark_mesh
	_mark.material_override = _mark_mat
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mark)
	_mark.position = Vector3(0.0, MARK_HEIGHT * zombie.data.body_scale, 0.0)


## A soft diamond outline, drawn once.
static func _diamond() -> ImageTexture:
	var n := 48
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := absf(x - n * 0.5 + 0.5) + absf(y - n * 0.5 + 0.5)
			var ring := 1.0 - clampf(absf(d - n * 0.36) / 3.0, 0.0, 1.0)
			var core := 1.0 - clampf((d - n * 0.12) / 2.0, 0.0, 1.0)
			var a := maxf(ring, core)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)
