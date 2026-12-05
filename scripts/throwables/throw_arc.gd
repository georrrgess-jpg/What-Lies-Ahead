class_name ThrowArc
extends Node3D
## The throw's arc preview while THROW is held: a dotted path that follows
## the same launch, gravity and first contact as ThrownItem, ending in a
## landing marker (a ring the size of the item's effect over a faint fill, and
## a bright centre disc) on whatever it will hit first. The dots are drawn
## through scenery; everything is the item's colour lifted toward white and
## alpha-blended (not added), so it still reads on bright, saturated floors.

const DOTS := 30
const STEP := 0.03
const MAX_TIME := 2.6
const MASK := 5
## The landing ring never grows past this (metres): a pinwheel's 6.5 m stun
## reach or a decoy's lure would ring the player's own feet.
const RING_MAX := 3.0

var _dots: MultiMeshInstance3D
var _ring: MeshInstance3D
var _centre: MeshInstance3D
var _fill: MeshInstance3D
var _dot_mat: StandardMaterial3D
var _ring_mat: StandardMaterial3D
var _fill_mat: StandardMaterial3D


func _ready() -> void:
	top_level = true
	var dot := SphereMesh.new()
	dot.radius = 1.0
	dot.height = 2.0
	dot.radial_segments = 8
	dot.rings = 4
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = dot
	mm.instance_count = DOTS
	_dots = MultiMeshInstance3D.new()
	_dots.multimesh = mm
	_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dot_mat = _glow(true)
	_dots.material_override = _dot_mat
	add_child(_dots)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.86
	ring.outer_radius = 1.0
	ring.rings = 40
	ring.ring_segments = 4
	_ring = MeshInstance3D.new()
	_ring.mesh = ring
	_ring_mat = _glow(false)
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.18
	disc.bottom_radius = 0.18
	disc.height = 0.01
	disc.radial_segments = 20
	_centre = MeshInstance3D.new()
	_centre.mesh = disc
	_centre.material_override = _ring_mat
	_centre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_centre)
	var area := CylinderMesh.new()
	area.top_radius = 1.0
	area.bottom_radius = 1.0
	area.height = 0.01
	area.radial_segments = 40
	_fill = MeshInstance3D.new()
	_fill.mesh = area
	_fill_mat = _glow(false)
	_fill.material_override = _fill_mat
	_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fill)
	visible = false


func _glow(on_top: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = on_top
	return m


func hide_path() -> void:
	visible = false


## Redraws the path of `t` thrown from `from` with `vel`; `strength` 0..1 fades it in.
func show_path(t: ThrowableData, from: Vector3, vel: Vector3, strength: float, exclude: Array[RID]) -> void:
	visible = strength > 0.02
	if not visible:
		return
	var c := t.tracer_color.lerp(Color.WHITE, 0.4)
	_dot_mat.albedo_color = Color(c, 0.95 * strength)
	_ring_mat.albedo_color = Color(c, 0.75 * strength)
	_fill_mat.albedo_color = Color(t.tracer_color, 0.16 * strength)
	var space := get_world_3d().direct_space_state
	var p := from
	var v := vel
	var time := 0.0
	var landed := false
	var normal := Vector3.UP
	var mm := _dots.multimesh
	var every := MAX_TIME / DOTS * 0.5
	var next := 0.0
	var count := 0
	while time < MAX_TIME and count < DOTS and not landed:
		var nv := v + Vector3.DOWN * t.throw_gravity * STEP
		var np := p + nv * STEP
		var q := PhysicsRayQueryParameters3D.create(p, np, MASK)
		q.exclude = exclude
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			np = hit["position"]
			normal = hit["normal"]
			landed = true
		if time >= next and count > 0 or count == 0:
			# Dots grow a little with distance so the far end still reads.
			var s := 0.04 + 0.025 * minf(1.0, time) if count > 1 else 0.0
			mm.set_instance_transform(count, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), np))
			count += 1
			next += every
		p = np
		v = nv
		time += STEP
	for i in range(count, DOTS):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), p))
	var up := normal if normal.length() > 0.1 else Vector3.UP
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var r := clampf(t.lure_radius * 0.25 if t.effect == ThrowableData.Effect.DECOY else t.splash_radius, 0.5, RING_MAX)
	_ring.global_transform = Transform3D(Basis(side * r, up * 0.3, side.cross(up) * r), p + up * 0.05)
	_centre.global_transform = Transform3D(Basis(side, up, side.cross(up)), p + up * 0.04)
	_fill.global_transform = Transform3D(Basis(side * r, up, side.cross(up) * r), p + up * 0.03)
