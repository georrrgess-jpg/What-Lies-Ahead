class_name GlassSnare
extends Node3D
## Holds the player back in the Night Conservatory: a Thorn Shambler's root
## (a near stop for a moment, thorny vines round the feet), a Spore Bloat's
## cloud and the Venus Queen's vines (a slow while inside). One of these nodes
## lives under the player; every hold has a key, a speed scale and the seconds
## it has left, and the strongest hold wins (holds never stack). The player's
## speeds are restored when the last hold ends.
##
##   GlassSnare.hold(player, &"spores", 0.6, 0.2)    # refreshed each frame by a cloud
##   GlassSnare.root(player, 0.7)                    # a root: thorns spring up round the feet

const NODE_NAME := "GlassSnare"
## Speed scale of a root (not quite zero, so the player can still turn and creep).
const ROOT_SCALE := 0.08
## Seconds after a root ends before another can take hold (a pack of shamblers
## cannot chain the player in place).
const ROOT_GRACE := 1.4

## key -> [scale, seconds left]
var _holds := {}
var _base := Vector3.ZERO      # walk, sprint, dash speeds before the first hold
var _active := false
var _thorns: MultiMeshInstance3D
var _thorn_age := 0.0
var _thorn_seconds := 0.0
var _root_lock := 0.0

static var _thorn_mesh: CylinderMesh


## Slows `player` to `scale` of their speed for `seconds` under `key` (a later
## call with the same key replaces it).
static func hold(player: Player, key: StringName, scale: float, seconds: float) -> void:
	if player == null or not player.alive:
		return
	_node(player)._set_hold(key, scale, seconds)


## Roots `player` for `seconds`: thorns spring up round their feet.
static func root(player: Player, seconds: float) -> void:
	if player == null or not player.alive:
		return
	var n := _node(player)
	if n._root_lock > 0.0:
		return
	n._root_lock = seconds + ROOT_GRACE
	n._set_hold(&"root", ROOT_SCALE, seconds)
	n._show_thorns(seconds)
	Sfx.play(&"glass_root_snare", -2.0)
	player.add_shake(0.25)


## True while the player is rooted (for the HUD or a bot).
static func is_rooted(player: Player) -> bool:
	var n := player.get_node_or_null(NODE_NAME) as GlassSnare if player else null
	return n != null and n._holds.has(&"root")


static func _node(player: Player) -> GlassSnare:
	var n := player.get_node_or_null(NODE_NAME) as GlassSnare
	if n == null:
		n = GlassSnare.new()
		n.name = NODE_NAME
		player.add_child(n)
	return n


func _set_hold(key: StringName, scale: float, seconds: float) -> void:
	var player := get_parent() as Player
	if not _active:
		_base = Vector3(player.walk_speed, player.sprint_speed, player.dash_speed)
		_active = true
	_holds[key] = [scale, seconds]
	_apply(player)


func _physics_process(delta: float) -> void:
	_tick_thorns(delta)
	_root_lock = maxf(0.0, _root_lock - delta)
	if not _active:
		return
	for key in _holds.keys():
		_holds[key][1] -= delta
		if _holds[key][1] <= 0.0:
			_holds.erase(key)
	_apply(get_parent() as Player)


func _apply(player: Player) -> void:
	if _holds.is_empty() or not player.alive:
		_holds.clear()
		player.walk_speed = _base.x
		player.sprint_speed = _base.y
		player.dash_speed = _base.z
		_active = false
		return
	var k := 1.0
	for key in _holds:
		k = minf(k, _holds[key][0])
	player.walk_speed = _base.x * k
	player.sprint_speed = _base.y * k
	player.dash_speed = _base.z * maxf(k, 0.25)


func _exit_tree() -> void:
	var player := get_parent() as Player
	if _active and player:
		player.walk_speed = _base.x
		player.sprint_speed = _base.y
		player.dash_speed = _base.z


## A ring of thorns bursting up round the feet (seen when looking down, and by
## the third-person camera of a replay).
func _show_thorns(seconds: float) -> void:
	if _thorn_mesh == null:
		_thorn_mesh = CylinderMesh.new()
		_thorn_mesh.top_radius = 0.0
		_thorn_mesh.bottom_radius = 0.07
		_thorn_mesh.height = 0.8
		_thorn_mesh.radial_segments = 5
		_thorn_mesh.rings = 1
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.35, 0.22, 0.3)
		m.emission_enabled = true
		m.emission = Color(0.9, 0.25, 0.5)
		m.emission_energy_multiplier = 0.6
		_thorn_mesh.material = m
	if _thorns == null:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _thorn_mesh
		mm.instance_count = 14
		for i in mm.instance_count:
			var a := TAU * i / mm.instance_count
			var r := 0.55 + 0.15 * (i % 2)
			var tilt := Basis(Vector3(-sin(a), 0, cos(a)), 0.45 + 0.1 * (i % 3))
			mm.set_instance_transform(i, Transform3D(tilt, Vector3(cos(a) * r, 0.3, sin(a) * r)))
		_thorns = MultiMeshInstance3D.new()
		_thorns.multimesh = mm
		_thorns.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_thorns.top_level = true
		add_child(_thorns)
	var player := get_parent() as Player
	_thorns.global_position = player.global_position
	_thorns.visible = true
	_thorn_age = 0.0
	_thorn_seconds = seconds


func _tick_thorns(delta: float) -> void:
	if _thorns == null or not _thorns.visible:
		return
	_thorn_age += delta
	var up := ease(minf(1.0, _thorn_age / 0.12), 0.4)
	var down := clampf((_thorn_seconds + 0.3 - _thorn_age) / 0.3, 0.0, 1.0)
	_thorns.scale = Vector3(1.0, maxf(0.01, up * down), 1.0)
	if _thorn_age > _thorn_seconds + 0.3:
		_thorns.visible = false
