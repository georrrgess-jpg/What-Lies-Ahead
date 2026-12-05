extends SceneTree
## Generator for World 17 "Clockwork Tower" / level "The Gearworks".
##
## Rebuilds scenes/levels/gearworks.tscn: the inside of a giant carnival clock
## tower at night, on three levels.
##
##   - The works floor (y 0): the Great Wheel, a gear floor 11 m across that
##     turns round the station at its hub; two smaller counter-turning gear
##     floors in the north-west and south-east corners; half-sunk gear walls,
##     counterweights and the bridge piers for cover; the arcade under the
##     gallery all the way round.
##   - The escapement gallery (y 5): a catwalk round all four walls, reached by
##     the west and east ramps, and the two pendulum bridges that cross the
##     room from wall to wall. A great pendulum swings across the middle of
##     each bridge, where the railing is open: it hurts and throws whoever it
##     catches, off the bridge if they stand in the gap.
##   - The dial balcony (y 10): in front of the great clock face (the window
##     on the north wall, lit by the moon behind it), up stairs from the north
##     gallery at both ends.
##
## Six entrances (four on the works floor, two on the gallery) and eight
## cuckoo hatches in the walls (ClockHatch: the Cuckoos burst out of them).
## The great bell hangs under the roof (ClockChime rings it; the wave twist
## "midnight_chime" runs the gears backward). Works overhead turn slowly.
##
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/build_gearworks.gd
##
## Run it with a renderer (not --headless): the headless renderer keeps no
## MultiMesh instance data, so the batched rail posts would save empty.
##
## NOTE: running this overwrites hand edits made to gearworks.tscn.
##
## Layout (metres, top view; -Z = north): the room is x, z -32..32, walls to
## y 36. Gallery inner edge at +-27 (deck top y 5). Bridges at z +-14, x
## -27..27, 3.6 wide. Ramps: west x -27..-23 from z 10 (floor) to z -6 (deck),
## landing z -10..-6; east mirrored. Balcony x -10..10, z -32..-24, y 10;
## stairs z -27..-24 from x +-22 (deck) to +-10. Station at the origin on the
## Great Wheel (r 11); portal at (0, 0, 24).

const OUT_PATH := "res://scenes/levels/gearworks.tscn"
const TEXTURES := "res://art/textures/"
const SHADERS := "res://art/shaders/"

const HALL := 32.0
const WALL_H := 36.0
const GAL_Y := 5.0
const GAL_IN := 27.0
const DECK_T := 0.6
const BAL_Y := 10.0
const BRIDGE_Z := 14.0
const BRIDGE_W := 3.6
const STATION := Vector3(0.0, 0.0, 0.0)
const PORTAL := Vector3(0.0, 0.0, 24.0)
const WHEEL_R := 11.0
const CORNER_GEARS := [Vector3(-17.0, 0.0, -21.0), Vector3(17.0, 0.0, 21.0)]
const CORNER_R := 5.0
const PIVOT_Y := 30.0
const PENDULUM_L := 23.5
const RAIL_H := 1.15
const DIAL_C := Vector3(0.0, 18.0, -HALL)
const DIAL_R := 12.0
const MOON_DIR := Vector3(0.0, 0.42, -0.9)          # toward the moon, behind the clock face
## Entrances: [name, door centre on the wall at its floor, outward direction].
const ENTRANCES := [
	["WestDoor", Vector3(-HALL, 0.0, 18.0), Vector3(-1, 0, 0)],
	["EastDoor", Vector3(HALL, 0.0, -18.0), Vector3(1, 0, 0)],
	["NorthDoor", Vector3(16.0, 0.0, -HALL), Vector3(0, 0, -1)],
	["SouthDoor", Vector3(-16.0, 0.0, HALL), Vector3(0, 0, 1)],
	["GalleryWest", Vector3(-HALL, GAL_Y, -20.0), Vector3(-1, 0, 0)],
	["GalleryEast", Vector3(HALL, GAL_Y, 20.0), Vector3(1, 0, 0)],
]
## Cuckoo hatches: [floor point at the wall, direction into the room].
const HATCHES := [
	[Vector3(-HALL, 0.0, -2.0), Vector3(1, 0, 0)],
	[Vector3(HALL, 0.0, 2.0), Vector3(-1, 0, 0)],
	[Vector3(-22.0, 0.0, -HALL), Vector3(0, 0, 1)],
	[Vector3(22.0, 0.0, HALL), Vector3(0, 0, -1)],
	[Vector3(-HALL, GAL_Y, 8.0), Vector3(1, 0, 0)],
	[Vector3(HALL, GAL_Y, -8.0), Vector3(-1, 0, 0)],
	[Vector3(0.0, GAL_Y, -HALL), Vector3(0, 0, 1)],
	[Vector3(0.0, GAL_Y, HALL), Vector3(0, 0, -1)],
]
const DOOR_W := 4.4
const DOOR_H := 4.0
const CORRIDOR := 7.0

var level: Node3D
var geo: Node3D          # collidable geometry (navmesh source)
var dressing: Node3D     # non-colliding scenery
var _materials := {}
var _boxes := {}
var _late_scripts: Array = []
var _light_count := 0
var _batch := {}         # Mesh -> Array[Transform3D] (flushed to MultiMeshes)


func _initialize() -> void:
	level = Node3D.new()
	level.name = "Gearworks"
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

	_build_shell()
	_build_clock_face()
	_build_gallery()
	_build_ramps()
	_build_bridges()
	_build_balcony()
	_build_entrances()
	_build_station()
	_build_gear_floors()
	_build_cover()
	_build_hatches()
	_build_works_overhead()
	_build_lights()
	_build_exit()
	_build_markers()
	_flush_batch()
	var chime := Node3D.new()
	chime.name = "Chime"
	level.add_child(chime)
	_late(chime, "res://scripts/props/clock_chime.gd", {})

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
	print("build_gearworks: saved %s (error %d), %d omni lights" % [OUT_PATH, err, _light_count])
	level.free()
	quit(0 if err == OK else 1)


# ---------------------------------------------------------------------------
# Environment: moonlight through the clock face, amber lanterns inside
# ---------------------------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load(SHADERS + "mall_night_sky.gdshader")
	sky_mat.set_shader_parameter("moon_dir", MOON_DIR.normalized())
	sky_mat.set_shader_parameter("moon_size", 0.06)
	sky_mat.set_shader_parameter("zenith", Color(0.02, 0.05, 0.1))
	sky_mat.set_shader_parameter("horizon", Color(0.08, 0.2, 0.26))
	sky_mat.set_shader_parameter("haze", Color(0.2, 0.36, 0.4))
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.56, 0.6)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.2
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.22, 0.27, 0.3)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	level.add_child(we)

	# Moonlight through the clock face: the only shadowed light, so the dial's
	# spokes and the works lay long shadows across the floor.
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.transform = Transform3D(Basis.looking_at(-MOON_DIR.normalized(), Vector3.UP), Vector3(0, 40, 0))
	sun.light_color = Color(0.66, 0.84, 1.0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 110.0
	sun.shadow_opacity = 0.85
	level.add_child(sun)


# ---------------------------------------------------------------------------
# The tower shell: floor, walls with their doorways, the roof
# ---------------------------------------------------------------------------

func _build_shell() -> void:
	var shell := Node3D.new()
	shell.name = "Shell"
	geo.add_child(shell)
	var plate := _textured("plate", "clock_plate", 0.125, 0.55)
	plate.metallic = 0.35
	_box(shell, "Floor", Vector3(HALL * 2 + 2, 1.0, HALL * 2 + 2), Vector3(0, -0.5, 0), plate)
	var brick := _textured("brick", "clock_brick", 0.09, 0.85)
	# Doorways cut into each wall: [along, y0, y1, width].
	var holes := {"W": [], "E": [], "N": [], "S": []}
	for e in ENTRANCES:
		var c: Vector3 = e[1]
		var o: Vector3 = e[2]
		var along := c.z if absf(o.x) > 0.5 else c.x
		var key := ("W" if o.x < 0 else "E") if absf(o.x) > 0.5 else ("N" if o.z < 0 else "S")
		holes[key].append([along, c.y, c.y + DOOR_H, DOOR_W])
	# The clock face: a square opening the dial and its corner plates fill.
	holes["N"].append([0.0, DIAL_C.y - DIAL_R, DIAL_C.y + DIAL_R, DIAL_R * 2.0])
	_wall(shell, "WestWall", true, -HALL, -1.0, holes["W"], brick)
	_wall(shell, "EastWall", true, HALL, 1.0, holes["E"], brick)
	_wall(shell, "NorthWall", false, -HALL, -1.0, holes["N"], brick)
	_wall(shell, "SouthWall", false, HALL, 1.0, holes["S"], brick)
	var roof := _mat("roof", Color(0.12, 0.1, 0.12), 0.9)
	_visual_box(dressing, "Roof", Vector3(HALL * 2 + 4, 1.0, HALL * 2 + 4), Vector3(0, WALL_H + 0.5, 0), roof)
	# Brass string courses round the walls at the deck and balcony heights,
	# and dark timber posts in the corners.
	var brass := _brass()
	var iron := _iron()
	for y: float in [BAL_Y + 0.6, 26.0]:
		for s: float in [-1.0, 1.0]:
			_visual_box(dressing, "CourseX%d_%d" % [int(y), int(s)], Vector3(0.3, 0.35, HALL * 2), Vector3(s * (HALL - 0.15), y, 0), brass)
			if y > DIAL_C.y - DIAL_R and y < DIAL_C.y + DIAL_R and s < 0.0:
				for side: float in [-1.0, 1.0]:
					_visual_box(dressing, "CourseZ%d_N%d" % [int(y), int(side)], Vector3(HALL - DIAL_R - 0.5, 0.35, 0.3),
						Vector3(side * (DIAL_R + 0.5 + (HALL - DIAL_R - 0.5) * 0.5), y, -(HALL - 0.15)), brass)
			else:
				_visual_box(dressing, "CourseZ%d_%d" % [int(y), int(s)], Vector3(HALL * 2, 0.35, 0.3), Vector3(0, y, s * (HALL - 0.15)), brass)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_visual_box(dressing, "CornerPost%d%d" % [int(sx), int(sz)], Vector3(1.4, WALL_H, 1.4), Vector3(sx * (HALL - 0.7), WALL_H * 0.5, sz * (HALL - 0.7)), iron)


## One wall: a slab `plane` along the X (x_wall) or Z axis, thickness 1 on
## its outer side, cut into strips round each doorway [along, y0, y1, width].
func _wall(parent: Node3D, wall_name: String, x_wall: bool, plane: float, outward: float, holes: Array, material: Material) -> void:
	holes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var lo := -HALL - 1.0
	var k := 0
	var pieces: Array = []      # [a0, a1, y0, y1]
	for h: Array in holes:
		var a0: float = h[0] - h[3] * 0.5
		var a1: float = h[0] + h[3] * 0.5
		if a0 > lo:
			pieces.append([lo, a0, 0.0, WALL_H])
		if h[1] > 0.0:
			pieces.append([a0, a1, 0.0, h[1]])
		pieces.append([a0, a1, h[2], WALL_H])
		lo = a1
	pieces.append([lo, HALL + 1.0, 0.0, WALL_H])
	for p: Array in pieces:
		var length: float = p[1] - p[0]
		var height: float = p[3] - p[2]
		if length < 0.05 or height < 0.05:
			continue
		var mid: float = (p[0] + p[1]) * 0.5
		var y: float = (p[2] + p[3]) * 0.5
		var pos := Vector3(plane + outward * 0.5, y, mid) if x_wall else Vector3(mid, y, plane + outward * 0.5)
		var size := Vector3(1.0, height, length) if x_wall else Vector3(length, height, 1.0)
		_box(parent, "%s%d" % [wall_name, k], size, pos, material)
		k += 1


# ---------------------------------------------------------------------------
# The great clock face on the north wall
# ---------------------------------------------------------------------------

func _build_clock_face() -> void:
	var face := Node3D.new()
	face.name = "ClockFace"
	dressing.add_child(face)
	var dial_mat := StandardMaterial3D.new()
	dial_mat.resource_name = "dial"
	dial_mat.albedo_texture = load(TEXTURES + "clock_dial.png")
	dial_mat.emission_enabled = true
	dial_mat.emission_texture = dial_mat.albedo_texture
	dial_mat.emission = Color(0.75, 0.88, 1.0)
	dial_mat.emission_energy_multiplier = 0.6
	dial_mat.roughness = 0.2
	dial_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var dial := MeshInstance3D.new()
	dial.name = "Dial"
	dial.mesh = _disc_mesh(DIAL_R, 64)
	dial.material_override = dial_mat
	dial.position = DIAL_C + Vector3(0, 0, -0.35)
	dial.rotation.x = PI * 0.5
	# The moon shines through the glass.
	dial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.add_child(dial)
	# The glass stops anyone stepping into the face from the balcony or deck.
	_collider(geo, "DialGlass", Vector3(DIAL_R * 2.0, DIAL_R * 2.0, 0.3), DIAL_C + Vector3(0, 0, -0.35))
	# Corner plates fill the square opening round the round dial.
	var spandrel := MeshInstance3D.new()
	spandrel.name = "Spandrels"
	spandrel.mesh = _spandrel_mesh(DIAL_R, 48)
	spandrel.material_override = _iron()
	spandrel.position = DIAL_C + Vector3(0, 0, -0.1)
	face.add_child(spandrel)
	# Bezel ring, hands and the hub, all brass; the hands keep (fast) time.
	var bezel := MeshInstance3D.new()
	bezel.name = "Bezel"
	var torus := TorusMesh.new()
	torus.inner_radius = DIAL_R - 0.35
	torus.outer_radius = DIAL_R + 0.45
	torus.rings = 64
	torus.ring_segments = 10
	torus.material = _brass()
	bezel.mesh = torus
	bezel.position = DIAL_C + Vector3(0, 0, 0.05)
	bezel.rotation.x = PI * 0.5
	face.add_child(bezel)
	for hand in [["HourHand", 6.2, 0.9, 1.0, 120.0], ["MinuteHand", 9.6, 0.55, 12.0, 20.0]]:
		var pivot := Node3D.new()
		pivot.name = hand[0]
		pivot.position = DIAL_C + Vector3(0, 0, 0.25 + (0.1 if hand[0] == "MinuteHand" else 0.0))
		face.add_child(pivot)
		var blade := MeshInstance3D.new()
		blade.name = "Blade"
		blade.mesh = _hand_mesh(hand[1], hand[2])
		blade.material_override = _mat("hand", Color(0.12, 0.09, 0.07), 0.4)
		pivot.add_child(blade)
		_late(pivot, "res://scripts/props/clock_spinner.gd", {"axis": Vector3.BACK, "degrees_per_second": -float(hand[3]), "start_degrees": float(hand[4])})
	var hub := MeshInstance3D.new()
	hub.name = "Hub"
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.9
	hub_mesh.bottom_radius = 0.9
	hub_mesh.height = 0.8
	hub_mesh.material = _brass()
	hub.mesh = hub_mesh
	hub.position = DIAL_C + Vector3(0, 0, 0.4)
	hub.rotation.x = PI * 0.5
	face.add_child(hub)


## A tapered clock hand pointing along +Y from the hub, in the XY plane.
func _hand_mesh(length: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector3(-width * 0.5, -1.2, 0), Vector3(width * 0.5, -1.2, 0), Vector3(width * 0.35, length * 0.8, 0),
		Vector3(width * 0.9, length * 0.82, 0), Vector3(0, length, 0), Vector3(-width * 0.9, length * 0.82, 0), Vector3(-width * 0.35, length * 0.8, 0)]
	for i in range(1, pts.size() - 1):
		for p in [pts[0], pts[i + 1], pts[i]]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(p)
	return st.commit()


## The four corner plates of a square (side 2r) round a disc of radius r, in
## the XY plane facing +Z.
func _spandrel_mesh(radius: float, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var c0 := Vector3(cos(a0), sin(a0), 0) * radius
		var c1 := Vector3(cos(a1), sin(a1), 0) * radius
		var s0 := _square_point(a0, radius)
		var s1 := _square_point(a1, radius)
		for p in [c0, s1, s0, c0, c1, s1]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(p)
	return st.commit()


## Where the ray at angle `a` from the centre meets the square of half-side r.
func _square_point(a: float, r: float) -> Vector3:
	var d := Vector2(cos(a), sin(a))
	var k := r / maxf(absf(d.x), absf(d.y))
	return Vector3(d.x * k, d.y * k, 0)


# ---------------------------------------------------------------------------
# The escapement gallery: a catwalk round the walls at y 5
# ---------------------------------------------------------------------------

func _build_gallery() -> void:
	var gal := Node3D.new()
	gal.name = "Gallery"
	geo.add_child(gal)
	var plate := _textured("plate", "clock_plate", 0.125, 0.55)
	var w := HALL - GAL_IN
	var y := GAL_Y - DECK_T * 0.5
	_box(gal, "DeckNorth", Vector3(HALL * 2, DECK_T, w), Vector3(0, y, -(GAL_IN + w * 0.5)), plate)
	_box(gal, "DeckSouth", Vector3(HALL * 2, DECK_T, w), Vector3(0, y, GAL_IN + w * 0.5), plate)
	_box(gal, "DeckWest", Vector3(w, DECK_T, GAL_IN * 2), Vector3(-(GAL_IN + w * 0.5), y, 0), plate)
	_box(gal, "DeckEast", Vector3(w, DECK_T, GAL_IN * 2), Vector3(GAL_IN + w * 0.5, y, 0), plate)
	# A brass edge trim along the inner edge, and iron columns under it.
	var brass := _brass()
	for s: float in [-1.0, 1.0]:
		_visual_box(dressing, "TrimX%d" % int(s), Vector3(GAL_IN * 2 + 0.3, 0.25, 0.3), Vector3(0, GAL_Y - 0.12, s * (GAL_IN + 0.05)), brass)
		_visual_box(dressing, "TrimZ%d" % int(s), Vector3(0.3, 0.25, GAL_IN * 2 + 0.3), Vector3(s * (GAL_IN + 0.05), GAL_Y - 0.12, 0), brass)
	var col_mesh := _cylinder_mesh(0.32, GAL_Y - DECK_T, 10, _iron())
	var k := 0
	for t: float in [-24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0]:
		for p: Vector3 in [Vector3(-GAL_IN - 0.5, 0, t), Vector3(GAL_IN + 0.5, 0, t), Vector3(t, 0, -GAL_IN - 0.5), Vector3(t, 0, GAL_IN + 0.5)]:
			_post(gal, "Column%02d" % k, 0.32, GAL_Y - DECK_T, p)
			_batch_add(col_mesh, Transform3D(Basis(), p + Vector3(0, (GAL_Y - DECK_T) * 0.5, 0)))
			k += 1
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * (GAL_IN + 0.5), 0, sz * (GAL_IN + 0.5))
			_post(gal, "Column%02d" % k, 0.32, GAL_Y - DECK_T, p)
			_batch_add(col_mesh, Transform3D(Basis(), p + Vector3(0, (GAL_Y - DECK_T) * 0.5, 0)))
			k += 1
	# The railing along the inner edge, open where ramps, bridges and stairs join.
	var bw := BRIDGE_W * 0.5
	var openings_w := [[-BRIDGE_Z - bw, -BRIDGE_Z + bw], [-10.0, -6.0], [BRIDGE_Z - bw, BRIDGE_Z + bw]]
	var openings_e := [[-BRIDGE_Z - bw, -BRIDGE_Z + bw], [6.0, 10.0], [BRIDGE_Z - bw, BRIDGE_Z + bw]]
	var openings_n := [[-24.0, -21.0], [21.0, 24.0]]
	_rail_run(gal, "RailWest", Vector3(-GAL_IN, GAL_Y, -GAL_IN), Vector3(-GAL_IN, GAL_Y, GAL_IN), openings_w)
	_rail_run(gal, "RailEast", Vector3(GAL_IN, GAL_Y, -GAL_IN), Vector3(GAL_IN, GAL_Y, GAL_IN), openings_e)
	_rail_run(gal, "RailNorth", Vector3(-GAL_IN, GAL_Y, -GAL_IN), Vector3(GAL_IN, GAL_Y, -GAL_IN), openings_n)
	_rail_run(gal, "RailSouth", Vector3(-GAL_IN, GAL_Y, GAL_IN), Vector3(GAL_IN, GAL_Y, GAL_IN), [])


## A railing from `a` to `b` (deck level), skipping the `openings`
## ([from, to] along the run's main axis). Collides as drawn: a box the
## height of the top rail along each drawn stretch.
func _rail_run(parent: Node3D, run_name: String, a: Vector3, b: Vector3, openings: Array) -> void:
	var x_run := absf(b.x - a.x) > absf(b.z - a.z)
	var t0 := a.x if x_run else a.z
	var t1 := b.x if x_run else b.z
	var pieces: Array = []
	var lo := t0
	var sorted := openings.duplicate()
	sorted.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for o: Array in sorted:
		if o[0] > lo:
			pieces.append([lo, o[0]])
		lo = maxf(lo, o[1])
	if t1 > lo:
		pieces.append([lo, t1])
	var k := 0
	for p: Array in pieces:
		var pa := Vector3(p[0], a.y, a.z) if x_run else Vector3(a.x, a.y, p[0])
		var pb := Vector3(p[1], a.y, a.z) if x_run else Vector3(a.x, a.y, p[1])
		_railing(parent, "%s%d" % [run_name, k], pa, pb)
		k += 1


## One straight railing between deck points a and b (they may differ in height:
## a stair rail): brass posts every ~2 m, a top rail and a mid rail.
func _railing(parent: Node3D, rail_name: String, a: Vector3, b: Vector3) -> void:
	var length := a.distance_to(b)
	if length < 0.3:
		return
	var brass := _brass()
	var post := _box_mesh(Vector3(0.12, RAIL_H, 0.12), brass)
	var steps := maxi(1, int(ceil(length / 2.0)))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		_batch_add(post, Transform3D(Basis(), p + Vector3(0, RAIL_H * 0.5, 0)))
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var yaw := atan2(-flat.z, flat.x)
	var pitch := atan2(b.y - a.y, flat.length())
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch)
	var mid := (a + b) * 0.5
	for h: float in [RAIL_H, RAIL_H * 0.5]:
		var rail := _box_mesh(Vector3(length, 0.09 if h == RAIL_H else 0.06, 0.09 if h == RAIL_H else 0.06), brass)
		_batch_add(rail, Transform3D(basis, mid + Vector3(0, h, 0)))
	var body := StaticBody3D.new()
	body.name = rail_name
	body.transform = Transform3D(basis, mid + Vector3(0, RAIL_H * 0.5, 0))
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = Vector3(length, RAIL_H, 0.14)
	shape.shape = box
	body.add_child(shape)


# ---------------------------------------------------------------------------
# Ramps up to the gallery, and the stairs up to the dial balcony
# ---------------------------------------------------------------------------

func _build_ramps() -> void:
	var ramps := Node3D.new()
	ramps.name = "Ramps"
	geo.add_child(ramps)
	var plate := _textured("plate", "clock_plate", 0.125, 0.55)
	for s: float in [-1.0, 1.0]:
		var side := "West" if s < 0 else "East"
		var x0 := s * (GAL_IN - 2.0)           # ramp centre line
		var foot := Vector3(x0, 0.0, -s * 10.0)  # west: z 10 (floor) -> z -6 (deck)
		var top := Vector3(x0, GAL_Y, s * 6.0)
		_ramp(ramps, "Ramp" + side, top, foot, 4.0, plate)
		# The landing at deck height, joining the gallery.
		var land_z := s * 8.0
		_box(ramps, "Landing" + side, Vector3(4.0, DECK_T, 4.0), Vector3(x0, GAL_Y - DECK_T * 0.5, land_z), plate)
		# Railing on the open side of the ramp and round the landing.
		var inner := x0 + s * -2.0
		# A round newel post caps the rail's foot, so walkers turning round it
		# slide off instead of catching on the rail's end.
		var newel_at := Vector3(inner, 0.0, foot.z)
		_post(ramps, "Newel" + side, 0.32, RAIL_H + 0.25, newel_at)
		var newel := MeshInstance3D.new()
		newel.name = "NewelPost" + side
		newel.mesh = _cylinder_mesh(0.32, RAIL_H + 0.25, 12, _brass())
		newel.position = newel_at + Vector3(0, (RAIL_H + 0.25) * 0.5, 0)
		ramps.add_child(newel)
		_railing(ramps, "RampRail" + side, newel_at + Vector3(0, 0.0, s * 0.3), Vector3(inner, GAL_Y, top.z))
		_railing(ramps, "LandRail" + side, Vector3(inner, GAL_Y, top.z), Vector3(inner, GAL_Y, land_z + s * 2.0))
		_railing(ramps, "LandEnd" + side, Vector3(inner, GAL_Y, land_z + s * 2.0), Vector3(s * GAL_IN, GAL_Y, land_z + s * 2.0))


## A solid wedge ramp from `top` down to `bottom` (centre line points), `width`
## wide, drawn and colliding as the same prism.
func _ramp(parent: Node3D, ramp_name: String, top: Vector3, bottom: Vector3, width: float, material: Material) -> void:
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
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tl := pts[0]
	var fl := pts[1]
	var bl := pts[2]
	var tr := pts[3]
	var fr := pts[4]
	var br := pts[5]
	for quad in [[tl, tr, br, bl], [tl, fl, fr, tr], [fl, bl, br, fr]]:
		_quad(st, quad[0], quad[1], quad[2], quad[3])
	for tri in [[tl, bl, fl], [tr, fr, br]]:
		st.add_vertex(tri[0])
		st.add_vertex(tri[1])
		st.add_vertex(tri[2])
		st.add_vertex(tri[0])
		st.add_vertex(tri[2])
		st.add_vertex(tri[1])
	st.generate_normals()
	mi.mesh = st.commit()
	mi.material_override = material
	body.add_child(mi)


## Two-sided quad (a, b, c, d in order round the edge).
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p in [a, b, c, a, c, d, a, c, b, a, d, c]:
		st.add_vertex(p)


# ---------------------------------------------------------------------------
# Pendulum bridges
# ---------------------------------------------------------------------------

func _build_bridges() -> void:
	var bridges := Node3D.new()
	bridges.name = "Bridges"
	geo.add_child(bridges)
	var plate := _textured("plate", "clock_plate", 0.125, 0.55)
	var iron := _iron()
	var brass := _brass()
	for sz: float in [-1.0, 1.0]:
		var z := sz * BRIDGE_Z
		var tag := "North" if sz < 0 else "South"
		_box(bridges, "Bridge" + tag, Vector3(GAL_IN * 2, DECK_T, BRIDGE_W), Vector3(0, GAL_Y - DECK_T * 0.5, z), plate)
		# Iron girders under the deck and two piers.
		for s: float in [-1.0, 1.0]:
			_visual_box(dressing, "Girder%s%d" % [tag, int(s)], Vector3(GAL_IN * 2, 0.7, 0.3), Vector3(0, GAL_Y - DECK_T - 0.35, z + s * (BRIDGE_W * 0.5 - 0.2)), iron)
			var pier := Vector3(s * 13.0, 0, z)
			_post(bridges, "Pier%s%d" % [tag, int(s)], 0.9, GAL_Y - DECK_T, pier)
			var pm := MeshInstance3D.new()
			pm.name = "PierMesh%s%d" % [tag, int(s)]
			pm.mesh = _cylinder_mesh(0.9, GAL_Y - DECK_T, 16, iron)
			pm.position = pier + Vector3(0, (GAL_Y - DECK_T) * 0.5, 0)
			dressing.add_child(pm)
			var cap := MeshInstance3D.new()
			cap.name = "PierCap%s%d" % [tag, int(s)]
			cap.mesh = _cylinder_mesh(1.1, 0.35, 16, brass)
			cap.position = pier + Vector3(0, 0.18, 0)
			dressing.add_child(cap)
		# Railings both sides, open across the pendulum's path in the middle.
		for s: float in [-1.0, 1.0]:
			var rz := z + s * BRIDGE_W * 0.5
			_rail_run(bridges, "BridgeRail%s%d" % [tag, int(s)], Vector3(-GAL_IN, GAL_Y, rz), Vector3(GAL_IN, GAL_Y, rz), [[-1.8, 1.8]])
		# The warning strip across the deck where the bob passes.
		var strip_mat := StandardMaterial3D.new()
		strip_mat.resource_name = "warning%s" % tag
		strip_mat.albedo_color = Color(0.9, 0.45, 0.1)
		strip_mat.emission_enabled = true
		strip_mat.emission = Color(1.0, 0.45, 0.12)
		strip_mat.emission_energy_multiplier = 0.6
		var strip := MeshInstance3D.new()
		strip.name = "Warning" + tag
		var sm := BoxMesh.new()
		sm.size = Vector3(3.2, 0.04, BRIDGE_W - 0.2)
		strip.mesh = sm
		strip.material_override = strip_mat
		strip.position = Vector3(0, GAL_Y + 0.02, z)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dressing.add_child(strip)
		# Hazard chevrons painted at the gap's edges.
		for s: float in [-1.0, 1.0]:
			for side: float in [-1.0, 1.0]:
				_visual_box(dressing, "Chevron%s%d%d" % [tag, int(s), int(side)], Vector3(0.5, 0.03, 0.5),
					Vector3(side * 2.1, GAL_Y + 0.02, z + s * (BRIDGE_W * 0.5 - 0.35)), _mat("chevron", Color(0.95, 0.75, 0.15), 0.5, Color(1.0, 0.7, 0.1), 0.6))
		# The pendulum: pivot on a beam under the roof.
		_visual_box(dressing, "PivotBeam" + tag, Vector3(HALL * 2, 1.4, 1.4), Vector3(0, PIVOT_Y + 0.7, z), iron)
		var pendulum := Node3D.new()
		pendulum.name = "Pendulum" + tag
		pendulum.position = Vector3(0, PIVOT_Y, z)
		dressing.add_child(pendulum)
		var rod := MeshInstance3D.new()
		rod.name = "Rod"
		rod.mesh = _box_mesh(Vector3(0.35, PENDULUM_L, 0.2), brass)
		rod.position = Vector3(0, -PENDULUM_L * 0.5, 0)
		pendulum.add_child(rod)
		var bob := MeshInstance3D.new()
		bob.name = "Bob"
		var bm := CylinderMesh.new()
		bm.top_radius = 1.3
		bm.bottom_radius = 1.3
		bm.height = 0.7
		bm.radial_segments = 32
		bm.material = brass
		bob.mesh = bm
		bob.position = Vector3(0, -PENDULUM_L, 0)
		bob.rotation.z = PI * 0.5
		pendulum.add_child(bob)
		var boss := MeshInstance3D.new()
		boss.name = "BobGlow"
		var gm := CylinderMesh.new()
		gm.top_radius = 0.55
		gm.bottom_radius = 0.55
		gm.height = 0.8
		gm.radial_segments = 20
		gm.material = _mat("bobglow", Color(1.0, 0.5, 0.15), 0.3, Color(1.0, 0.45, 0.1), 2.2)
		boss.mesh = gm
		boss.position = Vector3(0, -PENDULUM_L, 0)
		boss.rotation.z = PI * 0.5
		pendulum.add_child(boss)
		_late(pendulum, "res://scripts/props/clock_pendulum.gd", {"length": PENDULUM_L, "phase": 0.0 if sz < 0 else 0.5,
			"warning": NodePath("../Warning" + tag)})


# ---------------------------------------------------------------------------
# The dial balcony and its stairs
# ---------------------------------------------------------------------------

func _build_balcony() -> void:
	var bal := Node3D.new()
	bal.name = "Balcony"
	geo.add_child(bal)
	var plate := _textured("plate", "clock_plate", 0.125, 0.55)
	var z0 := -HALL
	var z1 := -24.0
	_box(bal, "BalconyDeck", Vector3(20.0, DECK_T, z1 - z0), Vector3(0, BAL_Y - DECK_T * 0.5, (z0 + z1) * 0.5), plate)
	_visual_box(dressing, "BalconyTrim", Vector3(20.3, 0.3, 0.3), Vector3(0, BAL_Y - 0.15, z1 + 0.05), _brass())
	# Brackets under the balcony, down to the gallery deck.
	for x: float in [-9.0, -3.0, 3.0, 9.0]:
		_post(bal, "Strut%d" % int(x), 0.25, BAL_Y - GAL_Y - DECK_T, Vector3(x, GAL_Y, -HALL + 1.0))
		var sm := MeshInstance3D.new()
		sm.name = "StrutMesh%d" % int(x)
		sm.mesh = _cylinder_mesh(0.25, BAL_Y - GAL_Y - DECK_T, 8, _iron())
		sm.position = Vector3(x, GAL_Y + (BAL_Y - GAL_Y - DECK_T) * 0.5, -HALL + 1.0)
		dressing.add_child(sm)
	_railing(bal, "BalconyFront", Vector3(-10.0, BAL_Y, z1), Vector3(10.0, BAL_Y, z1))
	for s: float in [-1.0, 1.0]:
		var side := "West" if s < 0 else "East"
		_railing(bal, "BalconySide" + side, Vector3(s * 10.0, BAL_Y, z0), Vector3(s * 10.0, BAL_Y, -27.0))
		# The stair: a flat foot at deck height, then the climb to the balcony.
		var foot := Vector3(s * 23.0, GAL_Y, -25.5)
		_box(bal, "StairFoot" + side, Vector3(3.0, DECK_T, 3.0), Vector3(s * 22.5, GAL_Y - DECK_T * 0.5, -25.5), plate)
		_ramp(bal, "Stair" + side, Vector3(s * 10.0, BAL_Y, -25.5), Vector3(s * 21.0, GAL_Y, -25.5), 3.0, plate)
		_railing(bal, "StairOuter" + side, Vector3(s * 24.0, GAL_Y, z1), Vector3(s * 21.0, GAL_Y, z1))
		_railing(bal, "StairRailS" + side, Vector3(s * 21.0, GAL_Y, z1), Vector3(s * 10.0, BAL_Y, z1))
		_railing(bal, "StairRailN" + side, Vector3(s * 21.0, GAL_Y, -GAL_IN), Vector3(s * 10.0, BAL_Y, -GAL_IN))
		_railing(bal, "StairEnd" + side, Vector3(s * 24.0, GAL_Y, -GAL_IN), Vector3(s * 24.0, GAL_Y, z1))
		_omni(dressing, "StairLamp" + side, foot + Vector3(0, 2.6, 0), Color(1.0, 0.72, 0.38), 0.9, 9.0)


# ---------------------------------------------------------------------------
# Entrances: doorways with short corridors behind them (spawns at the far end)
# ---------------------------------------------------------------------------

func _build_entrances() -> void:
	var ent := Node3D.new()
	ent.name = "Entrances"
	geo.add_child(ent)
	var plate := _textured("plate", "clock_plate", 0.125, 0.55)
	var brick := _textured("brick", "clock_brick", 0.09, 0.85)
	var brass := _brass()
	for e in ENTRANCES:
		var n: String = e[0]
		var door: Vector3 = e[1]
		var out: Vector3 = e[2]
		var side := Vector3(-out.z, 0, out.x)
		var centre := door + out * (1.0 + CORRIDOR * 0.5)
		var along_x := absf(out.x) > 0.5
		var size_floor := Vector3(CORRIDOR + 2.0, 1.0, DOOR_W + 2.0) if along_x else Vector3(DOOR_W + 2.0, 1.0, CORRIDOR + 2.0)
		_box(ent, n + "Floor", size_floor, centre + Vector3(0, -0.5, 0), plate)
		_box(ent, n + "Ceiling", size_floor, centre + Vector3(0, DOOR_H + 0.5, 0), brick)
		for s: float in [-1.0, 1.0]:
			var wsize := Vector3(CORRIDOR + 2.0, DOOR_H, 1.0) if along_x else Vector3(1.0, DOOR_H, CORRIDOR + 2.0)
			_box(ent, "%sSide%d" % [n, int(s)], wsize, centre + side * s * (DOOR_W * 0.5 + 0.5) + Vector3(0, DOOR_H * 0.5, 0), brick)
		var end_size := Vector3(1.0, DOOR_H, DOOR_W) if along_x else Vector3(DOOR_W, DOOR_H, 1.0)
		_box(ent, n + "End", end_size, door + out * (CORRIDOR + 1.5) + Vector3(0, DOOR_H * 0.5, 0), brick)
		# A brass door frame on the room side, with a gear over the lintel.
		for s: float in [-1.0, 1.0]:
			var fsize := Vector3(0.3, DOOR_H + 0.4, 0.3)
			_visual_box(dressing, "%sJamb%d" % [n, int(s)], fsize, door + side * s * (DOOR_W * 0.5 + 0.15) + Vector3(0, (DOOR_H + 0.4) * 0.5, 0) - out * 0.15, brass)
		var lintel := Vector3(DOOR_W + 0.6, 0.4, 0.3) if not along_x else Vector3(0.3, 0.4, DOOR_W + 0.6)
		_visual_box(dressing, n + "Lintel", lintel, door + Vector3(0, DOOR_H + 0.2, 0) - out * 0.15, brass)
		var gear := MeshInstance3D.new()
		gear.name = n + "Crest"
		gear.mesh = _gear_mesh(1.1, 0.9, 12, 0.2, 0.35, brass)
		gear.position = door + Vector3(0, DOOR_H + 1.3, 0) - out * 0.12
		gear.basis = Basis.looking_at(-out, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5)
		dressing.add_child(gear)
		_omni(dressing, n + "Lamp", door + out * 4.0 + Vector3(0, DOOR_H - 0.8, 0), Color(1.0, 0.5, 0.25), 0.7, 7.0)


# ---------------------------------------------------------------------------
# The station at the hub of the Great Wheel
# ---------------------------------------------------------------------------

func _build_station() -> void:
	var station: Node3D = (load("res://scenes/props/clock_station.tscn") as PackedScene).instantiate()
	station.name = "Station"
	geo.add_child(station)
	station.position = STATION + Vector3(0, 0.05, 0)


# ---------------------------------------------------------------------------
# Gear floors: the Great Wheel and the two corner gears
# ---------------------------------------------------------------------------

func _build_gear_floors() -> void:
	var gears := Node3D.new()
	gears.name = "GearFloors"
	geo.add_child(gears)
	_gear_floor(gears, "GreatWheel", STATION, WHEEL_R, 72, 4.0, true)
	var k := 0
	for c: Vector3 in CORNER_GEARS:
		_gear_floor(gears, "CornerGear%d" % k, c, CORNER_R, 30, -9.0, false)
		k += 1


## A turning gear floor: a toothed disc whose top sits 5 cm over the floor,
## colliding as a flat cylinder the size of its root circle.
func _gear_floor(parent: Node3D, gear_name: String, centre: Vector3, radius: float, teeth: int, rate: float, great: bool) -> void:
	var body := AnimatableBody3D.new()
	body.name = gear_name
	body.position = centre + Vector3(0, 0.05, 0)
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var cyl := CylinderShape3D.new()
	cyl.radius = radius - 0.35
	cyl.height = 0.3
	shape.shape = cyl
	shape.position.y = -0.15
	body.add_child(shape)
	var brass := _textured_local("gearbrass", "clock_plate", 0.18, 0.4, Color(1.0, 0.82, 0.5))
	brass.metallic = 0.75
	var disc := MeshInstance3D.new()
	disc.name = "Disc"
	disc.mesh = _gear_mesh(radius, radius - 0.6, teeth, 0.4, 0.0, brass)
	body.add_child(disc)
	# Dark iron rings and spokes inlaid in the top (they turn with it).
	var iron := _mat("inlay", Color(0.16, 0.15, 0.17), 0.45)
	var ring := MeshInstance3D.new()
	ring.name = "Inlay"
	ring.mesh = _ring_mesh(radius * 0.62, radius * 0.62 + 0.45, 64, iron)
	ring.position.y = 0.006
	body.add_child(ring)
	var spokes := 6 if great else 4
	for i in spokes:
		var sp := MeshInstance3D.new()
		sp.name = "Spoke%d" % i
		sp.mesh = _box_mesh(Vector3(radius * 0.62 - (3.2 if great else 0.9), 0.02, 0.5), iron)
		var a := TAU * i / spokes
		var r := (radius * 0.62 + (3.2 if great else 0.9)) * 0.5
		sp.position = Vector3(cos(a) * r, 0.006, sin(a) * r)
		sp.rotation.y = -a
		body.add_child(sp)
	var glow := MeshInstance3D.new()
	glow.name = "RimGlow"
	glow.mesh = _ring_mesh(radius - 0.75, radius - 0.6, 64, _mat("rimglow", Color(1.0, 0.6, 0.2), 0.4, Color(1.0, 0.55, 0.15), 1.4))
	glow.position.y = 0.008
	body.add_child(glow)
	# The dark pit round the teeth.
	var pit := MeshInstance3D.new()
	pit.name = gear_name + "Pit"
	pit.mesh = _ring_mesh(radius - 0.65, radius + 0.25, 64, _mat("pit", Color(0.03, 0.03, 0.04), 0.9))
	pit.position = centre + Vector3(0, 0.004, 0)
	dressing.add_child(pit)
	_late(body, "res://scripts/props/clock_gear_floor.gd", {"degrees_per_second": rate})


# ---------------------------------------------------------------------------
# Cover on the works floor: gear walls, counterweights, crates
# ---------------------------------------------------------------------------

func _build_cover() -> void:
	var cover := Node3D.new()
	cover.name = "Cover"
	geo.add_child(cover)
	var brass := _brass()
	var iron := _iron()
	# Half-sunk upright gears either side of the wheel (they turn; the collider
	# is the round silhouette they always show).
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * 16.0, 0.0, 0.0)
		var body := StaticBody3D.new()
		body.name = "GearWall%d" % int(s)
		body.position = c
		cover.add_child(body)
		var shape := CollisionShape3D.new()
		shape.name = "CollisionShape3D"
		# A 24-sided prism along X at the gear's root circle.
		var prism := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for k in 24:
			var a := TAU * k / 24.0
			for x: float in [-0.45, 0.45]:
				pts.append(Vector3(x, sin(a) * 3.75, cos(a) * 3.75))
		prism.points = pts
		shape.shape = prism
		body.add_child(shape)
		var spin := Node3D.new()
		spin.name = "GearWallSpin%d" % int(s)
		spin.position = c
		spin.rotation.z = PI * 0.5
		dressing.add_child(spin)
		var gm := MeshInstance3D.new()
		gm.name = "Gear"
		gm.mesh = _gear_mesh(4.1, 3.6, 20, 0.9, 0.7, iron if s < 0 else brass)
		gm.position.y = 0.45
		spin.add_child(gm)
		_late(spin, "res://scripts/props/clock_spinner.gd", {"axis": Vector3.UP, "degrees_per_second": 9.0 * s})
		var axle := MeshInstance3D.new()
		axle.name = "GearWallAxle%d" % int(s)
		axle.mesh = _cylinder_mesh(0.7, 1.6, 16, brass)
		axle.position = c
		axle.rotation.z = PI * 0.5
		dressing.add_child(axle)
	# Counterweights on their chains.
	var chain := _mat("chain", Color(0.22, 0.2, 0.2), 0.5)
	chain.metallic = 0.6
	for p: Vector3 in [Vector3(-8.0, 0, 20.0), Vector3(8.0, 0, -20.0), Vector3(-21.0, 0, 17.5), Vector3(21.0, 0, -17.5)]:
		var k := "%d_%d" % [int(p.x), int(p.z)]
		_post(cover, "Weight" + k, 1.1, 2.8, p)
		var wm := MeshInstance3D.new()
		wm.name = "WeightMesh" + k
		wm.mesh = _cylinder_mesh(1.1, 2.8, 20, iron)
		wm.position = p + Vector3(0, 1.4, 0)
		dressing.add_child(wm)
		for y: float in [0.5, 2.3]:
			var band := MeshInstance3D.new()
			band.name = "WeightBand%s_%d" % [k, int(y * 10)]
			band.mesh = _cylinder_mesh(1.16, 0.22, 20, brass)
			band.position = p + Vector3(0, y, 0)
			dressing.add_child(band)
		var cm := MeshInstance3D.new()
		cm.name = "Chain" + k
		cm.mesh = _box_mesh(Vector3(0.14, WALL_H - 2.8, 0.14), chain)
		cm.position = p + Vector3(0, 2.8 + (WALL_H - 2.8) * 0.5, 0)
		dressing.add_child(cm)
	# Tool chests: low cover in the corners of the floor.
	var wood := _mat("chest", Color(0.36, 0.2, 0.14), 0.75)
	for c in [[Vector3(-8.0, 0, -24.0), 0.0], [Vector3(8.0, 0, 12.0), 90.0], [Vector3(-12.0, 0, 9.0), 30.0], [Vector3(24.0, 0, 13.0), 0.0],
			[Vector3(-24.0, 0, -13.0), 90.0], [Vector3(6.0, 0, 26.0), 0.0]]:
		var p: Vector3 = c[0]
		var yaw := deg_to_rad(c[1])
		var size := Vector3(2.6, 1.3, 1.4)
		var b := _box(cover, "Chest%d_%d" % [int(p.x), int(p.z)], size, p + Vector3(0, size.y * 0.5, 0), wood)
		b.rotation.y = yaw
		var lid := MeshInstance3D.new()
		lid.name = "Lid"
		lid.mesh = _box_mesh(Vector3(2.7, 0.12, 1.5), brass)
		lid.position = Vector3(0, size.y * 0.5 + 0.02, 0)
		b.add_child(lid)


# ---------------------------------------------------------------------------
# Cuckoo hatches
# ---------------------------------------------------------------------------

func _build_hatches() -> void:
	var holder := Node3D.new()
	holder.name = "Hatches"
	level.add_child(holder)
	var wood := _mat("hatchwood", Color(0.42, 0.24, 0.14), 0.7)
	var cream := _mat("hatchcream", Color(0.92, 0.85, 0.7), 0.6)
	var roof := _mat("hatchroof", Color(0.25, 0.4, 0.36), 0.6)
	var dark := _mat("hatchdark", Color(0.03, 0.02, 0.02), 0.9)
	var k := 0
	for h in HATCHES:
		var wall_p: Vector3 = h[0]
		var into: Vector3 = h[1]
		var hatch := Node3D.new()
		hatch.name = "Hatch%d" % k
		hatch.position = wall_p + into * 0.9
		hatch.basis = Basis.looking_at(-into, Vector3.UP)
		holder.add_child(hatch)
		# The house front on the wall (local -Z is the wall, +Z the room).
		var back := -0.88
		_visual_child(hatch, "Hole", Vector3(1.5, 2.1, 0.05), Vector3(0, 1.05, back), dark)
		_visual_child(hatch, "FrameL", Vector3(0.2, 2.4, 0.18), Vector3(-0.85, 1.2, back + 0.05), wood)
		_visual_child(hatch, "FrameR", Vector3(0.2, 2.4, 0.18), Vector3(0.85, 1.2, back + 0.05), wood)
		_visual_child(hatch, "Sill", Vector3(1.9, 0.14, 0.3), Vector3(0, 0.07, back + 0.1), wood)
		for s: float in [-1.0, 1.0]:
			var r := MeshInstance3D.new()
			r.name = "Roof%d" % int(s)
			r.mesh = _box_mesh(Vector3(1.4, 0.16, 0.5), roof)
			r.position = Vector3(s * 0.55, 2.75, back + 0.2)
			r.rotation.z = -s * 0.6
			hatch.add_child(r)
		_visual_child(hatch, "Gable", Vector3(1.2, 0.6, 0.1), Vector3(0, 2.6, back + 0.04), cream)
		var dial := MeshInstance3D.new()
		dial.name = "Face"
		dial.mesh = _disc_mesh(0.24, 20)
		dial.material_override = _mat("hatchface", Color(0.95, 0.9, 0.75), 0.5, Color(1.0, 0.85, 0.5), 0.8)
		dial.position = Vector3(0, 2.62, back + 0.1)
		dial.rotation.x = PI * 0.5
		hatch.add_child(dial)
		for s: float in [-1.0, 1.0]:
			var hinge := Node3D.new()
			hinge.name = "DoorL" if s < 0 else "DoorR"
			hinge.position = Vector3(s * 0.74, 0.0, back + 0.08)
			hatch.add_child(hinge)
			var leaf := MeshInstance3D.new()
			leaf.name = "Leaf"
			leaf.mesh = _box_mesh(Vector3(0.72, 2.05, 0.07), cream)
			leaf.position = Vector3(-s * 0.37, 1.07, 0)
			hinge.add_child(leaf)
			var bird := MeshInstance3D.new()
			bird.name = "Paint"
			bird.mesh = _box_mesh(Vector3(0.36, 0.36, 0.08), roof)
			bird.position = Vector3(-s * 0.37, 1.45, 0.01)
			bird.rotation.z = PI * 0.25
			hinge.add_child(bird)
		_late(hatch, "res://scripts/props/clock_hatch.gd", {})
		k += 1


func _visual_child(parent: Node3D, child_name: String, size: Vector3, pos: Vector3, material: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = child_name
	mi.mesh = _box_mesh(size, material)
	mi.position = pos
	parent.add_child(mi)


# ---------------------------------------------------------------------------
# The works overhead: great gears under the roof, wall gears, the bell
# ---------------------------------------------------------------------------

func _build_works_overhead() -> void:
	var works := Node3D.new()
	works.name = "Works"
	dressing.add_child(works)
	var brass := _brass()
	var iron := _iron()
	var gears := [[Vector3(-14.0, 33.0, -2.0), 7.0, 36, 3.0, brass], [Vector3(-0.6, 32.0, -6.8), 7.0, 36, -3.0, iron],
		[Vector3(12.0, 33.5, 4.0), 6.0, 30, 3.5, brass], [Vector3(-6.0, 33.8, 18.0), 5.0, 24, -4.2, iron], [Vector3(18.0, 32.5, -16.0), 5.5, 26, -3.8, brass]]
	var k := 0
	for g in gears:
		var spin := Node3D.new()
		spin.name = "RoofGear%d" % k
		spin.position = g[0]
		works.add_child(spin)
		var gm := MeshInstance3D.new()
		gm.name = "Gear"
		gm.mesh = _gear_mesh(g[1], g[1] - 0.7, g[2], 0.8, 1.2, g[4])
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spin.add_child(gm)
		_late(spin, "res://scripts/props/clock_spinner.gd", {"axis": Vector3.UP, "degrees_per_second": g[3], "start_degrees": k * 7.0})
		var axle := MeshInstance3D.new()
		axle.name = "RoofAxle%d" % k
		axle.mesh = _cylinder_mesh(0.6, WALL_H - g[0].y + 1.0, 12, iron)
		axle.position = g[0] + Vector3(0, (WALL_H - g[0].y + 1.0) * 0.5 - 0.5, 0)
		works.add_child(axle)
		k += 1
	# Upright gears on the east and west walls above the gallery.
	for s: float in [-1.0, 1.0]:
		for c: Vector3 in [Vector3(s * (HALL - 0.6), 15.0, -6.0), Vector3(s * (HALL - 0.9), 20.5, 5.5)]:
			var spin := Node3D.new()
			spin.name = "WallGear%d" % k
			spin.position = c
			spin.basis = Basis(Vector3.BACK, PI * 0.5)
			works.add_child(spin)
			var gm := MeshInstance3D.new()
			gm.name = "Gear"
			var r := 5.0 if c.y < 18.0 else 3.6
			gm.mesh = _gear_mesh(r, r - 0.6, 24 if r > 4.0 else 18, 0.4, 0.8, brass if c.y < 18.0 else iron)
			spin.add_child(gm)
			_late(spin, "res://scripts/props/clock_spinner.gd", {"axis": Vector3.UP, "degrees_per_second": (6.0 if c.y < 18.0 else -8.3) * s})
			k += 1
	# The great bell, hung from a yoke between the pendulum beams.
	var bell := Node3D.new()
	bell.name = "GreatBell"
	bell.position = Vector3(0, 31.0, 0)
	works.add_child(bell)
	var bm := MeshInstance3D.new()
	bm.name = "Bell"
	var cone := CylinderMesh.new()
	cone.top_radius = 1.3
	cone.bottom_radius = 2.6
	cone.height = 3.4
	cone.radial_segments = 32
	cone.material = _mat("bell", Color(0.62, 0.46, 0.2), 0.3)
	(cone.material as StandardMaterial3D).metallic = 0.8
	bm.mesh = cone
	bm.position = Vector3(0, -2.2, 0)
	bell.add_child(bm)
	var crown := MeshInstance3D.new()
	crown.name = "Crown"
	var sphere := SphereMesh.new()
	sphere.radius = 1.3
	sphere.height = 1.6
	sphere.material = cone.material
	crown.mesh = sphere
	crown.position = Vector3(0, -0.5, 0)
	bell.add_child(crown)
	var lip := MeshInstance3D.new()
	lip.name = "Lip"
	var lt := TorusMesh.new()
	lt.inner_radius = 2.45
	lt.outer_radius = 2.8
	lt.material = brass
	lip.mesh = lt
	lip.position = Vector3(0, -3.9, 0)
	bell.add_child(lip)
	_visual_box(works, "BellYoke", Vector3(HALL * 2, 0.9, 0.9), Vector3(0, 31.4, 0), iron)
	_omni(works, "BellGlow", Vector3(0, 25.5, 0), Color(1.0, 0.7, 0.4), 1.2, 14.0)


# ---------------------------------------------------------------------------
# Lanterns
# ---------------------------------------------------------------------------

func _build_lights() -> void:
	var lamps := Node3D.new()
	lamps.name = "Lanterns"
	dressing.add_child(lamps)
	var glass := _mat("lantern", Color(1.0, 0.75, 0.4), 0.3, Color(1.0, 0.68, 0.32), 3.0)
	var lantern := _box_mesh(Vector3(0.45, 0.6, 0.45), glass)
	var cap := _box_mesh(Vector3(0.6, 0.12, 0.6), _brass())
	var k := 0
	for p: Vector3 in [Vector3(-GAL_IN, 0, -GAL_IN), Vector3(GAL_IN, 0, -GAL_IN), Vector3(-GAL_IN, 0, GAL_IN), Vector3(GAL_IN, 0, GAL_IN),
			Vector3(-GAL_IN, 0, 0), Vector3(GAL_IN, 0, 0), Vector3(-9.0, 0, GAL_IN), Vector3(9.0, 0, GAL_IN)]:
		var top := p + Vector3(0, GAL_Y + RAIL_H + 0.5, 0)
		_batch_add(lantern, Transform3D(Basis(), top))
		_batch_add(cap, Transform3D(Basis(), top + Vector3(0, 0.36, 0)))
		_omni(lamps, "GalleryLamp%d" % k, top + Vector3(0, 0.3, 0), Color(1.0, 0.7, 0.4), 1.5, 17.0)
		k += 1
	# Under the gallery: one lamp on each side's wall.
	for p: Vector3 in [Vector3(-HALL + 0.8, 3.4, -12.0), Vector3(HALL - 0.8, 3.4, 12.0), Vector3(10.0, 3.4, -HALL + 0.8), Vector3(-10.0, 3.4, HALL - 0.8)]:
		_batch_add(lantern, Transform3D(Basis(), p))
		_omni(lamps, "ArcadeLamp%d" % k, p, Color(1.0, 0.62, 0.32), 1.2, 11.0)
		k += 1
	_omni(lamps, "StationGlow", STATION + Vector3(0, 5.0, 3.5), Color(1.0, 0.8, 0.5), 1.2, 12.0)
	_omni(lamps, "DialGlowA", DIAL_C + Vector3(-6.0, -6.0, 3.0), Color(0.6, 0.85, 1.0), 1.3, 22.0)
	_omni(lamps, "DialGlowB", DIAL_C + Vector3(6.0, -6.0, 3.0), Color(0.6, 0.85, 1.0), 1.3, 22.0)


# ---------------------------------------------------------------------------
# Exit portal and the route lights to it
# ---------------------------------------------------------------------------

func _build_exit() -> void:
	var portal: Node3D = (load("res://scenes/props/clock_portal.tscn") as PackedScene).instantiate()
	portal.name = "Portal"
	geo.add_child(portal)
	portal.position = PORTAL
	portal.rotation.y = PI
	var lights := Node3D.new()
	lights.name = "ExitLights"
	level.add_child(lights)
	var strip := BoxMesh.new()
	strip.size = Vector3(1.3, 0.04, 0.24)
	var light_script: Script = load("res://scripts/props/exit_light.gd")
	var from := Vector3(0, 0, WHEEL_R + 1.2)
	var to := PORTAL + Vector3(0, 0, -2.2)
	var steps := int(from.distance_to(to) / 2.2)
	for k in steps + 1:
		for s: float in [-1.0, 1.0]:
			var mi := MeshInstance3D.new()
			mi.name = "ExitLight%02d%s" % [k, "L" if s < 0 else "R"]
			mi.mesh = strip
			mi.position = from.lerp(to, float(k) / steps) + Vector3(s * 1.8, 0.03, 0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_script(light_script)
			mi.set("order", k)
			lights.add_child(mi)


# ---------------------------------------------------------------------------
# Markers
# ---------------------------------------------------------------------------

func _build_markers() -> void:
	var start := Marker3D.new()
	start.name = "PlayerSpawn"
	start.position = Vector3(0.0, 0.1, 16.0)
	start.add_to_group("player_spawn", true)
	level.add_child(start)
	var spawns := Node3D.new()
	spawns.name = "EnemySpawns"
	level.add_child(spawns)
	for e in ENTRANCES:
		var m := Marker3D.new()
		m.name = "Spawn" + e[0]
		var door: Vector3 = e[1]
		var out: Vector3 = e[2]
		m.position = door + out * (CORRIDOR - 0.5) + Vector3(0, 0.1, 0)
		m.rotation.y = atan2(out.x, out.z)
		m.add_to_group("enemy_spawn", true)
		spawns.add_child(m)


# ---------------------------------------------------------------------------
# Meshes
# ---------------------------------------------------------------------------

## A flat gear lying in the XZ plane, top face at y = 0 and `thickness` deep:
## `teeth` trapezoid teeth between `root` and `tip` radius, an optional axle
## hole.
func _gear_mesh(tip: float, root: float, teeth: int, thickness: float, hole: float, material: Material) -> ArrayMesh:
	var outline: Array[Vector2] = []
	for i in teeth:
		var a := TAU * i / teeth
		var s := TAU / teeth
		outline.append(Vector2(cos(a), sin(a)) * root)
		outline.append(Vector2(cos(a + s * 0.18), sin(a + s * 0.18)) * tip)
		outline.append(Vector2(cos(a + s * 0.42), sin(a + s * 0.42)) * tip)
		outline.append(Vector2(cos(a + s * 0.6), sin(a + s * 0.6)) * root)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := outline.size()
	for i in n:
		var p0 := outline[i]
		var p1 := outline[(i + 1) % n]
		var i0 := p0.normalized() * hole
		var i1 := p1.normalized() * hole
		for y: float in [0.0, -thickness]:
			var up := y == 0.0
			var tri := [Vector3(i0.x, y, i0.y), Vector3(p0.x, y, p0.y), Vector3(p1.x, y, p1.y)]
			var tri2 := [Vector3(i0.x, y, i0.y), Vector3(p1.x, y, p1.y), Vector3(i1.x, y, i1.y)]
			for t in [tri, tri2]:
				if not up:
					t.reverse()
				for v in t:
					st.set_normal(Vector3.UP if up else Vector3.DOWN)
					st.add_vertex(v)
		# The outer wall of the outline.
		var side := Vector3(p1.y - p0.y, 0, -(p1.x - p0.x)).normalized()
		var a := Vector3(p0.x, 0, p0.y)
		var b := Vector3(p1.x, 0, p1.y)
		var down := Vector3(0, -thickness, 0)
		for v in [a, b + down, b, a, a + down, b + down]:
			st.set_normal(side)
			st.add_vertex(v)
		if hole > 0.0:
			var c := Vector3(i0.x, 0, i0.y)
			var d := Vector3(i1.x, 0, i1.y)
			for v in [c, d, d + down, c, d + down, c + down]:
				st.set_normal(-c.normalized())
				st.add_vertex(v)
	var mesh := st.commit()
	mesh.surface_set_material(0, material)
	return mesh


## A flat ring (annulus) in the XZ plane facing up.
func _ring_mesh(inner: float, outer: float, segments: int, material: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		for v in [d0 * inner, d0 * outer, d1 * outer, d0 * inner, d1 * outer, d1 * inner]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mesh := st.commit()
	mesh.surface_set_material(0, material)
	return mesh


## A disc in the XZ plane facing up, UV 0..1 across it.
func _disc_mesh(radius: float, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		for p in [Vector2.ZERO, Vector2(cos(a0), sin(a0)), Vector2(cos(a1), sin(a1))]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(p.x * 0.5 + 0.5, p.y * 0.5 + 0.5))
			st.add_vertex(Vector3(p.x * radius, 0, p.y * radius))
	return st.commit()


func _cylinder_mesh(radius: float, height: float, segments: int, material: Material) -> CylinderMesh:
	var key := "cyl|%s|%s|%d|%d" % [radius, height, segments, material.get_instance_id()]
	if _boxes.has(key):
		return _boxes[key]
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = segments
	m.material = material
	_boxes[key] = m
	return m


func _brass() -> StandardMaterial3D:
	var m := _mat("brass", Color(0.88, 0.58, 0.24), 0.36)
	m.metallic = 0.45
	return m


func _iron() -> StandardMaterial3D:
	var m := _mat("iron", Color(0.2, 0.22, 0.25), 0.5)
	m.metallic = 0.55
	return m


## Object-space triplanar texture (it turns with the mesh), tinted.
func _textured_local(key: String, texture: String, scale: float, roughness: float, tint: Color) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.resource_name = key
	m.albedo_texture = load(TEXTURES + texture + ".png")
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = roughness
	_materials[key] = m
	return m


## Queues one instance of a mesh for its shared MultiMesh.
func _batch_add(mesh: Mesh, xform: Transform3D) -> void:
	if not _batch.has(mesh):
		_batch[mesh] = []
	_batch[mesh].append(xform)


func _flush_batch() -> void:
	var holder := Node3D.new()
	holder.name = "Batched"
	dressing.add_child(holder)
	var k := 0
	for mesh: Mesh in _batch:
		var list: Array = _batch[mesh]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Batch%02d" % k
		mmi.multimesh = mm
		holder.add_child(mmi)
		k += 1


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
	mesh.filter_baking_aabb = AABB(Vector3(-HALL - 10.0, -1.0, -HALL - 10.0), Vector3(HALL * 2 + 20.0, BAL_Y + 2.0, HALL * 2 + 20.0))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, region)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	var before := mesh.get_polygon_count()
	region.navigation_mesh = _largest_island(mesh)
	print("build_gearworks: navmesh polygons = %d (dropped %d on islands)" % [region.navigation_mesh.get_polygon_count(),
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


## World-projected texture (triplanar) with its normal map when present.
func _textured(key: String, texture: String, scale: float, roughness: float) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.resource_name = key
	m.albedo_texture = load(TEXTURES + texture + ".png")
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


func _box_mesh(size: Vector3, material: Material) -> BoxMesh:
	var key := "%s|%s" % [size, material.get_instance_id()]
	if _boxes.has(key):
		return _boxes[key]
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	_boxes[key] = mesh
	return mesh


func _box(parent: Node3D, box_name: String, size: Vector3, pos: Vector3, material: Material) -> StaticBody3D:
	var body := _collider(parent, box_name, size, pos)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = _box_mesh(size, material)
	body.add_child(mi)
	return body


func _visual_box(parent: Node3D, box_name: String, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = box_name
	mi.mesh = _box_mesh(size, material)
	mi.position = pos
	parent.add_child(mi)
	return mi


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
