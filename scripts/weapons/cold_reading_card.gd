class_name ColdReadingCard
extends Node3D
## One card dealt by the Cold Reading (ColdReadingMode): a glowing card that
## flies dead straight at WeaponData.projectile_speed, spinning, for the
## weapon's range. A plain card shows its lattice back and is a plain hit on
## the first zombie it touches (headshots count). A fated card flies face up,
## bigger and brighter, with its sign on it and a streak of its colour, and
## does what its sign says when it lands (ColdReadingFates): the Sun bursts,
## the Moon hushes what is near, the Star flies on through.
##
## A card aimed just beside a zombie (ColdReadingMode.launch) bends a little
## toward it as it flies: never more than TURN_RATE.

const MASK_WORLD := 1
const MASK_ENEMIES := 4
const SHADER := preload("res://art/shaders/aura_fortune_card.gdshader")
## A plain card (metres), and how much bigger a fated one is.
const SIZE := Vector2(0.1, 0.16)
const FATED_SCALE := 1.45
## The card leaves the little viewmodel small and reaches its size over this many metres.
const GROW := 2.5
## How far the card's face leans back toward the thrower (radians), and how
## fast a plain and a fated card spin (rad/s).
const LEAN := 0.95
const SPIN := 22.0
const FATED_SPIN := 4.5
## The most a card bends toward a zombie beside the crosshair (rad/s).
const TURN_RATE := 0.6
const STREAK_LENGTH := 0.5
const FATED_STREAK := 1.3
## A plain card's back, and the paper it throws up on a hit.
const BACK := Color(0.26, 0.09, 0.5)
const PAPER: Array[Color] = [Color(0.86, 0.72, 1.0), Color(1.0, 0.84, 0.4), Color(0.45, 0.2, 0.8)]

var mode: ColdReadingMode
var kind := 0
var velocity := Vector3.ZERO
var target: Zombie
var _fuse := 0.0
var _travelled := 0.0
var _spin := 0.0
var _pierced := 0
var _from := Vector3.ZERO
var _quad: MeshInstance3D
var _streak: MeshInstance3D
var _exclude: Array[RID] = []

static var _quad_mesh: QuadMesh
static var _streak_mesh: BoxMesh
static var _mats := {}
static var _streak_mats := {}


## Deals a card of `owner_mode`'s weapon with sign `card_kind` from `from`
## along `dir`; `seek_target` is the zombie it may bend toward (or null).
static func launch(owner_mode: ColdReadingMode, card_kind: int, from: Vector3, dir: Vector3, seek_target: Zombie) -> void:
	var player := owner_mode.controller.player
	var level := player.get_parent()
	if level == null:
		return
	var c := ColdReadingCard.new()
	c.mode = owner_mode
	c.kind = card_kind
	c.velocity = dir * owner_mode.data.projectile_speed
	c.target = seek_target
	c._fuse = owner_mode.data.max_range / owner_mode.data.projectile_speed
	c._spin = randf() * TAU
	c._exclude = [player.get_rid()]
	c._from = from
	level.add_child(c)
	c.global_position = from
	c._orient()


## The card's material for sign `card_kind` (shared by every card of that sign).
static func card_material(card_kind: int) -> ShaderMaterial:
	if not _mats.has(card_kind):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("symbol", ColdReadingMode.SYMBOLS[card_kind])
		m.set_shader_parameter("glow", ColdReadingMode.COLORS[card_kind])
		m.set_shader_parameter("back", BACK)
		m.set_shader_parameter("strength", 1.0 if card_kind == ColdReadingMode.PLAIN else 1.25)
		_mats[card_kind] = m
	return _mats[card_kind]


func _ready() -> void:
	if _quad_mesh == null:
		_quad_mesh = QuadMesh.new()
		_quad_mesh.size = SIZE
		_streak_mesh = BoxMesh.new()
		_streak_mesh.size = Vector3(1.0, 1.0, 1.0)
	_quad = MeshInstance3D.new()
	_quad.mesh = _quad_mesh
	_quad.material_override = card_material(kind)
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_quad)
	_streak = MeshInstance3D.new()
	_streak.mesh = _streak_mesh
	_streak.material_override = _streak_material(kind)
	_streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_streak)


func _physics_process(delta: float) -> void:
	_fuse -= delta
	if _fuse <= 0.0 or not is_instance_valid(mode.controller):
		_finish(global_position)
		return
	_steer(delta)
	var from := global_position
	var to := from + velocity * delta
	var dir := velocity.normalized()
	var space := get_world_3d().direct_space_state
	# A Star passes through zombies: more than one may stand in a single step.
	for _i in ColdReadingMode.STAR_PIERCE + 2:
		var query := PhysicsRayQueryParameters3D.create(from, to, MASK_WORLD | MASK_ENEMIES)
		query.exclude = _exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		var at: Vector3 = hit["position"]
		var z := hit["collider"] as Zombie
		if z == null:
			_land(hit, dir)
			return
		_exclude.append(z.get_rid())
		from = at
		if z.is_dead():
			continue
		if not _strike(z, at, dir):
			_finish(at)
			return
	_travelled += global_position.distance_to(to)
	global_position = to
	_spin += delta * (SPIN if kind == ColdReadingMode.PLAIN else FATED_SPIN)
	_orient()


## The card struck zombie `z`. Returns true when it flies on (a Star with zombies left to pass).
func _strike(z: Zombie, at: Vector3, dir: Vector3) -> bool:
	match kind:
		ColdReadingMode.SUN:
			ColdReadingFates.sun(mode, at, dir, z)
		ColdReadingMode.MOON:
			mode.card_hit(z, at, dir)
			ColdReadingFates.moon(mode, at, z)
		ColdReadingMode.STAR:
			ColdReadingFates.star(mode, z, at, dir)
			_pierced += 1
			return _pierced < ColdReadingMode.STAR_PIERCE
		_:
			mode.card_hit(z, at, dir)
			WeaponFx.burst(get_parent(), at, -dir, PAPER, 5, 2.2, 0.25, 0.03)
	return false


## The card met scenery: a scuff and a pinch of paper, or its sign going off there.
func _land(hit: Dictionary, dir: Vector3) -> void:
	var at: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	match kind:
		ColdReadingMode.SUN:
			ColdReadingFates.sun(mode, at + normal * 0.15, dir, null)
		ColdReadingMode.MOON:
			ColdReadingFates.moon(mode, at + normal * 0.15, null)
		_:
			ImpactMarks.scuff(get_parent(), hit, dir, mode.data)
			var colors: Array = PAPER if kind == ColdReadingMode.PLAIN else [Color.WHITE, ColdReadingMode.COLORS[kind]]
			WeaponFx.burst(get_parent(), at + normal * 0.04, normal, colors, 6, 2.0, 0.3, 0.03)
	_finish(at)


## The card is gone; a Star leaves its line hanging in the air for a moment.
func _finish(at: Vector3) -> void:
	if kind == ColdReadingMode.STAR:
		ColdReadingFates.star_line(get_parent(), _from, at)
	queue_free()


## Bends toward the zombie beside the crosshair, a little.
func _steer(delta: float) -> void:
	if target == null or not is_instance_valid(target) or target.is_dead():
		target = null
		return
	var want := target.global_position + Vector3.UP * 1.05 * target.data.body_scale - global_position
	var dir := velocity.normalized()
	var angle := dir.angle_to(want)
	if angle < 0.0005 or angle > 0.6:
		return
	velocity = dir.slerp(want.normalized(), minf(1.0, TURN_RATE * delta / angle)) * velocity.length()


## A plain card shows its back to the thrower, a fated one its face; both
## lean back so they read from behind, spin about their own middle and trail a streak.
func _orient() -> void:
	var dir := velocity.normalized()
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	var fated := kind != ColdReadingMode.PLAIN
	var b := Basis.looking_at(dir, up)
	var face := b * Basis(Vector3.RIGHT, -LEAN) if fated else b * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, LEAN)
	var grow := lerpf(0.2, 1.0, clampf(_travelled / GROW, 0.0, 1.0)) * (FATED_SCALE if fated else 1.0)
	_quad.basis = (face * Basis(Vector3.BACK, _spin)).scaled_local(Vector3.ONE * grow)
	var length := minf(FATED_STREAK if fated else STREAK_LENGTH, _travelled)
	var width := (0.05 if fated else 0.02) * grow
	_streak.transform = Transform3D(b.scaled_local(Vector3(width, width * 0.4, maxf(0.01, length))), dir * -length * 0.5)


static func _streak_material(card_kind: int) -> StandardMaterial3D:
	if not _streak_mats.has(card_kind):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(ColdReadingMode.COLORS[card_kind], 0.3 if card_kind == ColdReadingMode.PLAIN else 0.55)
		_streak_mats[card_kind] = m
	return _streak_mats[card_kind]
