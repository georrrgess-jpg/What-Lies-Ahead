extends Node3D
## A giant potted flytrap in the Night Conservatory (a readable hazard). It
## sways with its jaws ajar. When the player comes within `trigger` metres it
## gapes wide, its maw and the ring on the floor glow brighter and a dry rattle
## rises for `tell` seconds; then it snaps shut. A player still inside `reach`
## is bitten (damage and a short root). Then it chews for `cooldown` seconds.
## Drives the model's JawTop and JawBottom nodes (pivoted on their hinge).

@export var trigger := 2.6
@export var reach := 2.4
@export var tell := 0.8
@export var damage := 14.0
@export var root_seconds := 0.6
@export var cooldown := 4.0
@export var color := Color(1.0, 0.3, 0.55)

const IDLE_OPEN := 0.35
const WIDE_OPEN := 0.95

var _top: Node3D
var _bottom: Node3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _state := 0            # 0 idle, 1 telling, 2 shut
var _clock := 0.0
var _time := 0.0
var _open := IDLE_OPEN


func _ready() -> void:
	_top = find_child("JawTop", true, false) as Node3D
	_bottom = find_child("JawBottom", true, false) as Node3D
	_time = fposmod(global_position.x * 0.7 + global_position.z * 0.3, 6.0)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 4
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = Color(color, 0.18)
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.scale = Vector3(reach, 0.3, reach)
	_ring.position.y = 0.04
	add_child(_ring)
	_pose(IDLE_OPEN)


func _physics_process(delta: float) -> void:
	_time += delta
	_clock -= delta
	var player := get_tree().get_first_node_in_group("player") as Player
	match _state:
		0:
			_open = move_toward(_open, IDLE_OPEN + 0.08 * sin(_time * 1.7), delta * 2.0)
			_ring_mat.albedo_color = Color(color, 0.18)
			if _clock <= 0.0 and player and player.alive and _near(player, trigger):
				_state = 1
				_clock = tell
				Sfx.play_at(&"glass_trap_tell", global_position + Vector3.UP * 1.7, 0.0, randf_range(0.95, 1.05), 12.0)
		1:
			var k := 1.0 - _clock / tell
			_open = lerpf(_open, WIDE_OPEN + 0.04 * sin(_time * 40.0), minf(1.0, delta * 10.0))
			_ring_mat.albedo_color = Color(color.lightened(0.3 * k), 0.3 + 0.6 * k)
			_ring.scale = Vector3(reach, 0.3 + 1.5 * k, reach)
			if _clock <= 0.0:
				_snap(player)
		2:
			_open = move_toward(_open, 0.0, delta * 12.0)
			_ring_mat.albedo_color = Color(color, 0.1)
			if _clock <= 0.0:
				_state = 0
				_clock = 0.6
	_pose(_open)


func _snap(player: Player) -> void:
	_state = 2
	_clock = cooldown
	_open = 0.0
	_ring.scale = Vector3(reach, 0.3, reach)
	Sfx.play_at(&"glass_trap_snap", global_position + Vector3.UP * 1.7, 3.0, randf_range(0.95, 1.05), 16.0)
	Fx.impact(get_parent(), global_position + Vector3.UP * 1.7, Vector3.UP, color)
	if player and player.alive and _near(player, reach):
		player.take_damage(damage, global_position + Vector3.UP * 1.0)
		GlassSnare.root(player, root_seconds)


func _near(player: Player, distance: float) -> bool:
	var d := player.global_position - global_position
	return Vector2(d.x, d.z).length() <= distance and absf(d.y) < 1.8


## Opens the jaws to `k` (0 shut, 1 wide).
func _pose(k: float) -> void:
	if _top:
		_top.rotation.x = -k * 0.75
	if _bottom:
		_bottom.rotation.x = k * 0.45


## For the playtest bot: true while the trap is telling (step out of the ring).
func is_telling() -> bool:
	return _state == 1
