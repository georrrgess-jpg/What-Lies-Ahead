extends SceneTree
## Generator for World 16 "Big Top" / level "The Grand Ring".
##
## Rebuilds scenes/levels/grand_ring.tscn: a travelling circus on a storm-lashed
## night. The big top is a striped stadium-shaped tent on two king poles, with
## three rings on its sawdust floor (the station stands in the centre ring),
## banked bleachers along both long sides rising to galleries, and two rigging
## bridges that cross the arena from gallery to gallery past the king poles'
## trapeze platforms: a high loop above the floor. Two flaps and two doorways
## lead out into the storm: the animal-wagon yard (west), the sideshow alley
## with its booths (east) and the muddy grounds round the tent, all inside the
## circus hoarding. Two circus cannons on the galleries fire on the rings in
## the Cannonade wave. Zombies walk in through five gates in the hoarding.
##
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/build_grand_ring.gd
##
## Run it with a renderer (not --headless): the headless renderer keeps no
## MultiMesh instance data.
##
## NOTE: running this overwrites hand edits made to grand_ring.tscn.
##
## Layout (metres, top view; -Z = north; the ground is y 0):
##   - Tent: a stadium, straight sides z +-30 for x -22..22, round ends of
##     radius 30 about x +-22 (so x -52..52). King poles at x +-17, z 0.
##     Doorways: west (performers) and east (main) at z 0; flaps NE and SW.
##   - Rings: centre (0, 0) r 9.5, west (-34, 0) and east (34, 0) r 8; curbs
##     0.5 m with four gaps each. Station at the origin.
##   - Bleachers: x -22..22, from z +-15 (floor) up to z +-24 (y 4.5); the
##     galleries z +-24..+-30 at y 4.5, stairs down at both ends (x +-22..31).
##     Aisle gaps in the front barrier at x +-10.
##   - Bridges: x +-17, z -24..24 at y 4.5, through the trapeze platforms
##     (6 x 6) round the king poles.
##   - Hoarding: x +-84, z +-46. Gates west, east, north, south, north-east.

const OUT_PATH := "res://scenes/levels/grand_ring.tscn"
const TEXTURES := "res://art/textures/"
const SHADERS := "res://art/shaders/"
const Batch := preload("res://scripts/props/city_map_batch.gd")

const STATION := Vector3(0.0, 0.0, 0.0)
const PORTAL := Vector3(44.0, 0.0, 0.0)
const TENT_HALF := 22.0
const TENT_R := 30.0
const WALL_H := 6.0
const PEAK_Y := 24.0
const POLE_X := 17.0
const DECK_Y := 4.5
const BLEACH_FRONT := 15.0
const BLEACH_BACK := 24.0
const BLEACH_X := 22.0
const BRIDGE_W := 2.6
const PLATFORM := 6.0
const RING_C := 9.5
const RING_E := 8.0
const RING_EX := 34.0
const FENCE_X := 84.0
const FENCE_Z := 46.0
const FENCE_H := 3.2
const PLAYER_WALL_H := 12.0
## Tent openings: [name, key (see _door_u), half width m].
const DOORS := [["West", "west", 3.5], ["East", "east", 3.5], ["FlapNE", "ne", 2.6], ["FlapSW", "sw", 2.6]]
## Gates in the hoarding: [name, centre, half width, spawn marker].
const GATES := [
	["West", Vector3(-FENCE_X, 0, 4.0), 3.5, Vector3(-FENCE_X - 2.5, 0.1, 4.0)],
	["East", Vector3(FENCE_X, 0, -2.0), 3.5, Vector3(FENCE_X + 2.5, 0.1, -2.0)],
	["North", Vector3(-6.0, 0, -FENCE_Z), 3.5, Vector3(-6.0, 0.1, -FENCE_Z - 2.5)],
	["South", Vector3(8.0, 0, FENCE_Z), 3.5, Vector3(8.0, 0.1, FENCE_Z + 2.5)],
	["NorthEast", Vector3(62.0, 0, -FENCE_Z), 3.5, Vector3(62.0, 0.1, -FENCE_Z - 2.5)],
]
const SKY_TOP := Color(0.03, 0.04, 0.09)
const SKY_HORIZON := Color(0.12, 0.13, 0.22)

var level: Node3D
var geo: Node3D          # collidable geometry (navmesh source)
var dressing: Node3D     # non-colliding scenery
var _materials := {}
var _late_scripts: Array = []
var _light_count := 0
var _parts := {}         # chunk name -> [[mesh, transform, material], ...]
var _unit_box: BoxMesh
var _unit_cyl: CylinderMesh
var _unit_cyl8: CylinderMesh
var _unit_sphere: SphereMesh
var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_rng.seed = 1616
	_unit_box = BoxMesh.new()
	_unit_cyl = CylinderMesh.new()
	_unit_cyl.top_radius = 0.5
	_unit_cyl.bottom_radius = 0.5
	_unit_cyl.height = 1.0
	_unit_cyl.radial_segments = 18
	_unit_cyl.rings = 1
	_unit_cyl8 = CylinderMesh.new()
	_unit_cyl8.top_radius = 0.5
	_unit_cyl8.bottom_radius = 0.5
	_unit_cyl8.height = 1.0
	_unit_cyl8.radial_segments = 8
	_unit_cyl8.rings = 1
	_unit_sphere = SphereMesh.new()
	_unit_sphere.radius = 0.5
	_unit_sphere.height = 1.0
	_unit_sphere.radial_segments = 12
	_unit_sphere.rings = 6
	level = Node3D.new()
	level.name = "GrandRing"
	_build_environment()
	var nav := NavigationRegion3D.new()
	nav.name = "NavigationRegion3D"
	level.add_child(nav)
	geo = Node3D.new()
	geo.name = "Geometry"
	nav.add_child(geo)
	dressing = Node3D.new()
	dressing.name = "Dressing"
	level.add_child(dressing)

	_build_ground()
	_build_tent()
	_build_rings()
	_build_bleachers()
	_build_rigging()
	_build_arena_props()
	_build_station()
	_build_yard()
	_build_alley()
	_build_grounds()
	_build_hoarding()
	_build_lights()
	_build_exit()
	_build_markers()
	_build_weather()
	_flush_parts()

	get_root().add_child(level)
	await process_frame
	_bake_navigation(nav)
	get_root().remove_child(level)

	for entry in _late_scripts:
		var node: Node = entry[0]
		node.set_script(load(entry[1]))
		for key in entry[2]:
			node.set(key, entry[2][key])
	level.set_script(load("res://scripts/run/level_environment.gd"))
	var director := Node.new()
	director.name = "RunDirector"
	director.set_script(load("res://scripts/run/run_director.gd"))
	level.add_child(director)

	_own(level)
	var packed := PackedScene.new()
	var err := packed.pack(level)
	if err == OK:
		err = ResourceSaver.save(packed, OUT_PATH)
	print("build_grand_ring: saved %s (error %d), %d omni lights" % [OUT_PATH, err, _light_count])
	level.free()
	quit(0 if err == OK else 1)


# ---------------------------------------------------------------------------
# Environment: a stormy night sky, cold moonlight, warm light in the tent
# ---------------------------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load(SHADERS + "mall_night_sky.gdshader")
	sky_mat.set_shader_parameter("moon_dir", Vector3(-0.4, 0.45, -0.8).normalized())
	sky_mat.set_shader_parameter("moon_size", 0.035)
	sky_mat.set_shader_parameter("zenith", SKY_TOP)
	sky_mat.set_shader_parameter("horizon", SKY_HORIZON)
	sky_mat.set_shader_parameter("haze", Color(0.24, 0.22, 0.34))
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.66)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.2
	env.tonemap_exposure = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color(0.2, 0.2, 0.3)
	env.fog_density = 0.007
	env.fog_sky_affect = 0.25
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	level.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.transform = Transform3D(Basis.looking_at(Vector3(0.4, -0.75, 0.55).normalized(), Vector3.UP), Vector3(0, 40, 0))
	sun.light_color = Color(0.6, 0.68, 0.95)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 120.0
	sun.shadow_opacity = 0.75
	level.add_child(sun)


# ---------------------------------------------------------------------------
# Ground: mud outside, packed earth and sawdust inside the tent
# ---------------------------------------------------------------------------

func _build_ground() -> void:
	var ground := Node3D.new()
	ground.name = "Ground"
	geo.add_child(ground)
	var mud := _textured("mud", "jungle_dirt", 0.06, 0.95, Color(0.62, 0.55, 0.5))
	_collider(ground, "Floor", Vector3(FENCE_X * 2 + 60, 1.0, FENCE_Z * 2 + 60), Vector3(0, -0.5, 0))
	_bbox("ground", Vector3(FENCE_X * 2 + 260, 1.0, FENCE_Z * 2 + 260), Vector3(0, -0.5, 0), mud)
	# The tent floor: packed earth, a little lighter, inside the outline.
	var earth := _textured("earth", "gulch_dirt", 0.07, 0.95, Color(0.75, 0.62, 0.5))
	_floor_shape(_outline_points(TENT_R - 0.3, 64), 0.03, earth)
	# Puddles in the grounds (flat, glossy).
	var puddle := _mat("puddle", Color(0.1, 0.11, 0.16), 0.05)
	puddle.metallic = 0.5
	for p: Vector3 in [Vector3(-62, 0, -26), Vector3(-70, 0, 20), Vector3(60, 0, 26), Vector3(40, 0, -38), Vector3(-30, 0, 38), Vector3(20, 0, -40), Vector3(74, 0, 14)]:
		var s := _rng.randf_range(2.5, 4.5)
		_part("ground", _unit_cyl, Transform3D(Basis.from_scale(Vector3(s * 2.0, 0.04, s * 1.4)), p + Vector3(0, 0.03, 0)), puddle)


## A flat polygon (fan from its centroid) on the ground at height `y`.
func _floor_shape(pts: PackedVector2Array, y: float, material: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		for q: Vector2 in [c, b, a]:
			st.set_normal(Vector3.UP)
			st.set_uv(q * 0.1)
			st.add_vertex(Vector3(q.x, y, q.y))
	_part("tent", st.commit(), Transform3D(), material)


# ---------------------------------------------------------------------------
# The big top: canvas wall and roof, king poles, doorways
# ---------------------------------------------------------------------------

## The point on the tent outline at parameter u (0..1: the west end, round the
## north side, the east end and back along the south side) at radius `r`.
func _outline(u: float, r := TENT_R) -> Vector2:
	var straight := TENT_HALF * 2.0
	var arc := PI * r
	var total := straight * 2.0 + arc * 2.0
	var d := fposmod(u, 1.0) * total
	# West arc (centre -TENT_HALF), from the south side round to the north side.
	if d < arc:
		var a := PI * 0.5 + d / r
		return Vector2(-TENT_HALF + cos(a) * r, sin(a) * r)
	d -= arc
	if d < straight:
		return Vector2(-TENT_HALF + d, -r)
	d -= straight
	if d < arc:
		var a := -PI * 0.5 + d / r
		return Vector2(TENT_HALF + cos(a) * r, sin(a) * r)
	d -= arc
	return Vector2(TENT_HALF - d, r)


func _outline_points(r: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		pts.append(_outline(float(i) / n, r))
	return pts


func _outline_total() -> float:
	return TENT_HALF * 4.0 + PI * TENT_R * 2.0


## The outline parameter of a named doorway.
func _door_u(key: String) -> float:
	var straight := TENT_HALF * 2.0
	var arc := PI * TENT_R
	var total := _outline_total()
	match key:
		"west":
			return arc * 0.5 / total
		"east":
			return (arc + straight + arc * 0.5) / total
		"ne":
			return (arc + straight + arc * 0.25) / total
		"sw":
			return arc * 0.25 / total
	return 0.0


## The doorway at outline parameter u ("" for none), `margin` m wider.
func _in_door(u: float, margin := 0.0) -> String:
	for d in DOORS:
		var du := absf(fposmod(u - _door_u(d[1]) + 0.5, 1.0) - 0.5) * _outline_total()
		if du < float(d[2]) + margin:
			return d[0]
	return ""


func _build_tent() -> void:
	var tent := Node3D.new()
	tent.name = "Tent"
	geo.add_child(tent)
	var n := 160
	var red := Color(0.74, 0.1, 0.15)
	var cream := Color(0.95, 0.89, 0.76)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		var colour := red if (i / 2) % 2 == 0 else cream
		var a := _outline(u0)
		var b := _outline(u1)
		var door := _in_door((u0 + u1) * 0.5)
		# The wall skirt (open at the doorways, where only the valance hangs).
		var y0 := 0.0 if door == "" else 4.3
		_quad(st, Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, WALL_H, b.y), Vector3(a.x, WALL_H, a.y), colour)
		# The roof: from the eave up to the ridge between the king poles.
		var steps := 8
		for k in steps:
			var t0 := float(k) / steps
			var t1 := float(k + 1) / steps
			_quad(st, _roof(a, t0), _roof(b, t0), _roof(b, t1), _roof(a, t1), colour.darkened(0.06 * k / steps))
	var mi := MeshInstance3D.new()
	mi.name = "Canvas"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.resource_name = "canvas"
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	dressing.add_child(mi)
	# Wall colliders (the doorways left open).
	var segs := 96
	for i in segs:
		var u0 := float(i) / segs
		var u1 := float(i + 1) / segs
		if _in_door((u0 + u1) * 0.5, 0.3) != "":
			continue
		var a := _outline(u0)
		var b := _outline(u1)
		var mid := (a + b) * 0.5
		var dir := b - a
		var body := _collider(tent, "Wall%d" % i, Vector3(dir.length() + 0.3, WALL_H, 0.5), Vector3(mid.x, WALL_H * 0.5, mid.y))
		body.rotation.y = atan2(-dir.y, dir.x)
	# Door frames: two posts, the flaps tied back and a gold valance board.
	var pole := _mat("pole", Color(0.86, 0.7, 0.32), 0.4)
	pole.metallic = 0.4
	var total := _outline_total()
	for d in DOORS:
		var u := _door_u(d[1])
		var half := float(d[2]) / total
		for s: float in [-1.0, 1.0]:
			var p := _outline(u + s * (half + 0.25 / total))
			_part("tent", _unit_cyl, Transform3D(Basis.from_scale(Vector3(0.36, WALL_H, 0.36)), Vector3(p.x, WALL_H * 0.5, p.y)), pole)
			var q := _outline(u + s * (half + 1.6 / total), TENT_R - 0.4)
			_part("tent", _unit_box, Transform3D(Basis(Vector3.UP, _outline_yaw(u)) * Basis.from_scale(Vector3(1.6, 4.4, 0.25)), Vector3(q.x, 2.2, q.y)),
				_mat("flap", Color(0.62, 0.08, 0.12), 0.85))
		var c := _outline(u)
		_part("tent", _unit_box, Transform3D(Basis(Vector3.UP, _outline_yaw(u)) * Basis.from_scale(Vector3(float(d[2]) * 2.0 + 0.8, 0.5, 0.3)), Vector3(c.x, 4.1, c.y)),
			_mat("gold", Color(0.93, 0.7, 0.24), 0.4))
	# The king poles up to the peaks, with brass caps and pennants.
	for s: float in [-1.0, 1.0]:
		var base := Vector3(s * POLE_X, 0, 0)
		_part("tent", _unit_cyl, Transform3D(Basis.from_scale(Vector3(0.9, PEAK_Y + 6.0, 0.9)), base + Vector3(0, (PEAK_Y + 6.0) * 0.5, 0)), pole)
		_post(tent, "KingPole%d" % int(s), 0.45, DECK_Y, base)
		_part("tent", _unit_sphere, Transform3D(Basis.from_scale(Vector3.ONE * 1.4), base + Vector3(0, PEAK_Y + 6.2, 0)), pole)
		_pennant(base + Vector3(0, PEAK_Y + 6.6, 0), s)
	# Quarter poles round the inside of the wall.
	for i in 20:
		var u := (i + 0.5) / 20.0
		if _in_door(u, 2.0) != "":
			continue
		var p := _outline(u, TENT_R - 0.7)
		_part("tent", _unit_cyl8, Transform3D(Basis.from_scale(Vector3(0.3, WALL_H + 3.0, 0.3)), Vector3(p.x, (WALL_H + 3.0) * 0.5, p.y)), pole)
	# Guy ropes from the eaves out to stakes in the mud (no collision).
	var rope := _mat("rope", Color(0.8, 0.74, 0.6), 0.9)
	for i in 28:
		var u := (i + 0.25) / 28.0
		if _in_door(u, 3.0) != "":
			continue
		var eave := _outline(u)
		var stake := _outline(u, TENT_R + 7.0)
		_rod("tent", Vector3(eave.x, WALL_H, eave.y), Vector3(stake.x, 0.3, stake.y), 0.05, rope)
		_part("tent", _unit_cyl8, Transform3D(Basis.from_scale(Vector3(0.18, 0.7, 0.18)), Vector3(stake.x, 0.35, stake.y)), _mat("stake", Color(0.4, 0.28, 0.18), 0.8))


func _outline_yaw(u: float) -> float:
	var a := _outline(u - 0.001)
	var b := _outline(u + 0.001)
	return atan2(-(b.y - a.y), b.x - a.x)


## A roof point between the eave point `p` (t = 0) and the ridge (t = 1).
func _roof(p: Vector2, t: float) -> Vector3:
	var ridge := Vector2(clampf(p.x, -POLE_X, POLE_X), 0.0)
	var q := p.lerp(ridge, t)
	var y := WALL_H + (PEAK_Y - WALL_H) * t - 3.2 * sin(PI * t)
	return Vector3(q.x, y, q.y)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	var normal := (b - a).cross(d - a).normalized()
	for v in [a, b, c, a, c, d]:
		st.set_color(colour)
		st.set_normal(normal)
		st.add_vertex(v)


func _pennant(top: Vector3, s: float) -> void:
	var flag := _mat("pennant", Color(0.95, 0.75, 0.22), 0.7)
	_part("tent", _unit_box, Transform3D(Basis(Vector3.UP, 0.3 * s) * Basis.from_scale(Vector3(3.2, 1.2, 0.08)), top + Vector3(1.6 * s, 1.0, 0)), flag)
	_part("tent", _unit_cyl8, Transform3D(Basis.from_scale(Vector3(0.1, 2.6, 0.1)), top + Vector3(0, 1.0, 0)), _mat("pole", Color(0.86, 0.7, 0.32), 0.4))


# ---------------------------------------------------------------------------
# The three rings: sawdust floors inside low painted curbs
# ---------------------------------------------------------------------------

func _build_rings() -> void:
	var rings := Node3D.new()
	rings.name = "Rings"
	geo.add_child(rings)
	var sawdust := _textured("sawdust", "gulch_sand", 0.09, 0.95, Color(1.0, 0.88, 0.66))
	for entry in [["Centre", Vector3.ZERO, RING_C], ["West", Vector3(-RING_EX, 0, 0), RING_E], ["East", Vector3(RING_EX, 0, 0), RING_E]]:
		var c: Vector3 = entry[1]
		var r: float = entry[2]
		_part("tent", _unit_cyl, Transform3D(Basis.from_scale(Vector3(r * 2.0, 0.06, r * 2.0)), c + Vector3(0, 0.03, 0)), sawdust)
		_ring_curb(rings, entry[0], c, r)


## A ring curb of short arcs: red with a white top, gaps N, S, E and W.
func _ring_curb(parent: Node3D, ring_name: String, c: Vector3, r: float) -> void:
	var red := _mat("curb_red", Color(0.78, 0.14, 0.18), 0.5)
	var white := _mat("curb_top", Color(0.96, 0.92, 0.82), 0.5)
	var gold := _mat("gold", Color(0.93, 0.7, 0.24), 0.4)
	var segs := 32
	var gap := 1.9 / r   # radians either side of each opening
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var mid := (a0 + a1) * 0.5
		var near := false
		for g in 4:
			if absf(angle_difference(mid, g * PI * 0.5)) < gap:
				near = true
		if near:
			continue
		var p := c + Vector3(cos(mid), 0, sin(mid)) * r
		var length := 2.0 * r * sin((a1 - a0) * 0.5) + 0.05
		var yaw := -mid + PI * 0.5
		var b := Basis(Vector3.UP, yaw)
		_part("tent", _unit_box, Transform3D(b * Basis.from_scale(Vector3(length, 0.46, 0.55)), p + Vector3(0, 0.23, 0)), red)
		_part("tent", _unit_box, Transform3D(b * Basis.from_scale(Vector3(length, 0.08, 0.62)), p + Vector3(0, 0.5, 0)), white)
		_collider(parent, "%sCurb%d" % [ring_name, i], Vector3(length, 0.54, 0.6), p + Vector3(0, 0.27, 0)).rotation.y = yaw
		if i % 4 == 0:
			_part("tent", _unit_sphere, Transform3D(Basis.from_scale(Vector3.ONE * 0.22), p + Vector3(0, 0.6, 0)), gold)


# ---------------------------------------------------------------------------
# Bleachers and galleries along both long sides
# ---------------------------------------------------------------------------

func _build_bleachers() -> void:
	var stands := Node3D.new()
	stands.name = "Bleachers"
	geo.add_child(stands)
	var planks := _textured("planks", "gulch_boards", 0.12, 0.8, Color(0.85, 0.66, 0.5))
	var seat := _mat("seat_blue", Color(0.16, 0.24, 0.5), 0.6)
	var seat_red := _mat("seat_red", Color(0.66, 0.12, 0.16), 0.6)
	var white := _mat("curb_top", Color(0.96, 0.92, 0.82), 0.5)
	var gold := _mat("gold", Color(0.93, 0.7, 0.24), 0.4)
	var depth := BLEACH_BACK - BLEACH_FRONT
	var rows := 9
	var spans := [[-BLEACH_X, -11.2], [-8.8, 8.8], [11.2, BLEACH_X]]
	for s: float in [-1.0, 1.0]:
		# The banked seating: one sloped collider (a wedge), stepped rows drawn on it.
		_wedge(stands, "Stand%d" % int(s), -BLEACH_X, BLEACH_X, s * BLEACH_FRONT, s * BLEACH_BACK, DECK_Y)
		for k in rows:
			var h := DECK_Y * (k + 1) / rows
			var zc := s * (BLEACH_FRONT + depth * (k + 0.5) / rows)
			_part("stands", _unit_box, Transform3D(Basis.from_scale(Vector3(BLEACH_X * 2.0, h, depth / rows)), Vector3(0, h * 0.5, zc)), planks)
			# Bench seats along each row, skipping the aisles.
			for seg: Array in spans:
				var x0: float = seg[0]
				var x1: float = seg[1]
				_part("stands", _unit_box, Transform3D(Basis.from_scale(Vector3(x1 - x0, 0.1, 0.4)), Vector3((x0 + x1) * 0.5, h + 0.05, zc + s * 0.18)),
					seat if k % 2 == 0 else seat_red)
		# Side boards on the ends of the stand.
		for e: float in [-1.0, 1.0]:
			for k in rows:
				var h := DECK_Y * (k + 1) / rows
				var zc := s * (BLEACH_FRONT + depth * (k + 0.5) / rows)
				_part("stands", _unit_box, Transform3D(Basis.from_scale(Vector3(0.16, h, depth / rows)), Vector3(e * (BLEACH_X + 0.08), h * 0.5, zc)),
					_mat("stand_side", Color(0.2, 0.22, 0.42), 0.6))
		# The front barrier: painted boards along the ring side, aisles open.
		for seg: Array in spans:
			var x0: float = seg[0]
			var x1: float = seg[1]
			var z := s * (BLEACH_FRONT - 0.2)
			_box(stands, "Barrier%d_%d" % [int(s), int(x0)], Vector3(x1 - x0, 1.1, 0.3), Vector3((x0 + x1) * 0.5, 0.55, z), _mat("barrier", Color(0.78, 0.14, 0.18), 0.5))
			_part("stands", _unit_box, Transform3D(Basis.from_scale(Vector3(x1 - x0 + 0.1, 0.12, 0.4)), Vector3((x0 + x1) * 0.5, 1.16, z)), white)
			var x := x0 + 1.5
			while x < x1 - 1.0:
				_part("stands", _unit_cyl, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.45, 0.06, 0.45)), Vector3(x, 0.6, z - s * 0.17)), gold)
				x += 3.0
		# The gallery: a deck at the top of the stand, solid down to the ground.
		# (5.6 m deep: its back stops short of the canvas wall at z +-30.)
		_box(stands, "Gallery%d" % int(s), Vector3(BLEACH_X * 2.0, DECK_Y, 5.6), Vector3(0, DECK_Y * 0.5, s * (BLEACH_BACK + 2.8)), planks)
		_part("stands", _unit_box, Transform3D(Basis.from_scale(Vector3(BLEACH_X * 2.0, 0.2, 0.3)), Vector3(0, DECK_Y + 0.1, s * BLEACH_BACK)), gold)
		# Stairs down from each end of the gallery, outward along the wall.
		for e: float in [-1.0, 1.0]:
			var stop := Vector3(e * BLEACH_X, DECK_Y, s * (BLEACH_BACK + 2.4))
			var sbottom := Vector3(e * (BLEACH_X + 9.0), 0, s * (BLEACH_BACK + 2.4))
			_stairs(stands, "GalleryStair%d_%d" % [int(s), int(e)], stop, sbottom, 3.0, planks)
		# Banners hanging off the gallery's back rail.
		for k in 6:
			var bx := -18.0 + k * 7.2
			if absf(absf(bx) - POLE_X) < 2.5:
				continue
			_part("stands", _unit_box, Transform3D(Basis.from_scale(Vector3(2.2, 1.6, 0.06)), Vector3(bx, DECK_Y + 1.8, s * (BLEACH_BACK + 5.7))),
				_mat("banner_gold", Color(0.93, 0.7, 0.24), 0.6) if k % 2 == 0 else _mat("banner_teal", Color(0.12, 0.5, 0.48), 0.6))


## A solid stand: a wedge along X from x0 to x1, rising from (z_low, y 0) to
## (z_high, y `height`); its top face is the slope.
func _wedge(parent: Node3D, wedge_name: String, x0: float, x1: float, z_low: float, z_high: float, height: float) -> void:
	var pts := PackedVector3Array()
	for x: float in [x0, x1]:
		pts.append(Vector3(x, 0, z_low))
		pts.append(Vector3(x, 0, z_high))
		pts.append(Vector3(x, height, z_high))
	var body := StaticBody3D.new()
	body.name = wedge_name
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var convex := ConvexPolygonShape3D.new()
	convex.points = pts
	shape.shape = convex
	body.add_child(shape)


## A solid flight of steps from `top` down to `bottom` (a sloped wedge
## collider; the treads drawn), with a handrail on each side.
func _stairs(parent: Node3D, stair_name: String, top: Vector3, bottom: Vector3, width: float, material: Material) -> void:
	_ramp_collider(parent, stair_name, top, bottom, width)
	var run := Vector3(bottom.x - top.x, 0, bottom.z - top.z)
	var length := run.length()
	var dir := run / length
	var rise := top.y - bottom.y
	var steps := int(round(rise / 0.3))
	var yaw := atan2(-dir.z, dir.x)
	for k in steps:
		var along := length * (k + 0.5) / steps
		var h := rise * (steps - k) / steps
		var p := top + dir * along
		p.y = bottom.y + h * 0.5
		_part("stands", _unit_box, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(length / steps + 0.02, h, width)), p), material)
	var side := Vector3(-dir.z, 0, dir.x)
	for e: float in [-1.0, 1.0]:
		_rod("stands", top + side * e * width * 0.5 + Vector3(0, 1.0, 0), bottom + side * e * width * 0.5 + Vector3(0, 1.0, 0), 0.05, _mat("pole", Color(0.86, 0.7, 0.32), 0.4))


func _ramp_collider(parent: Node3D, ramp_name: String, top: Vector3, bottom: Vector3, width: float) -> void:
	var dir := Vector3(bottom.x - top.x, 0, bottom.z - top.z).normalized()
	var side := Vector3(-dir.z, 0, dir.x) * width * 0.5
	var foot := Vector3(top.x, bottom.y, top.z)
	var pts := PackedVector3Array()
	for s: float in [-1.0, 1.0]:
		pts.append(top + side * s)
		pts.append(foot + side * s)
		pts.append(bottom + side * s)
	var body := StaticBody3D.new()
	body.name = ramp_name
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var convex := ConvexPolygonShape3D.new()
	convex.points = pts
	shape.shape = convex
	body.add_child(shape)


## A painted plank railing (1.1 m, solid, drawn as it collides) from a to b
## (both at deck height).
func _railing(parent: Node3D, rail_name: String, a: Vector3, b: Vector3) -> void:
	var dir := b - a
	dir.y = 0.0
	var length := dir.length()
	if length < 0.1:
		return
	var yaw := atan2(-dir.z, dir.x)
	var mid := (a + b) * 0.5
	var body := _collider(parent, rail_name, Vector3(length, 1.1, 0.18), mid + Vector3(0, 0.55, 0))
	body.rotation.y = yaw
	var b0 := Basis(Vector3.UP, yaw)
	_part("rig", _unit_box, Transform3D(b0 * Basis.from_scale(Vector3(length, 0.9, 0.1)), mid + Vector3(0, 0.45, 0)), _mat("rail_red", Color(0.78, 0.14, 0.18), 0.5))
	_part("rig", _unit_box, Transform3D(b0 * Basis.from_scale(Vector3(length + 0.04, 0.16, 0.2)), mid + Vector3(0, 1.02, 0)), _mat("curb_top", Color(0.96, 0.92, 0.82), 0.5))
	var posts := int(length / 2.0) + 1
	for k in posts + 1:
		var p := a.lerp(b, float(k) / posts)
		_part("rig", _unit_cyl8, Transform3D(Basis.from_scale(Vector3(0.14, 1.15, 0.14)), Vector3(p.x, a.y + 0.57, p.z)), _mat("gold", Color(0.93, 0.7, 0.24), 0.4))


# ---------------------------------------------------------------------------
# Rigging: the bridges and trapeze platforms, and the trapezes above
# ---------------------------------------------------------------------------

func _build_rigging() -> void:
	var rig := Node3D.new()
	rig.name = "Rigging"
	geo.add_child(rig)
	var planks := _textured("planks", "gulch_boards", 0.12, 0.8, Color(0.85, 0.66, 0.5))
	var steel := _mat("truss", Color(0.32, 0.34, 0.42), 0.4)
	steel.metallic = 0.6
	var half := PLATFORM * 0.5
	for s: float in [-1.0, 1.0]:
		var x := s * POLE_X
		# Bridge spans from each gallery to the platform.
		for e: float in [-1.0, 1.0]:
			var z0 := e * half
			var z1 := e * (BLEACH_BACK + 0.4)
			var zc := (z0 + z1) * 0.5
			var length := absf(z1 - z0)
			_box(rig, "Bridge%d_%d" % [int(s), int(e)], Vector3(BRIDGE_W, 0.3, length), Vector3(x, DECK_Y - 0.15, zc), planks)
			_part("rig", _unit_box, Transform3D(Basis.from_scale(Vector3(BRIDGE_W + 0.1, 0.35, length)), Vector3(x, DECK_Y - 0.48, zc)), steel)
			for side: float in [-1.0, 1.0]:
				var rx := x + side * (BRIDGE_W * 0.5 - 0.09)
				_railing(rig, "BridgeRail%d_%d_%d" % [int(s), int(e), int(side)], Vector3(rx, DECK_Y, z0), Vector3(rx, DECK_Y, e * BLEACH_FRONT))
			# Trestle legs where the span crosses the floor.
			var legz := e * (half + 4.5)
			for side: float in [-1.0, 1.0]:
				var lp := Vector3(x + side * (BRIDGE_W * 0.5 - 0.2), 0, legz)
				_part("rig", _unit_box, Transform3D(Basis.from_scale(Vector3(0.3, DECK_Y - 0.6, 0.3)), lp + Vector3(0, (DECK_Y - 0.6) * 0.5, 0)), steel)
				_collider(rig, "BridgeLeg%d_%d_%d" % [int(s), int(e), int(side)], Vector3(0.32, DECK_Y - 0.6, 0.32), lp + Vector3(0, (DECK_Y - 0.6) * 0.5, 0))
			_rod("rig", Vector3(x - BRIDGE_W * 0.5 + 0.2, 0.3, legz), Vector3(x + BRIDGE_W * 0.5 - 0.2, DECK_Y - 0.7, legz), 0.06, steel)
		# The trapeze platform round the king pole.
		_box(rig, "Platform%d" % int(s), Vector3(PLATFORM, 0.4, PLATFORM), Vector3(x, DECK_Y - 0.2, 0), planks)
		_part("rig", _unit_box, Transform3D(Basis.from_scale(Vector3(PLATFORM + 0.1, 0.4, PLATFORM + 0.1)), Vector3(x, DECK_Y - 0.55, 0)), steel)
		for e: float in [-1.0, 1.0]:
			_railing(rig, "PlatformRail%d_%d" % [int(s), int(e)], Vector3(x + e * (half - 0.09), DECK_Y, -half), Vector3(x + e * (half - 0.09), DECK_Y, half))
			for side: float in [-1.0, 1.0]:
				_railing(rig, "PlatformEnd%d_%d_%d" % [int(s), int(e), int(side)], Vector3(x + side * BRIDGE_W * 0.5, DECK_Y, e * (half - 0.09)),
					Vector3(x + side * (half - 0.09), DECK_Y, e * (half - 0.09)))
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var lp := Vector3(x + c.x * (half - 0.4), 0, c.y * (half - 0.4))
			_part("rig", _unit_box, Transform3D(Basis.from_scale(Vector3(0.35, DECK_Y - 0.6, 0.35)), lp + Vector3(0, (DECK_Y - 0.6) * 0.5, 0)), steel)
			_collider(rig, "PlatformLeg%d_%d_%d" % [int(s), int(c.x), int(c.y)], Vector3(0.37, DECK_Y - 0.6, 0.37), lp + Vector3(0, (DECK_Y - 0.6) * 0.5, 0))
	# The high rig: a ring of truss over the centre ring, trapezes swinging
	# under it and the lines up to the peak (all out of reach, no collision).
	var ring_y := 15.0
	var segs := 24
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		_rod("rig", Vector3(cos(a0) * 10.0, ring_y, sin(a0) * 10.0), Vector3(cos(a1) * 10.0, ring_y, sin(a1) * 10.0), 0.22, steel)
	for s: float in [-1.0, 1.0]:
		_rod("rig", Vector3(s * 10.0, ring_y, 0), Vector3(s * POLE_X, ring_y + 2.0, 0), 0.18, steel)
		_rod("rig", Vector3(0, ring_y, s * 10.0), Vector3(s * 4.0, PEAK_Y - 2.0, 0), 0.08, _mat("rope", Color(0.8, 0.74, 0.6), 0.9))
	var trapeze := Node3D.new()
	trapeze.name = "Trapezes"
	dressing.add_child(trapeze)
	for k in 3:
		var t := Node3D.new()
		t.name = "Trapeze%d" % k
		trapeze.add_child(t)
		t.position = Vector3(-6.0 + k * 6.0, ring_y, -3.0 + k * 3.0)
		for side: float in [-1.0, 1.0]:
			var r := MeshInstance3D.new()
			r.mesh = _unit_cyl8
			r.material_override = _mat("rope", Color(0.8, 0.74, 0.6), 0.9)
			r.scale = Vector3(0.06, 5.0, 0.06)
			r.position = Vector3(side * 0.8, -2.5, 0)
			t.add_child(r)
		var bar := MeshInstance3D.new()
		bar.mesh = _unit_cyl8
		bar.material_override = _mat("gold", Color(0.93, 0.7, 0.24), 0.4)
		bar.scale = Vector3(0.1, 1.7, 0.1)
		bar.rotation.z = PI * 0.5
		bar.position = Vector3(0, -5.0, 0)
		t.add_child(bar)
		_late(t, "res://scripts/props/ambient_motion.gd", {"rock_degrees": 14.0 + k * 3.0, "bob_seconds": 3.2 + k * 0.7})


# ---------------------------------------------------------------------------
# Arena props: pedestals, the cannonball cannon, crates and trunks
# ---------------------------------------------------------------------------

func _build_arena_props() -> void:
	var props := Node3D.new()
	props.name = "ArenaProps"
	geo.add_child(props)
	# Performers' pedestals (drums) in the end rings: cover and a step up.
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * RING_EX, 0, 0)
		for k in 3:
			var a := TAU * k / 3.0 + (0.5 if s > 0 else 0.0)
			var p := c + Vector3(cos(a), 0, sin(a)) * 4.2
			_pedestal(props, "Pedestal%d_%d" % [int(s), k], p, 1.4 if k == 0 else 1.1, 0.9 if k == 0 else 0.7)
	# The human-cannonball cannon in the west ring.
	_cannon(props, "BigCannon", Vector3(-RING_EX - 1.0, 0, 3.5), 0.35, 1.0)
	# Crates and steamer trunks by the doorways and between the rings.
	var crate := _textured("crate", "gulch_boards", 0.25, 0.8, Color(0.75, 0.55, 0.38))
	for entry in [[Vector3(-44.0, 0, -8.0), 20.0], [Vector3(-43.0, 0, 9.5), -15.0], [Vector3(43.0, 0, 8.5), 12.0], [Vector3(26.0, 0, -18.0), 40.0],
			[Vector3(-27.0, 0, 18.0), -30.0], [Vector3(9.0, 0, -12.5), 8.0], [Vector3(-10.0, 0, 12.5), -6.0]]:
		var p: Vector3 = entry[0]
		var yaw := deg_to_rad(entry[1])
		_box_yaw(props, "Crate%d" % int(p.x * 10 + p.z), Vector3(1.6, 1.2, 1.6), p + Vector3(0, 0.6, 0), yaw, crate)
		_part("props", _unit_box, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(1.7, 0.12, 1.7)), p + Vector3(0, 1.0, 0)),
			_mat("trunk_band", Color(0.3, 0.2, 0.14), 0.6))
	for entry in [[Vector3(-41.0, 0, -14.0), 70.0], [Vector3(40.0, 0, 15.0), -60.0], [Vector3(14.0, 0, 13.0), 90.0], [Vector3(-14.0, 0, -13.0), 90.0]]:
		var p: Vector3 = entry[0]
		_trunk(props, "Trunk%d" % int(p.x), p, deg_to_rad(entry[1]))


func _pedestal(parent: Node3D, ped_name: String, p: Vector3, radius: float, height: float) -> void:
	_part("props", _unit_cyl, Transform3D(Basis.from_scale(Vector3(radius * 2.0, height, radius * 2.0)), p + Vector3(0, height * 0.5, 0)), _mat("ped_blue", Color(0.16, 0.26, 0.6), 0.5))
	_part("props", _unit_cyl, Transform3D(Basis.from_scale(Vector3(radius * 2.1, 0.12, radius * 2.1)), p + Vector3(0, height, 0)), _mat("gold", Color(0.93, 0.7, 0.24), 0.4))
	_part("props", _unit_cyl, Transform3D(Basis.from_scale(Vector3(radius * 2.06, 0.18, radius * 2.06)), p + Vector3(0, height * 0.5, 0)), _mat("curb_red", Color(0.78, 0.14, 0.18), 0.5))
	_post(parent, ped_name, radius + 0.02, height + 0.06, p)


func _trunk(parent: Node3D, trunk_name: String, p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	_part("props", _unit_box, Transform3D(b * Basis.from_scale(Vector3(2.4, 1.1, 1.3)), p + Vector3(0, 0.55, 0)), _mat("trunk", Color(0.24, 0.32, 0.55), 0.5))
	for k in 3:
		var off := b * Vector3(-0.9 + k * 0.9, 0, 0)
		_part("props", _unit_box, Transform3D(b * Basis.from_scale(Vector3(0.12, 1.14, 1.34)), p + off + Vector3(0, 0.55, 0)), _mat("gold", Color(0.93, 0.7, 0.24), 0.4))
	_box_yaw(parent, trunk_name, Vector3(2.4, 1.1, 1.3), p + Vector3(0, 0.55, 0), yaw, null)


## A circus cannon on its carriage, barrel raised along +X turned by `yaw`;
## returns the marker at its muzzle (a gun port for the Cannonade).
func _cannon(parent: Node3D, cannon_name: String, p: Vector3, yaw: float, scale: float) -> Node3D:
	var b := Basis(Vector3.UP, yaw)
	var red := _mat("curb_red", Color(0.78, 0.14, 0.18), 0.5)
	var navy := _mat("cannon_navy", Color(0.14, 0.18, 0.42), 0.4)
	var gold := _mat("gold", Color(0.93, 0.7, 0.24), 0.4)
	var pitch := deg_to_rad(28.0)
	var barrel_dir := b * Vector3(cos(pitch), sin(pitch), 0)
	var breech := p + Vector3(0, 1.6 * scale, 0)
	var length := 4.6 * scale
	var muzzle := breech + barrel_dir * length * 0.75
	_rod("props", breech - barrel_dir * length * 0.25, muzzle, 0.6 * scale, navy)
	for k in 3:
		var c := breech + barrel_dir * length * (0.25 * k)
		_rod("props", c - barrel_dir * 0.12, c + barrel_dir * 0.12, 0.66 * scale, gold if k != 1 else red)
	_rod("props", muzzle - barrel_dir * 0.2, muzzle + barrel_dir * 0.1, 0.7 * scale, gold)
	# Carriage: a red box on two big wheels.
	_part("props", _unit_box, Transform3D(b * Basis.from_scale(Vector3(3.2, 1.0, 1.4) * scale), p + Vector3(0, 0.9 * scale, 0)), red)
	for s: float in [-1.0, 1.0]:
		var w := p + b * Vector3(0.2, 0.95, s * 0.95) * scale
		_part("props", _unit_cyl, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.9, 0.18, 1.9) * scale), w), gold)
		_part("props", _unit_cyl, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.5, 0.3, 0.5) * scale), w), navy)
	var body := _collider(parent, cannon_name, Vector3(3.4, 2.2, 2.2) * scale, p + Vector3(0, 1.1 * scale, 0))
	body.rotation.y = yaw
	var port := Marker3D.new()
	port.name = cannon_name + "Muzzle"
	port.position = muzzle + barrel_dir * 0.4
	dressing.add_child(port)
	port.add_to_group("cove_gunport", true)
	return port


# ---------------------------------------------------------------------------
# Loadout station in the centre ring; the gallery cannons
# ---------------------------------------------------------------------------

func _build_station() -> void:
	var station: Node3D = (load("res://scenes/props/kiosk.tscn") as PackedScene).instantiate()
	station.name = "Station"
	geo.add_child(station)
	station.position = STATION
	# A painted star on the sawdust round it.
	var rug := _mat("rug_star", Color(0.93, 0.7, 0.24), 0.8)
	for k in 5:
		var a := TAU * k / 5.0
		_part("tent", _unit_box, Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(5.5, 0.03, 1.1)), Vector3(cos(a) * 3.2, 0.07, sin(a) * 3.2)), rug)
	# Two cannons on the galleries (the Cannonade wave fires them at the rings).
	_cannon(geo, "GalleryCannonN", Vector3(8.0, DECK_Y, -(BLEACH_BACK + 3.6)), PI * 0.5, 0.75)
	_cannon(geo, "GalleryCannonS", Vector3(-8.0, DECK_Y, BLEACH_BACK + 3.6), -PI * 0.5, 0.75)


# ---------------------------------------------------------------------------
# West: the animal-wagon yard
# ---------------------------------------------------------------------------

func _build_yard() -> void:
	var yard := Node3D.new()
	yard.name = "WagonYard"
	geo.add_child(yard)
	var wagons := [[Vector3(-64.0, 0, -15.0), 18.0, 0], [Vector3(-73.0, 0, 9.0), -12.0, 1], [Vector3(-60.0, 0, 24.0), 72.0, 2],
		[Vector3(-74.0, 0, -32.0), 4.0, 3], [Vector3(-46.0, 0, 37.0), -8.0, 1], [Vector3(-40.0, 0, -38.5), 6.0, 2]]
	for i in wagons.size():
		_wagon(yard, "Wagon%d" % i, wagons[i][0], deg_to_rad(wagons[i][1]), wagons[i][2])
	# Hay bales and water barrels as low cover.
	var hay := _mat("hay", Color(0.86, 0.72, 0.36), 0.95)
	for entry in [[Vector3(-58.0, 0, -4.0), 10.0], [Vector3(-66.0, 0, -3.0), -20.0], [Vector3(-79.0, 0, -12.0), 80.0], [Vector3(-56.0, 0, 12.0), 30.0]]:
		var p: Vector3 = entry[0]
		var yaw := deg_to_rad(entry[1])
		_box_yaw(yard, "Hay%d" % int(p.x * 10 + p.z), Vector3(2.4, 1.1, 1.2), p + Vector3(0, 0.55, 0), yaw, hay)
		_part("yard", _unit_box, Transform3D(Basis(Vector3.UP, yaw + 0.2) * Basis.from_scale(Vector3(2.3, 1.0, 1.1)), p + Vector3(0.2, 1.6, 0.1)), hay)
		_box_yaw(yard, "HayTop%d" % int(p.x * 10 + p.z), Vector3(2.3, 1.0, 1.1), p + Vector3(0.2, 1.6, 0.1), yaw + 0.2, null)
	for p: Vector3 in [Vector3(-52.0, 0, -20.0), Vector3(-80.0, 0, 26.0), Vector3(-68.0, 0, 34.0)]:
		_part("yard", _unit_cyl, Transform3D(Basis.from_scale(Vector3(1.2, 1.4, 1.2)), p + Vector3(0, 0.7, 0)), _mat("barrel", Color(0.42, 0.26, 0.16), 0.7))
		_part("yard", _unit_cyl, Transform3D(Basis.from_scale(Vector3(1.26, 0.1, 1.26)), p + Vector3(0, 1.1, 0)), _mat("trunk_band", Color(0.3, 0.2, 0.14), 0.6))
		_post(yard, "Barrel%d" % int(p.z), 0.62, 1.4, p)


## A circus cage wagon (8 x 3 m) on four wheels, bars on both long sides, a
## painted top board; `style` picks its colours and name board.
func _wagon(parent: Node3D, wagon_name: String, p: Vector3, yaw: float, style: int) -> void:
	var b := Basis(Vector3.UP, yaw)
	var colours := [Color(0.72, 0.12, 0.16), Color(0.16, 0.3, 0.62), Color(0.12, 0.48, 0.44), Color(0.46, 0.24, 0.6)]
	var body_m := _mat("wagon%d" % style, colours[style], 0.5)
	var gold := _mat("gold", Color(0.93, 0.7, 0.24), 0.4)
	var dark := _mat("wagon_dark", Color(0.12, 0.1, 0.14), 0.6)
	var length := 8.0
	var width := 3.0
	var floor_y := 1.1
	var height := 3.0
	_part("yard", _unit_box, Transform3D(b * Basis.from_scale(Vector3(length, 0.4, width)), p + b * Vector3(0, floor_y, 0)), body_m)
	_part("yard", _unit_box, Transform3D(b * Basis.from_scale(Vector3(length + 0.3, 0.5, width + 0.3)), p + b * Vector3(0, floor_y + height + 0.25, 0)), body_m)
	for side: float in [-1.0, 1.0]:
		_part("yard", _unit_box, Transform3D(b * Basis.from_scale(Vector3(length - 0.4, 0.7, 0.1)), p + b * Vector3(0, floor_y + height + 0.25, side * (width * 0.5 + 0.2))), gold)
	# Solid ends and a dark back panel; bars on both long sides.
	for e: float in [-1.0, 1.0]:
		_part("yard", _unit_box, Transform3D(b * Basis.from_scale(Vector3(0.3, height, width)), p + b * Vector3(e * (length * 0.5 - 0.15), floor_y + height * 0.5, 0)), body_m)
	_part("yard", _unit_box, Transform3D(b * Basis.from_scale(Vector3(length - 0.6, height, 0.2)), p + b * Vector3(0, floor_y + height * 0.5, 0)), dark)
	for side: float in [-1.0, 1.0]:
		var x := -length * 0.5 + 0.7
		while x < length * 0.5 - 0.5:
			_part("yard", _unit_cyl8, Transform3D(b * Basis.from_scale(Vector3(0.09, height, 0.09)), p + b * Vector3(x, floor_y + height * 0.5, side * (width * 0.5 - 0.1))), gold)
			x += 0.45
	# The undercarriage and wheels.
	_part("yard", _unit_box, Transform3D(b * Basis.from_scale(Vector3(length - 1.0, floor_y - 0.1, width - 0.6)), p + b * Vector3(0, (floor_y - 0.1) * 0.5, 0)), dark)
	for e: float in [-1.0, 1.0]:
		for side: float in [-1.0, 1.0]:
			var w := p + b * Vector3(e * (length * 0.5 - 1.3), 0.95, side * (width * 0.5 + 0.12))
			_part("yard", _unit_cyl, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.9, 0.16, 1.9)), w), gold)
			_part("yard", _unit_cyl, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.5, 0.3, 0.5)), w), dark)
	_box_yaw(parent, wagon_name, Vector3(length, floor_y + height + 0.5, width + 0.4), p + Vector3(0, (floor_y + height + 0.5) * 0.5, 0), yaw, null)
	var names := ["THE LION'S DEN", "BEARS!", "THE BIG CATS", "MENAGERIE"]
	for side: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.name = "%sSign%d" % [wagon_name, int(side)]
		label.text = names[style]
		label.font_size = 96
		label.pixel_size = 0.012
		label.modulate = Color(0.3, 0.1, 0.06)
		label.outline_size = 0
		label.shaded = true
		label.position = p + b * Vector3(0, floor_y + height + 0.25, side * (width * 0.5 + 0.27))
		label.rotation.y = yaw + (0.0 if side > 0 else PI)
		dressing.add_child(label)


# ---------------------------------------------------------------------------
# East: the sideshow alley to the main entrance
# ---------------------------------------------------------------------------

func _build_alley() -> void:
	var alley := Node3D.new()
	alley.name = "SideshowAlley"
	geo.add_child(alley)
	var booths := [["FIRE EATER", 0], ["HALL OF MIRRORS", 1], ["STRONGEST ARM", 2], ["FORTUNES TOLD", 3], ["THE TWO-TAILED CAT", 1], ["WONDERS OF THE DEEP", 0]]
	var k := 0
	for side: float in [-1.0, 1.0]:
		for i in 3:
			_booth(alley, "Booth%d" % k, Vector3(60.0 + i * 8.5, 0, side * 13.0), 0.0 if side < 0 else PI, booths[k][0], booths[k][1])
			k += 1
	# Lamp-strung poles down the alley and the entrance arch at the tent.
	var pole := _mat("pole", Color(0.86, 0.7, 0.32), 0.4)
	for i in 4:
		for side: float in [-1.0, 1.0]:
			var p := Vector3(56.0 + i * 8.5, 0, side * 8.0)
			_part("alley", _unit_cyl8, Transform3D(Basis.from_scale(Vector3(0.24, 6.0, 0.24)), p + Vector3(0, 3.0, 0)), pole)
			_post(alley, "AlleyPole%d_%d" % [i, int(side)], 0.15, 6.0, p)
		_bulb_string(Vector3(56.0 + i * 8.5, 5.8, -8.0), Vector3(56.0 + i * 8.5, 5.8, 8.0), 9)
	_bulb_string(Vector3(56.0, 5.8, -8.0), Vector3(81.5, 5.8, -8.0), 22)
	_bulb_string(Vector3(56.0, 5.8, 8.0), Vector3(81.5, 5.8, 8.0), 22)
	# The marquee over the main doorway.
	var arch_x := TENT_HALF + TENT_R + 2.0
	var red := _mat("curb_red", Color(0.78, 0.14, 0.18), 0.5)
	for side: float in [-1.0, 1.0]:
		var p := Vector3(arch_x, 0, side * 4.6)
		_part("alley", _unit_box, Transform3D(Basis.from_scale(Vector3(0.9, 7.5, 0.9)), p + Vector3(0, 3.75, 0)), red)
		_collider(alley, "ArchLeg%d" % int(side), Vector3(0.9, 7.5, 0.9), p + Vector3(0, 3.75, 0))
	_part("alley", _unit_box, Transform3D(Basis.from_scale(Vector3(1.0, 2.2, 10.6)), Vector3(arch_x, 8.2, 0)), red)
	_part("alley", _unit_box, Transform3D(Basis.from_scale(Vector3(1.1, 1.6, 9.6)), Vector3(arch_x, 8.2, 0)), _mat("curb_top", Color(0.96, 0.92, 0.82), 0.5))
	for side: float in [-1.0, 1.0]:
		var sign := Label3D.new()
		sign.name = "MarqueeSign%d" % int(side)
		sign.text = "THE GRAND RING"
		sign.font_size = 160
		sign.pixel_size = 0.011
		sign.modulate = Color(0.75, 0.1, 0.14)
		sign.outline_size = 0
		sign.shaded = true
		sign.position = Vector3(arch_x + side * 0.58, 8.2, 0)
		sign.rotation.y = PI * 0.5 * side
		dressing.add_child(sign)
	_bulb_string(Vector3(arch_x + 0.6, 9.3, -5.2), Vector3(arch_x + 0.6, 9.3, 5.2), 14, 0.0)


## A sideshow booth (6 x 4 m) facing -Z turned by `yaw`: a painted front with a
## striped awning, a name board, a closed shutter.
func _booth(parent: Node3D, booth_name: String, p: Vector3, yaw: float, title: String, style: int) -> void:
	var b := Basis(Vector3.UP, yaw)
	var colours := [Color(0.72, 0.12, 0.16), Color(0.16, 0.3, 0.62), Color(0.12, 0.48, 0.44), Color(0.46, 0.24, 0.6)]
	var body_m := _mat("wagon%d" % style, colours[style], 0.5)
	var cream := _mat("curb_top", Color(0.96, 0.92, 0.82), 0.5)
	var gold := _mat("gold", Color(0.93, 0.7, 0.24), 0.4)
	var w := 6.0
	var d := 4.0
	var h := 3.6
	var front := b * Vector3(0, 0, 1)
	_part("alley", _unit_box, Transform3D(b * Basis.from_scale(Vector3(w, h, d)), p + Vector3(0, h * 0.5, 0)), body_m)
	_part("alley", _unit_box, Transform3D(b * Basis.from_scale(Vector3(w - 1.4, 1.6, 0.1)), p + Vector3(0, 1.6, 0) + front * (d * 0.5 + 0.03)), _mat("shutter", Color(0.3, 0.22, 0.18), 0.7))
	_part("alley", _unit_box, Transform3D(b * Basis.from_scale(Vector3(w + 0.2, 0.3, 0.6)), p + Vector3(0, 0.95, 0) + front * (d * 0.5 + 0.25)), cream)
	for k in 6:
		var x := -w * 0.5 + (k + 0.5) * w / 6.0
		_part("alley", _unit_box, Transform3D(b * Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3(w / 6.0, 0.08, 1.8)), p + b * Vector3(x, h - 0.15, d * 0.5 + 0.7)),
			_mat("curb_red", Color(0.78, 0.14, 0.18), 0.5) if k % 2 == 0 else cream)
	_part("alley", _unit_box, Transform3D(b * Basis.from_scale(Vector3(w + 0.4, 1.5, 0.2)), p + b * Vector3(0, h + 0.75, d * 0.5 - 0.1)), cream)
	_part("alley", _unit_box, Transform3D(b * Basis.from_scale(Vector3(w + 0.6, 0.16, 0.26)), p + b * Vector3(0, h + 1.5, d * 0.5 - 0.1)), gold)
	var label := Label3D.new()
	label.name = booth_name + "Sign"
	label.text = title
	label.font_size = 96
	# Long names are set smaller so they stay on the board.
	label.pixel_size = minf(0.0075, (w - 0.4) / (title.length() * 96.0 * 0.62))
	label.modulate = (colours[style] as Color).darkened(0.2)
	label.outline_size = 0
	label.shaded = true
	label.position = p + b * Vector3(0, h + 0.75, d * 0.5 + 0.02)
	label.rotation.y = yaw
	dressing.add_child(label)
	_box_yaw(parent, booth_name, Vector3(w, h, d), p + Vector3(0, h * 0.5, 0), yaw, null)


## A string of glowing bulbs sagging between two points.
func _bulb_string(a: Vector3, b: Vector3, count: int, sag := 0.6) -> void:
	var bulb := _mat("bulb", Color(1.0, 0.85, 0.5), 0.3, Color(1.0, 0.78, 0.4), 3.0)
	var wire := _mat("wire", Color(0.1, 0.1, 0.12), 0.6)
	var prev := a
	for k in count + 1:
		var t := float(k) / count
		var p := a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)
		if k > 0:
			_rod("lights", prev, p, 0.02, wire)
		if k > 0 and k < count:
			_part("lights", _unit_sphere, Transform3D(Basis.from_scale(Vector3.ONE * 0.2), p - Vector3(0, 0.12, 0)), bulb)
		prev = p


# ---------------------------------------------------------------------------
# The grounds round the tent: generator trucks, searchlights, stacked crates
# ---------------------------------------------------------------------------

func _build_grounds() -> void:
	var g := Node3D.new()
	g.name = "Grounds"
	geo.add_child(g)
	for entry in [[Vector3(-20.0, 0, -39.5), 0.0], [Vector3(30.0, 0, 39.0), PI], [Vector3(44.0, 0, -37.0), 0.4]]:
		_truck(g, "Truck%d" % int(entry[0].x), entry[0], entry[1])
	# Searchlights on stands sweeping the sky.
	var lights := Node3D.new()
	lights.name = "Searchlights"
	dressing.add_child(lights)
	var k := 0
	for p: Vector3 in [Vector3(-30.0, 0, -40.0), Vector3(24.0, 0, -41.0), Vector3(-24.0, 0, 41.0), Vector3(60.0, 0, 30.0)]:
		_part("grounds", _unit_box, Transform3D(Basis.from_scale(Vector3(1.8, 1.2, 1.8)), p + Vector3(0, 0.6, 0)), _mat("cannon_navy", Color(0.14, 0.18, 0.42), 0.4))
		_collider(g, "SearchBase%d" % k, Vector3(1.8, 1.2, 1.8), p + Vector3(0, 0.6, 0))
		var head := Node3D.new()
		head.name = "Search%d" % k
		lights.add_child(head)
		head.position = p + Vector3(0, 1.6, 0)
		head.rotation.y = k * 1.3
		var lamp := MeshInstance3D.new()
		lamp.mesh = _unit_cyl
		lamp.material_override = _mat("searchlamp", Color(1.0, 0.95, 0.8), 0.3, Color(1.0, 0.92, 0.7), 4.0)
		lamp.scale = Vector3(1.0, 0.5, 1.0)
		lamp.rotation.x = -0.6
		head.add_child(lamp)
		var beam := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 5.0
		cone.bottom_radius = 0.4
		cone.height = 70.0
		cone.radial_segments = 16
		cone.cap_top = false
		cone.cap_bottom = false
		beam.mesh = cone
		var bm := StandardMaterial3D.new()
		bm.resource_name = "beam"
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bm.albedo_color = Color(0.5, 0.5, 0.42, 0.1)
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material_override = bm
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.rotation.x = -0.6
		beam.position = Vector3(0, cos(0.6) * 35.0, -sin(0.6) * 35.0)
		head.add_child(beam)
		_late(head, "res://scripts/props/ambient_motion.gd", {"spin_degrees_per_second": 9.0 + k * 2.0})
		k += 1
	# Stacked crates by the hoarding.
	var crate := _textured("crate", "gulch_boards", 0.25, 0.8, Color(0.75, 0.55, 0.38))
	for entry in [[Vector3(4.0, 0, 40.0), 10.0], [Vector3(-48.0, 0, -32.0), -20.0], [Vector3(66.0, 0, -28.0), 35.0], [Vector3(70.0, 0, 36.0), 5.0], [Vector3(-56.0, 0, 41.0), 60.0]]:
		var p: Vector3 = entry[0]
		var yaw := deg_to_rad(entry[1])
		_box_yaw(g, "Stack%d" % int(p.x * 10 + p.z), Vector3(2.0, 2.0, 2.0), p + Vector3(0, 1.0, 0), yaw, crate)
		_part("grounds", _unit_box, Transform3D(Basis(Vector3.UP, yaw + 0.4) * Basis.from_scale(Vector3(1.4, 1.4, 1.4)), p + Vector3(0, 2.7, 0)), crate)
		_box_yaw(g, "StackTop%d" % int(p.x * 10 + p.z), Vector3(1.4, 1.4, 1.4), p + Vector3(0, 2.7, 0), yaw + 0.4, null)


func _truck(parent: Node3D, truck_name: String, p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var red := _mat("truck_red", Color(0.62, 0.12, 0.14), 0.45)
	var cream := _mat("curb_top", Color(0.96, 0.92, 0.82), 0.5)
	var dark := _mat("wagon_dark", Color(0.12, 0.1, 0.14), 0.6)
	_part("grounds", _unit_box, Transform3D(b * Basis.from_scale(Vector3(7.0, 3.2, 2.8)), p + b * Vector3(-1.0, 2.1, 0)), cream)
	_part("grounds", _unit_box, Transform3D(b * Basis.from_scale(Vector3(7.06, 0.5, 2.86)), p + b * Vector3(-1.0, 2.9, 0)), red)
	_part("grounds", _unit_box, Transform3D(b * Basis.from_scale(Vector3(2.4, 2.4, 2.6)), p + b * Vector3(3.6, 1.7, 0)), red)
	_part("grounds", _unit_box, Transform3D(b * Basis.from_scale(Vector3(0.1, 0.9, 2.2)), p + b * Vector3(4.82, 2.3, 0)), _mat("glass_dark", Color(0.2, 0.26, 0.36), 0.1))
	_part("grounds", _unit_box, Transform3D(b * Basis.from_scale(Vector3(9.4, 0.5, 2.4)), p + b * Vector3(0.2, 0.75, 0)), dark)
	for x: float in [-3.4, 1.0, 3.6]:
		for s: float in [-1.0, 1.0]:
			_part("grounds", _unit_cyl, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, 0.4, 1.0)), p + b * Vector3(x, 0.5, s * 1.35)), dark)
	_box_yaw(parent, truck_name, Vector3(9.6, 3.7, 2.9), p + b * Vector3(0.2, 1.85, 0), yaw, null)


# ---------------------------------------------------------------------------
# The hoarding: painted boards all round, gates with rope cordons
# ---------------------------------------------------------------------------

func _build_hoarding() -> void:
	var h := Node3D.new()
	h.name = "Hoarding"
	geo.add_child(h)
	var walls := _player_walls()
	var corners := [Vector3(-FENCE_X, 0, -FENCE_Z), Vector3(FENCE_X, 0, -FENCE_Z), Vector3(FENCE_X, 0, FENCE_Z), Vector3(-FENCE_X, 0, FENCE_Z)]
	var red := _mat("board_red", Color(0.7, 0.12, 0.15), 0.6)
	var cream := _mat("board_cream", Color(0.92, 0.86, 0.72), 0.6)
	var post_m := _mat("stake", Color(0.4, 0.28, 0.18), 0.8)
	var k := 0
	for si in 4:
		var a: Vector3 = corners[si]
		var b: Vector3 = corners[(si + 1) % 4]
		var length := a.distance_to(b)
		var dir := (b - a) / length
		var yaw := atan2(-dir.z, dir.x)
		var cuts: Array = []
		for g in GATES:
			var c: Vector3 = g[1]
			var along := (c - a).dot(dir)
			if absf((c - a).cross(dir).y) < 0.5 and along > 0.0 and along < length:
				cuts.append([along - float(g[2]), along + float(g[2])])
		var t := 0.0
		while t < length - 0.01:
			var t1 := minf(t + 2.4, length)
			var mid := (t + t1) * 0.5
			var open := false
			for c in cuts:
				if mid > c[0] and mid < c[1]:
					open = true
			if not open:
				_part("fence", _unit_box, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(t1 - t, FENCE_H, 0.15)), a + dir * mid + Vector3(0, FENCE_H * 0.5, 0)),
					red if k % 2 == 0 else cream)
				_part("fence", _unit_box, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(0.18, FENCE_H + 0.4, 0.3)), a + dir * t + Vector3(0, (FENCE_H + 0.4) * 0.5, 0)), post_m)
			t = t1
			k += 1
		var edges := [0.0]
		for c in cuts:
			edges.append(c[0])
			edges.append(c[1])
		edges.append(length)
		for i in range(0, edges.size(), 2):
			var e0: float = edges[i]
			var e1: float = edges[i + 1]
			if e1 - e0 < 0.2:
				continue
			_collider(h, "Hoarding%d_%d" % [si, i], Vector3(e1 - e0, FENCE_H, 0.4), a + dir * (e0 + e1) * 0.5 + Vector3(0, FENCE_H * 0.5, 0)).rotation.y = yaw
		_player_wall(walls, "Boundary%d" % si, a, b, PLAYER_WALL_H)
	# Gates: two tall painted posts topped with gold balls and a rope cordon
	# across (the player-only wall in the gate is the cordon).
	for g in GATES:
		var c: Vector3 = g[1]
		var half: float = g[2]
		var along := Vector3(1, 0, 0) if absf(c.z) > FENCE_Z - 1.0 else Vector3(0, 0, 1)
		for s: float in [-1.0, 1.0]:
			var p := c + along * s * (half + 0.3)
			_part("fence", _unit_box, Transform3D(Basis.from_scale(Vector3(0.6, 5.0, 0.6)), p + Vector3(0, 2.5, 0)), _mat("curb_red", Color(0.78, 0.14, 0.18), 0.5))
			_part("fence", _unit_sphere, Transform3D(Basis.from_scale(Vector3.ONE * 0.7), p + Vector3(0, 5.3, 0)), _mat("gold", Color(0.93, 0.7, 0.24), 0.4))
			_collider(h, "GatePost%s%d" % [g[0], int(s)], Vector3(0.6, 5.0, 0.6), p + Vector3(0, 2.5, 0))
		var rope := _mat("cordon", Color(0.75, 0.1, 0.14), 0.6)
		for y: float in [0.6, 1.1]:
			_rod("fence", c - along * half + Vector3(0, y, 0), c + along * half + Vector3(0, y, 0), 0.05, rope)
		for s: float in [-0.5, 0.0, 0.5]:
			_part("fence", _unit_cyl8, Transform3D(Basis.from_scale(Vector3(0.12, 1.2, 0.12)), c + along * s * half * 2.0 + Vector3(0, 0.6, 0)), _mat("gold", Color(0.93, 0.7, 0.24), 0.4))
	# Out past the hoarding: dark fields, a far line of trees, the midway's lights.
	var trees := _mat("trees", Color(0.05, 0.07, 0.09), 0.9)
	for i in 60:
		var a := TAU * i / 60.0
		var r := _rng.randf_range(125.0, 150.0)
		var p := Vector3(cos(a) * r * 1.2, 0, sin(a) * r * 0.8)
		var s := _rng.randf_range(10.0, 20.0)
		_part("far", _unit_sphere, Transform3D(Basis.from_scale(Vector3(s * 1.6, s * 1.4, s * 1.6)), p + Vector3(0, s * 0.4, 0)), trees)
	var far_bulb := _mat("bulb", Color(1.0, 0.85, 0.5), 0.3, Color(1.0, 0.78, 0.4), 3.0)
	for i in 40:
		var a := TAU * i / 40.0 + 0.05
		var p := Vector3(cos(a) * 112.0, _rng.randf_range(2.0, 9.0), sin(a) * 76.0)
		_part("far", _unit_sphere, Transform3D(Basis.from_scale(Vector3.ONE * 0.9), p), far_bulb)


# ---------------------------------------------------------------------------
# Lights: the rings, the stands, the alley and the yard
# ---------------------------------------------------------------------------

func _build_lights() -> void:
	var lights := Node3D.new()
	lights.name = "Lights"
	dressing.add_child(lights)
	_omni(lights, "CentreRing", Vector3(0, 12.0, 0), Color(1.0, 0.86, 0.62), 1.9, 22.0)
	_omni(lights, "WestRing", Vector3(-RING_EX, 10.0, 0), Color(1.0, 0.7, 0.55), 1.5, 18.0)
	_omni(lights, "EastRing", Vector3(RING_EX, 10.0, 0), Color(0.75, 0.8, 1.0), 1.5, 18.0)
	_omni(lights, "StandN", Vector3(0, 9.0, -22.0), Color(1.0, 0.8, 0.6), 1.2, 20.0)
	_omni(lights, "StandS", Vector3(0, 9.0, 22.0), Color(1.0, 0.8, 0.6), 1.2, 20.0)
	_omni(lights, "StationGlow", STATION + Vector3(0, 4.0, 3.0), Color(1.0, 0.84, 0.55), 1.0, 10.0)
	_omni(lights, "Alley", Vector3(68.0, 5.0, 0), Color(1.0, 0.78, 0.45), 1.6, 20.0)
	_omni(lights, "Yard", Vector3(-66.0, 6.0, 0), Color(0.9, 0.7, 0.5), 1.1, 22.0)
	_omni(lights, "MarqueeGlow", Vector3(TENT_HALF + TENT_R + 4.0, 7.0, 0), Color(1.0, 0.8, 0.5), 1.2, 12.0)
	# Spotlight rigs on the galleries aimed into the rings (the lamps glow; the
	# omni lights above the rings do the lighting).
	for entry in [[Vector3(-12.0, DECK_Y, -29.0), Vector3(-RING_EX, 0, 0)], [Vector3(12.0, DECK_Y, -29.0), Vector3(0, 0, 0)],
			[Vector3(-12.0, DECK_Y, 29.0), Vector3(0, 0, 0)], [Vector3(12.0, DECK_Y, 29.0), Vector3(RING_EX, 0, 0)]]:
		var p: Vector3 = entry[0]
		var to: Vector3 = entry[1]
		_part("lights", _unit_cyl8, Transform3D(Basis.from_scale(Vector3(0.14, 2.2, 0.14)), p + Vector3(0, 1.1, 0)), _mat("truss", Color(0.32, 0.34, 0.42), 0.4))
		var head := p + Vector3(0, 2.4, 0)
		var dir := (to - head).normalized()
		var basis := Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5)
		_part("lights", _unit_cyl, Transform3D(basis * Basis.from_scale(Vector3(0.8, 1.0, 0.8)), head), _mat("cannon_navy", Color(0.14, 0.18, 0.42), 0.4))
		_part("lights", _unit_cyl, Transform3D(basis * Basis.from_scale(Vector3(0.7, 0.05, 0.7)), head + dir * 0.52), _mat("searchlamp", Color(1.0, 0.95, 0.8), 0.3, Color(1.0, 0.92, 0.7), 4.0))
	# Bulb garlands from the king poles out toward the eaves.
	for s: float in [-1.0, 1.0]:
		for k in 6:
			var u := (k + 0.5) / 6.0
			var a := Vector3(s * POLE_X, 16.0, 0)
			var e := Vector3(s * POLE_X + cos(u * PI - PI * 0.5) * 22.0 * s, 9.0, sin(u * PI - PI * 0.5) * 24.0)
			_bulb_string(a, e, 12, 1.2)


# ---------------------------------------------------------------------------
# Exit: the portal inside the main doorway and the lamps leading to it
# ---------------------------------------------------------------------------

func _build_exit() -> void:
	var portal: Node3D = (load("res://scenes/props/portal.tscn") as PackedScene).instantiate()
	portal.name = "Portal"
	geo.add_child(portal)
	portal.position = PORTAL
	portal.rotation.y = -PI * 0.5
	var lights := Node3D.new()
	lights.name = "ExitLights"
	level.add_child(lights)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.35
	disc.bottom_radius = 0.4
	disc.height = 0.12
	disc.radial_segments = 12
	var a := STATION + Vector3(10.5, 0, 0)
	var b := PORTAL + Vector3(-3.0, 0, 0)
	var steps := 7
	for k in steps:
		var t := float(k) / (steps - 1)
		for s: float in [-1.0, 1.0]:
			var mi := MeshInstance3D.new()
			mi.name = "ExitLight%02d%s" % [k, "L" if s < 0 else "R"]
			mi.mesh = disc
			mi.position = a.lerp(b, t) + Vector3(0, 0.07, s * 2.4)
			lights.add_child(mi)
			_late(mi, "res://scripts/props/exit_light.gd", {"order": k})


# ---------------------------------------------------------------------------
# Markers
# ---------------------------------------------------------------------------

func _build_markers() -> void:
	var start := Marker3D.new()
	start.name = "PlayerSpawn"
	start.position = Vector3(0.0, 0.1, 6.5)
	start.add_to_group("player_spawn", true)
	level.add_child(start)
	var spawns := Node3D.new()
	spawns.name = "EnemySpawns"
	level.add_child(spawns)
	for g in GATES:
		var m := Marker3D.new()
		m.name = "Spawn" + g[0]
		var p: Vector3 = g[3]
		var c: Vector3 = g[1]
		m.position = p
		m.rotation.y = atan2(-(c.x - p.x), -(c.z - p.z))
		m.add_to_group("enemy_spawn", true)
		spawns.add_child(m)


# ---------------------------------------------------------------------------
# Weather: the storm (rain outside the tent, lightning) and the Cannonade
# ---------------------------------------------------------------------------

func _build_weather() -> void:
	var rain := MultiMeshInstance3D.new()
	rain.name = "Rain"
	level.add_child(rain)
	var shelters: Array[AABB] = [
		AABB(Vector3(-TENT_HALF - TENT_R * 0.7, -1.0, -TENT_R * 0.95), Vector3((TENT_HALF + TENT_R * 0.7) * 2.0, PEAK_Y + 8.0, TENT_R * 1.9)),
		AABB(Vector3(-TENT_HALF - TENT_R, -1.0, -TENT_R * 0.6), Vector3((TENT_HALF + TENT_R) * 2.0, PEAK_Y, TENT_R * 1.2)),
	]
	_late(rain, "res://scripts/props/jungle_rain.gd", {"shelters": shelters})
	var storm := Node.new()
	storm.name = "Storm"
	level.add_child(storm)
	_late(storm, "res://scripts/props/top_storm.gd", {})
	var cannonade := Node3D.new()
	cannonade.name = "Cannonade"
	level.add_child(cannonade)
	_late(cannonade, "res://scripts/props/top_cannonade.gd", {})


# ---------------------------------------------------------------------------
# Navigation
# ---------------------------------------------------------------------------

func _bake_navigation(region: NavigationRegion3D) -> void:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	mesh.cell_size = 0.25
	mesh.cell_height = 0.25
	mesh.agent_height = 1.75
	mesh.agent_radius = 0.75
	mesh.agent_max_climb = 0.25
	mesh.agent_max_slope = 40.0
	mesh.region_min_size = 14.0
	mesh.filter_baking_aabb = AABB(Vector3(-FENCE_X - 6.0, -1.0, -FENCE_Z - 6.0), Vector3(FENCE_X * 2 + 12.0, DECK_Y + 4.0, FENCE_Z * 2 + 12.0))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, region)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	var before := mesh.get_polygon_count()
	region.navigation_mesh = _largest_island(mesh)
	print("build_grand_ring: navmesh polygons = %d (dropped %d on islands)" % [region.navigation_mesh.get_polygon_count(),
		before - region.navigation_mesh.get_polygon_count()])


## Keeps only the largest connected set of polygons (drops the tops of props
## and anything else nothing can reach).
func _largest_island(mesh: NavigationMesh) -> NavigationMesh:
	var count := mesh.get_polygon_count()
	var parent := PackedInt32Array()
	parent.resize(count)
	for i in count:
		parent[i] = i
	var owner_of := {}
	for i in count:
		for v in mesh.get_polygon(i):
			if owner_of.has(v):
				parent[_find(parent, i)] = _find(parent, owner_of[v])
			else:
				owner_of[v] = i
	var sizes := {}
	for i in count:
		var r := _find(parent, i)
		sizes[r] = int(sizes.get(r, 0)) + 1
	var best := -1
	for r in sizes:
		if best < 0 or sizes[r] > sizes[best]:
			best = r
	var out: NavigationMesh = mesh.duplicate()
	out.clear_polygons()
	var verts := mesh.get_vertices()
	var remap := {}
	var kept := PackedVector3Array()
	for i in count:
		if _find(parent, i) != best:
			continue
		var mapped := PackedInt32Array()
		for v in mesh.get_polygon(i):
			if not remap.has(v):
				remap[v] = kept.size()
				kept.append(verts[v])
			mapped.append(remap[v])
		out.add_polygon(mapped)
	out.vertices = kept
	return out


func _find(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _late(node: Node, script_path: String, props: Dictionary) -> void:
	_late_scripts.append([node, script_path, props])


func _omni(parent: Node3D, light_name: String, pos: Vector3, color: Color, energy: float, light_range: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = light_name
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.2
	l.shadow_enabled = false
	parent.add_child(l)
	_light_count += 1
	return l


## Queues a primitive for the merged mesh of `chunk` (one draw call per
## texture in each chunk; see CityMapBatch.compound).
func _part(chunk: String, mesh: Mesh, xform: Transform3D, material: Material) -> void:
	if not _parts.has(chunk):
		_parts[chunk] = []
	_parts[chunk].append([mesh, xform, material])


## A merged box (no collision).
func _bbox(chunk: String, size: Vector3, pos: Vector3, material: Material, yaw := 0.0) -> void:
	_part(chunk, _unit_box, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), pos), material)


## A merged cylinder from a to b of radius r.
func _rod(chunk: String, a: Vector3, b: Vector3, r: float, material: Material) -> void:
	var dir := b - a
	var length := dir.length()
	if length < 0.01:
		return
	var y := dir / length
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	_part(chunk, _unit_cyl8, Transform3D(Basis(x, y, z) * Basis.from_scale(Vector3(r * 2.0, length, r * 2.0)), (a + b) * 0.5), material)


func _flush_parts() -> void:
	var holder := Node3D.new()
	holder.name = "Batched"
	dressing.add_child(holder)
	for chunk in _parts:
		var mi := MeshInstance3D.new()
		mi.name = (chunk as String).to_pascal_case()
		mi.mesh = Batch.compound(_parts[chunk])
		if chunk == "far":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)


func _mat(key: String, color: Color, roughness := 0.7, emission := Color.BLACK, energy := 0.0) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.resource_name = key
	m.albedo_color = color
	m.roughness = roughness
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	_materials[key] = m
	return m


## World-projected texture (triplanar), tinted, with its normal map when present.
func _textured(key: String, texture: String, scale: float, roughness: float, tint := Color.WHITE) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.resource_name = key
	m.albedo_texture = load(TEXTURES + texture + ".png")
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var normal_path := TEXTURES + texture + "_normal.png"
	if ResourceLoader.exists(normal_path):
		m.normal_enabled = true
		m.normal_texture = load(normal_path)
		m.normal_scale = 0.8
	m.roughness = roughness
	_materials[key] = m
	return m


## A collider with its box drawn (merged).
func _box(parent: Node3D, box_name: String, size: Vector3, pos: Vector3, material: Material) -> StaticBody3D:
	var body := _collider(parent, box_name, size, pos)
	_bbox("props", size, pos, material)
	return body


## A turned box collider, also drawn as a box when `material` is given.
func _box_yaw(parent: Node3D, box_name: String, size: Vector3, pos: Vector3, yaw: float, material: Material) -> StaticBody3D:
	var body := _collider(parent, box_name, size, pos)
	body.rotation.y = yaw
	if material:
		_bbox("props", size, pos, material, yaw)
	return body


func _player_walls() -> Node3D:
	var walls := level.get_node_or_null("PlayerWalls") as Node3D
	if walls == null:
		walls = Node3D.new()
		walls.name = "PlayerWalls"
		level.add_child(walls)
	return walls


func _player_wall(parent: Node3D, wall_name: String, a: Vector3, b: Vector3, height: float) -> void:
	var length := a.distance_to(b)
	if length < 0.2:
		return
	var wall := StaticBody3D.new()
	wall.name = wall_name
	wall.collision_layer = 16
	wall.collision_mask = 0
	parent.add_child(wall)
	wall.position = (a + b) * 0.5 + Vector3(0, height * 0.5 - 1.0, 0)
	var dir := (b - a).normalized()
	wall.rotation.y = atan2(-dir.z, dir.x)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = Vector3(length, height, 0.4)
	shape.shape = box
	wall.add_child(shape)


## Invisible upright cylinder collider for round props.
func _post(parent: Node3D, post_name: String, radius: float, height: float, base: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = post_name
	body.position = base + Vector3(0, height * 0.5, 0)
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	shape.shape = cyl
	body.add_child(shape)
	return body


func _collider(parent: Node3D, collider_name: String, size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = collider_name
	body.position = pos
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	return body


func _own(node: Node) -> void:
	for child in node.get_children():
		child.owner = level
		if child.scene_file_path == "":
			_own(child)
