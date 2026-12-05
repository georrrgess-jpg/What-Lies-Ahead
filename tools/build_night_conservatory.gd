extends SceneTree
## Generator for World 16 "Glasshouse" / level "Night Conservatory".
##
## Rebuilds scenes/levels/night_conservatory.tscn: a Victorian botanical
## conservatory at night, laid out as a cross of glass houses round an
## octagonal Palm Rotunda. Moonlight falls through the domes; fog lies low
## over the floors and the lily pond. Three levels of height: the pond basin
## (y -0.7), the floors (y 0) and the iron galleries and catwalks (y 4.5).
##
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/build_night_conservatory.gd
##
## Run it with a renderer (not --headless): the headless renderer keeps no
## MultiMesh instance data, so the plants would save empty.
##
## Layout (metres, top view; -Z = north; floors at y 0):
##   - Palm Rotunda: a regular octagon round the origin (inner apothem 20) under
##     a glass dome. The Wardian Case station in the middle between four round
##     palm beds. An iron gallery (y 4.5) runs round the north half (segments
##     W, NW, N, NE, E); curved stairs descend from it in the SE and SW
##     segments. Potting-loft doors open onto the gallery in the NE and NW.
##   - Fern House (east wing, x 20..62, z -8..8): a catwalk along its north
##     side from the gallery, stairs down at the far end, two fern beds, the
##     boiler-house door at the east end.
##   - Carnivore House (west wing, mirrored): the catwalk along its south side,
##     snapping flytraps by its beds (a readable hazard), the compost-yard door.
##   - Lily House (north, x -8..8, z -20..-56): the lily pond in a basin, an
##     iron bridge over it from the gallery to a north balcony, stairs down both
##     sides, the garden door under the balcony.
##   - Vestibule (south, z 20..40): the player's start and the exit portal.
##   - Glass: one merged mesh for every pane and roof facet (a single
##     transparent layer seen from inside, no depth sorting work); the iron
##     framing, stone and brick are batched per material, so the whole house
##     costs a handful of draw calls.

const OUT_PATH := "res://scenes/levels/night_conservatory.tscn"
const MODELS := "res://art/models/"
const TEXTURES := "res://art/textures/"
const SHADERS := "res://art/shaders/"

const APO := 20.0                 ## rotunda inner apothem
const WALL_T := 0.6
const WALL_H := 10.0
const GAL_IN := 15.5              ## gallery inner apothem
const GAL_Y := 4.5                ## top of every gallery, catwalk and balcony
const SLAB := 0.4
const T8 := 0.41421356            ## tan(22.5 degrees)
const PLINTH := 1.2               ## brick wall under the glass
const DOME_TOP := 23.0
const WING_HALF := 8.0
const WING_END := 62.0
const LILY_END := -56.0
const VEST_END := 40.0
const CAT_IN := 4.8               ## wing catwalks: |z| from CAT_IN to WING_HALF
const CAT_END := 44.0             ## wing catwalks end (|x|) where their stairs start
const POND := Rect2(-5.0, -44.0, 10.0, 20.0)
const POND_Y := -0.7
const WATER_Y := -0.25
const BRIDGE_END := -47.0
const STATION := Vector3(0.0, 0.0, 0.0)
const PORTAL := Vector3(0.0, 0.0, 36.5)
const MOON_DIR := Vector3(-0.35, 0.78, -0.52)
## Gallery segments (0 north, 2 east, 4 south, 6 west).
const GALLERY := [6, 7, 0, 1, 2]

var level: Node3D
var geo: Node3D          # collidable geometry (navmesh source)
var dressing: Node3D     # non-colliding scenery
var _materials := {}
var _boxes := {}
var _late_scripts: Array = []
var _light_count := 0
var _mesh_cache := {}
var _multi := {}         # model -> Array[Transform3D] (flushed to MultiMeshes)
var _batch := {}         # material key -> SurfaceTool (flushed to one mesh each)
var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_rng.seed = 1800
	level = Node3D.new()
	level.name = "NightConservatory"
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

	_build_floors()
	_build_rotunda()
	_build_gallery()
	_build_wing(1.0)
	_build_wing(-1.0)
	_build_lily_house()
	_build_vestibule()
	_build_sheds()
	_build_roofs()
	_build_station()
	_build_rotunda_beds()
	_build_flytraps()
	_build_lamps()
	_build_exterior()
	_build_exit()
	_build_markers()
	_flush_batch()
	_flush_multi()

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
	print("build_night_conservatory: saved %s (error %d), %d omni lights" % [OUT_PATH, err, _light_count])
	quit()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load(SHADERS + "mall_night_sky.gdshader")
	sky_mat.set_shader_parameter("moon_dir", MOON_DIR.normalized())
	sky_mat.set_shader_parameter("moon_size", 0.06)
	sky_mat.set_shader_parameter("zenith", Color(0.02, 0.05, 0.1))
	sky_mat.set_shader_parameter("horizon", Color(0.08, 0.17, 0.22))
	sky_mat.set_shader_parameter("haze", Color(0.2, 0.32, 0.36))
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.6, 0.62)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.4
	env.tonemap_exposure = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.16, 0.25, 0.28)
	env.fog_density = 0.011
	env.fog_sky_affect = 0.25
	env.fog_height = 1.2
	env.fog_height_density = 0.12
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	level.add_child(we)
	# Moonlight through the glass: the iron framing lays its lattice of shadows
	# across the tiles.
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.transform = Transform3D(Basis.looking_at(-MOON_DIR.normalized(), Vector3.UP), Vector3(0, 40, 0))
	sun.light_color = Color(0.66, 0.8, 1.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 80.0
	sun.shadow_opacity = 0.85
	level.add_child(sun)


# ---------------------------------------------------------------------------
# Octagon helpers: segment k faces direction k * 45 degrees (0 north, 2 east)
# ---------------------------------------------------------------------------

func _dir(k: int) -> Vector3:
	var a := k * PI / 4.0
	return Vector3(sin(a), 0, -cos(a))


## Along segment k, toward segment k + 1.
func _tan(k: int) -> Vector3:
	var a := k * PI / 4.0
	return Vector3(cos(a), 0, sin(a))


## Point on segment k at apothem r and offset u along it.
func _sp(k: int, r: float, u: float, y := 0.0) -> Vector3:
	return _dir(k) * r + _tan(k) * u + Vector3(0, y, 0)


## Point at fraction f (0 at the segment k-1 end, 1 at the k+1 end) on the
## segment at apothem r.
func _sf(k: int, r: float, f: float, y := 0.0) -> Vector3:
	return _sp(k, r, lerpf(-r * T8, r * T8, f), y)


# ---------------------------------------------------------------------------
# Floors
# ---------------------------------------------------------------------------

func _build_floors() -> void:
	var floors := Node3D.new()
	floors.name = "Floors"
	geo.add_child(floors)
	# One slab under every house (the bits outside the glass are walled off and
	# dropped from the navmesh as islands), with a hole for the pond basin.
	var x0 := -WING_END - 8.0
	var x1 := WING_END + 8.0
	var z0 := LILY_END - 8.0
	var z1 := VEST_END + 2.0
	var p := POND
	_collider(floors, "FloorSouth", Vector3(x1 - x0, 1.0, z1 - p.end.y), Vector3((x0 + x1) * 0.5, -0.5, (z1 + p.end.y) * 0.5))
	_collider(floors, "FloorNorth", Vector3(x1 - x0, 1.0, p.position.y - z0), Vector3((x0 + x1) * 0.5, -0.5, (z0 + p.position.y) * 0.5))
	_collider(floors, "FloorPondW", Vector3(p.position.x - x0, 1.0, p.size.y), Vector3((x0 + p.position.x) * 0.5, -0.5, p.get_center().y))
	_collider(floors, "FloorPondE", Vector3(x1 - p.end.x, 1.0, p.size.y), Vector3((x1 + p.end.x) * 0.5, -0.5, p.get_center().y))
	# Drawn tile floors, one quad per house.
	for k in 8:
		var c := Vector3(0, 0.002, 0)
		_quad(_st("tiles"), c, c, _sf(k, APO + 0.4, 1.0, 0.002), _sf(k, APO + 0.4, 0.0, 0.002), Vector3.UP)
	_floor_quad("tiles", Vector3(APO, 0, -WING_HALF), Vector3(WING_END, 0, WING_HALF))
	_floor_quad("tiles", Vector3(-WING_END, 0, -WING_HALF), Vector3(-APO, 0, WING_HALF))
	_floor_quad("tiles", Vector3(-WING_HALF, 0, APO), Vector3(WING_HALF, 0, VEST_END))
	# Lily house round the pond.
	_floor_quad("tiles", Vector3(-WING_HALF, 0, LILY_END), Vector3(WING_HALF, 0, p.position.y))
	_floor_quad("tiles", Vector3(-WING_HALF, 0, p.end.y), Vector3(WING_HALF, 0, -APO))
	_floor_quad("tiles", Vector3(-WING_HALF, 0, p.position.y), Vector3(p.position.x, 0, p.end.y))
	_floor_quad("tiles", Vector3(p.end.x, 0, p.position.y), Vector3(WING_HALF, 0, p.end.y))
	# Shed floors (stone flags).
	_floor_quad("stone", Vector3(WING_END, 0, -3.5), Vector3(WING_END + 7.0, 0, 3.5))
	_floor_quad("stone", Vector3(-WING_END - 7.0, 0, -3.5), Vector3(-WING_END, 0, 3.5))
	_floor_quad("stone", Vector3(-3.5, 0, LILY_END - 7.0), Vector3(3.5, 0, LILY_END))


## A flat quad on the floor from corner a to corner b (x and z), in the batch.
func _floor_quad(key: String, a: Vector3, b: Vector3) -> void:
	var y := a.y + 0.002
	_quad(_st(key), Vector3(a.x, y, a.z), Vector3(b.x, y, a.z), Vector3(b.x, y, b.z), Vector3(a.x, y, b.z), Vector3.UP)


# ---------------------------------------------------------------------------
# Walls: brick plinth, glass panes in iron frames, openings
# ---------------------------------------------------------------------------

## A straight glazed wall from a to b (floor points; the wall is centred on the
## line, WALL_T thick, `height` high). `openings` are [u0, u1, y0, y1] along it
## (u measured from a). Colliders fill every solid part; what is drawn matches.
func _wall(parent: Node3D, wall_name: String, a: Vector3, b: Vector3, openings: Array = [], height := WALL_H) -> void:
	var length := a.distance_to(b)
	var along := (b - a) / length
	var normal := Vector3(-along.z, 0, along.x)
	var cuts := [0.0, length]
	for o in openings:
		cuts.append(o[0])
		cuts.append(o[1])
	cuts.sort()
	var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	for i in cuts.size() - 1:
		var u0: float = cuts[i]
		var u1: float = cuts[i + 1]
		if u1 - u0 < 0.01:
			continue
		var spans := [[0.0, height]]
		for o in openings:
			if u0 >= o[0] - 0.001 and u1 <= o[1] + 0.001:
				spans = []
				if o[2] > 0.0:
					spans.append([0.0, o[2]])
				if o[3] < height:
					spans.append([o[3], height])
		for s in spans:
			var y0: float = s[0]
			var y1: float = s[1]
			var mid := a + along * (u0 + u1) * 0.5
			var body := _collider(parent, "%s_%d_%d" % [wall_name, i, int(y0)], Vector3(u1 - u0, y1 - y0, WALL_T), mid + Vector3(0, (y0 + y1) * 0.5, 0))
			body.basis = basis
			# Brick below the glass line, glass above, iron at the edges.
			if y0 < PLINTH:
				var top := minf(y1, PLINTH)
				_bbox("brick", Transform3D(basis, mid + Vector3(0, (y0 + top) * 0.5, 0)), Vector3(u1 - u0, top - y0, WALL_T))
				_bbox("stone", Transform3D(basis, mid + Vector3(0, top - 0.06, 0)), Vector3(u1 - u0 + 0.02, 0.14, WALL_T + 0.16))
			var g0 := maxf(y0, PLINTH)
			if y1 > g0:
				_pane(a + along * u0, a + along * u1, g0, y1, normal)
				for u in [u0, u1]:
					_bbox("iron", Transform3D(basis, a + along * u + Vector3(0, (g0 + y1) * 0.5, 0)), Vector3(0.14, y1 - g0, WALL_T + 0.1))
				# Mullions every 2.2 m, transoms at the gallery and the clerestory.
				var n := int(floor((u1 - u0) / 2.2))
				for m in range(1, n + 1):
					var u := u0 + (u1 - u0) * m / (n + 1)
					_bbox("iron", Transform3D(basis, a + along * u + Vector3(0, (g0 + y1) * 0.5, 0)), Vector3(0.08, y1 - g0, 0.12))
				for ty in [GAL_Y + 0.1, 7.6, y1 - 0.08]:
					if ty > g0 + 0.2 and ty <= y1:
						_bbox("iron", Transform3D(basis, mid + Vector3(0, ty, 0)), Vector3(u1 - u0, 0.12, 0.16))
	# Iron door frames round the openings.
	for o in openings:
		var c: Vector3 = a + along * (o[0] + o[1]) * 0.5
		for u in [o[0], o[1]]:
			_bbox("iron_dark", Transform3D(basis, a + along * u + Vector3(0, (o[2] + o[3]) * 0.5, 0)), Vector3(0.22, o[3] - o[2], WALL_T + 0.24))
		if o[3] < height:
			_bbox("iron_dark", Transform3D(basis, c + Vector3(0, o[3] + 0.11, 0)), Vector3(o[1] - o[0] + 0.44, 0.22, WALL_T + 0.24))


## One glass pane (both faces drawn by the cull-disabled glass material).
func _pane(a: Vector3, b: Vector3, y0: float, y1: float, normal: Vector3) -> void:
	_quad(_st("glass"), a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), b + Vector3(0, y1, 0), a + Vector3(0, y1, 0), normal)


func _build_rotunda() -> void:
	var walls := Node3D.new()
	walls.name = "RotundaWalls"
	geo.add_child(walls)
	var r := APO + WALL_T * 0.5
	for k in 8:
		var a := _sp(k, r, -r * T8 - WALL_T * 0.21)
		var b := _sp(k, r, r * T8 + WALL_T * 0.21)
		var mid := a.distance_to(b) * 0.5
		var openings := []
		match k:
			0:
				openings = [[mid - 5.0, mid + 5.0, 0.0, 4.0], [mid - 1.6, mid + 1.6, GAL_Y, GAL_Y + 3.0]]
			2, 6:
				# Into the wing at floor level; the catwalk door at gallery level
				# (u = mid + z in the east, mid - z in the west: both catwalks sit
				# at u mid-8 .. mid-4.8).
				openings = [[mid - 4.5, mid + 4.5, 0.0, 4.0], [mid - WING_HALF + 0.05, mid - CAT_IN, GAL_Y, GAL_Y + 3.0]]
			4:
				openings = [[mid - 4.0, mid + 4.0, 0.0, 4.2]]
			1, 7:
				openings = [[mid - 1.4, mid + 1.4, GAL_Y, GAL_Y + 3.0]]
		_wall(walls, "Rotunda%d" % k, a, b, openings)
	# Columns at the inner corners carry the dome ring.
	for k in 8:
		if k == 3 or k == 4:
			continue
		var c := _sf(k, GAL_IN, 1.0)
		_post(walls, "Column%d" % k, 0.36, WALL_H, c)
		_bcyl("iron", c + Vector3(0, WALL_H * 0.5, 0), 0.3, WALL_H, 10)
		_bcyl("iron_dark", c + Vector3(0, 0.3, 0), 0.42, 0.6, 10)
		_bcyl("brass", c + Vector3(0, GAL_Y + 3.0, 0), 0.36, 0.3, 10)
	# The dome's ring beam on the columns, tied back to the walls.
	for k in 8:
		_bbeam("iron", _sf(k, GAL_IN, 0.0, WALL_H), _sf(k, GAL_IN, 1.0, WALL_H), Vector2(0.3, 0.5))
		_bbeam("iron", _sf(k, GAL_IN, 0.0, WALL_H), _sf(k, APO, 0.0, WALL_H), Vector2(0.2, 0.4))


func _build_gallery() -> void:
	var gal := Node3D.new()
	gal.name = "Gallery"
	geo.add_child(gal)
	for k in GALLERY:
		var pts := [_sf(k, GAL_IN, 0.0), _sf(k, GAL_IN, 1.0), _sf(k, APO + 0.1, 1.0), _sf(k, APO + 0.1, 0.0)]
		_prism(gal, "Gallery%d" % k, pts, GAL_Y - SLAB, GAL_Y, "grate", "iron_dark")
		_railing(gal, "GalleryRail%d" % k, _sf(k, GAL_IN, 0.0, GAL_Y), _sf(k, GAL_IN, 1.0, GAL_Y))
		# Brackets under the gallery edge.
		for f in [0.25, 0.5, 0.75]:
			_bbeam("iron_dark", _sf(k, GAL_IN + 0.3, f, GAL_Y - SLAB), _sf(k, APO, f, GAL_Y - SLAB - 1.4), Vector2(0.12, 0.12))
	# Stairs down from the gallery ends: SE (3) high at its east end, SW (5) high at its west end.
	_stair(gal, "StairSE", 3, true)
	_stair(gal, "StairSW", 5, false)
	# Thresholds through the gallery-level doors.
	for k in [0, 1, 7]:
		var pts := [_sp(k, APO - 0.2, -1.6), _sp(k, APO - 0.2, 1.6), _sp(k, APO + WALL_T + 0.3, 1.6), _sp(k, APO + WALL_T + 0.3, -1.6)]
		_prism(gal, "Threshold%d" % k, pts, GAL_Y - SLAB, GAL_Y, "grate", "iron_dark")


## Curved stair filling the gallery band of segment k from GAL_Y at one end to
## the floor at the other (`high_first`: high at the segment k-1 end).
func _stair(parent: Node3D, stair_name: String, k: int, high_first: bool) -> void:
	var steps := 16
	var ri := GAL_IN + 0.2
	var ro := APO + 0.1
	for i in steps:
		var fa := float(i) / steps
		var fb := float(i + 1) / steps
		var h := GAL_Y * (1.0 - (i + 0.5) / steps) if high_first else GAL_Y * (i + 0.5) / steps
		var pts := [_sf(k, ri, fa), _sf(k, ri, fb), _sf(k, ro, fb), _sf(k, ro, fa)]
		_prism(null, "", pts, 0.0, h + GAL_Y / steps * 0.5, "stone", "brick")
	# Collision: three convex slope pieces.
	for part in 3:
		var fa := part / 3.0
		var fb := (part + 1) / 3.0
		var ya := GAL_Y * (1.0 - fa) if high_first else GAL_Y * fa
		var yb := GAL_Y * (1.0 - fb) if high_first else GAL_Y * fb
		var pts := PackedVector3Array([_sf(k, ri, fa, ya), _sf(k, ro, fa, ya), _sf(k, ri, fb, yb), _sf(k, ro, fb, yb),
			_sf(k, ri, fa), _sf(k, ro, fa), _sf(k, ri, fb), _sf(k, ro, fb)])
		_convex(parent, "%s%d" % [stair_name, part], pts)
	# Railing on the open (inner) side, following the slope.
	for part in 4:
		var fa := part / 4.0
		var fb := (part + 1) / 4.0
		var ya := GAL_Y * (1.0 - fa) if high_first else GAL_Y * fa
		var yb := GAL_Y * (1.0 - fb) if high_first else GAL_Y * fb
		_railing(parent, "%sRail%d" % [stair_name, part], _sf(k, GAL_IN + 0.1, fa, ya), _sf(k, GAL_IN + 0.1, fb, yb))


## An iron railing from a to b (the walking level at each end): posts, rails
## and balusters, and a collider of the same height.
func _railing(parent: Node3D, rail_name: String, a: Vector3, b: Vector3, height := 1.1) -> void:
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var length := flat.length()
	if length < 0.2:
		return
	var n := maxi(1, int(length / 2.0))
	for i in n + 1:
		_bbox("iron_dark", Transform3D(Basis(), a.lerp(b, float(i) / n) + Vector3(0, height * 0.5, 0)), Vector3(0.1, height, 0.1))
	_bbeam("iron_dark", a + Vector3(0, height, 0), b + Vector3(0, height, 0), Vector2(0.09, 0.07))
	_bbeam("iron", a + Vector3(0, height * 0.45, 0), b + Vector3(0, height * 0.45, 0), Vector2(0.04, 0.04))
	_bbeam("iron", a + Vector3(0, 0.12, 0), b + Vector3(0, 0.12, 0), Vector2(0.05, 0.05))
	var bal := int(length / 0.35)
	for i in range(1, bal):
		_bbox("iron", Transform3D(Basis(), a.lerp(b, float(i) / bal) + Vector3(0, height * 0.5, 0)), Vector3(0.025, height, 0.025))
	var body := StaticBody3D.new()
	body.name = rail_name
	parent.add_child(body)
	var along := (b - a).normalized()
	var side := Vector3(-flat.z, 0, flat.x).normalized()
	body.transform = Transform3D(Basis(along, side.cross(along), side), (a + b) * 0.5 + Vector3(0, height * 0.5, 0))
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = Vector3(a.distance_to(b), height, 0.14)
	shape.shape = box
	body.add_child(shape)


# ---------------------------------------------------------------------------
# The wings: Fern House (east, s = 1) and Carnivore House (west, s = -1)
# ---------------------------------------------------------------------------

func _build_wing(s: float) -> void:
	var wing := Node3D.new()
	wing.name = "FernHouse" if s > 0.0 else "CarnivoreHouse"
	geo.add_child(wing)
	var x0 := APO + WALL_T
	var x1 := WING_END
	var hw := WING_HALF + WALL_T * 0.5
	_wall(wing, "WallN", Vector3(s * (x0 - 0.3), 0, -hw), Vector3(s * (x1 + WALL_T), 0, -hw))
	_wall(wing, "WallS", Vector3(s * (x0 - 0.3), 0, hw), Vector3(s * (x1 + WALL_T), 0, hw))
	_wall(wing, "WallEnd", Vector3(s * (x1 + WALL_T * 0.5), 0, -hw), Vector3(s * (x1 + WALL_T * 0.5), 0, hw), [[hw - 2.0, hw + 2.0, 0.0, 3.6]])
	# Catwalk at gallery height along one side (north in the east, south in the
	# west), stairs down at the far end.
	var zc := -1.0 if s > 0.0 else 1.0
	var za := zc * CAT_IN
	var zb := zc * WING_HALF
	var pts := [Vector3(s * (APO - 0.2), 0, za), Vector3(s * CAT_END, 0, za), Vector3(s * CAT_END, 0, zb), Vector3(s * (APO - 0.2), 0, zb)]
	_prism(wing, "Catwalk", pts, GAL_Y - SLAB, GAL_Y, "grate", "iron_dark")
	_railing(wing, "CatwalkRail", Vector3(s * (x0 + 0.1), GAL_Y, za), Vector3(s * CAT_END, GAL_Y, za))
	for x in [26.0, 32.0, 38.0]:
		_post(wing, "CatwalkPost%d" % int(x), 0.15, GAL_Y - SLAB, Vector3(s * x, 0, za - zc * 0.2))
		_bcyl("iron_dark", Vector3(s * x, (GAL_Y - SLAB) * 0.5, za - zc * 0.2), 0.12, GAL_Y - SLAB, 8)
	_straight_stair(wing, "Stair", Vector3(s * CAT_END, GAL_Y, (za + zb) * 0.5), Vector3(s * 58.0, 0, (za + zb) * 0.5), WING_HALF - CAT_IN)
	_railing(wing, "StairRail", Vector3(s * CAT_END, GAL_Y, za), Vector3(s * 58.0, 0.0, za))
	# Beds down the middle (ferns in the east, pitcher plants in the west).
	for bx in [31.0, 47.0]:
		_bed(wing, "Bed%d" % int(bx), Vector3(s * bx, 0, -zc * 1.2), Vector3(9.0, 0.9, 3.2), s > 0.0)
	# Heating pipes along the open-side wall.
	var zp := -zc * (WING_HALF - 0.45)
	for y in [0.35, 0.65]:
		_bbeam("pipe", Vector3(s * x0, y, zp), Vector3(s * x1, y, zp), Vector2(0.18, 0.18))
	_collider(wing, "Pipes", Vector3(x1 - x0, 0.85, 0.5), Vector3(s * (x0 + x1) * 0.5, 0.42, zp))
	# Hanging baskets under the vault.
	for x in [28.0, 40.0, 52.0]:
		var p := Vector3(s * x, 8.4, 0.0)
		_bbeam("iron_dark", p, p + Vector3(0, 4.0, 0), Vector2(0.03, 0.03))
		_add_multi("jungle_fern", Transform3D(Basis(Vector3.UP, x).scaled(Vector3.ONE * 0.8), p + Vector3(0, -0.2, 0)))
		_bcyl("terracotta", p, 0.45, 0.5, 10)


## A straight stair from `top` down to `bottom` (a slope collider and stone steps).
func _straight_stair(parent: Node3D, stair_name: String, top: Vector3, bottom: Vector3, width: float) -> void:
	var run := Vector3(bottom.x - top.x, 0, bottom.z - top.z)
	var dir := run.normalized()
	var side := Vector3(-dir.z, 0, dir.x) * width * 0.5
	var foot := Vector3(top.x, bottom.y, top.z)
	var pts := PackedVector3Array()
	for sgn: float in [-1.0, 1.0]:
		pts.append(top + side * sgn)
		pts.append(foot + side * sgn)
		pts.append(bottom + side * sgn)
	_convex(parent, stair_name, pts)
	var steps := 16
	var basis := Basis(dir, Vector3.UP, dir.cross(Vector3.UP))
	var rise := top.y - bottom.y
	for i in steps:
		var h := rise * (1.0 - float(i) / steps)
		var c := top + run * (i + 0.5) / steps
		_bbox("stone", Transform3D(basis, Vector3(c.x, bottom.y + h * 0.5, c.z)), Vector3(run.length() / steps + 0.01, h, width))


## A raised planting bed: brick sides, soil top, plants. `ferns`: ferns;
## otherwise elephant ears and pitcher plants.
func _bed(parent: Node3D, bed_name: String, centre: Vector3, size: Vector3, ferns: bool) -> void:
	_collider(parent, bed_name, size, centre + Vector3(0, size.y * 0.5, 0))
	_bbox("brick", Transform3D(Basis(), centre + Vector3(0, size.y * 0.5, 0)), size)
	_bbox("stone", Transform3D(Basis(), centre + Vector3(0, size.y + 0.04, 0)), Vector3(size.x + 0.2, 0.12, size.z + 0.2))
	_bbox("soil", Transform3D(Basis(), centre + Vector3(0, size.y + 0.07, 0)), Vector3(size.x - 0.2, 0.06, size.z - 0.2))
	var n := int(size.x / 1.5)
	for i in n:
		var p := centre + Vector3(-size.x * 0.5 + (i + 0.5) * size.x / n + _rng.randf_range(-0.3, 0.3), size.y + 0.08, _rng.randf_range(-0.6, 0.6))
		var model := "jungle_fern" if ferns else ("jungle_elephant_ear" if i % 2 == 0 else "glass_pitcher")
		_add_multi(model, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.2)), p))


# ---------------------------------------------------------------------------
# Lily House (north): the pond, the bridge, the balcony
# ---------------------------------------------------------------------------

func _build_lily_house() -> void:
	var lily := Node3D.new()
	lily.name = "LilyHouse"
	geo.add_child(lily)
	var hw := WING_HALF + WALL_T * 0.5
	var z0 := -APO - WALL_T + 0.3
	_wall(lily, "WallW", Vector3(-hw, 0, z0), Vector3(-hw, 0, LILY_END - WALL_T))
	_wall(lily, "WallE", Vector3(hw, 0, z0), Vector3(hw, 0, LILY_END - WALL_T))
	_wall(lily, "WallN", Vector3(-hw, 0, LILY_END - WALL_T * 0.5), Vector3(hw, 0, LILY_END - WALL_T * 0.5), [[hw - 2.0, hw + 2.0, 0.0, 3.6]])
	# The basin: floor and sloped edges on all four sides.
	var p := POND
	_collider(lily, "PondFloor", Vector3(p.size.x, 1.0, p.size.y), Vector3(p.get_center().x, POND_Y - 0.5, p.get_center().y))
	var slope := 2.2
	_ramp_collider(lily, "PondEdgeS", Vector3(0, 0, p.end.y), Vector3(0, POND_Y, p.end.y - slope), p.size.x)
	_ramp_collider(lily, "PondEdgeN", Vector3(0, 0, p.position.y), Vector3(0, POND_Y, p.position.y + slope), p.size.x)
	_ramp_collider(lily, "PondEdgeW", Vector3(p.position.x, 0, p.get_center().y), Vector3(p.position.x + slope, POND_Y, p.get_center().y), p.size.y)
	_ramp_collider(lily, "PondEdgeE", Vector3(p.end.x, 0, p.get_center().y), Vector3(p.end.x - slope, POND_Y, p.get_center().y), p.size.y)
	_bbox("stone", Transform3D(Basis(), Vector3(p.get_center().x, POND_Y - 0.05, p.get_center().y)), Vector3(p.size.x, 0.1, p.size.y))
	# A flat stone kerb round the rim (drawn flush with the floor).
	for e in [[Vector3(p.get_center().x, 0.01, p.position.y - 0.25), Vector3(p.size.x + 1.0, 0.04, 0.5)],
			[Vector3(p.get_center().x, 0.01, p.end.y + 0.25), Vector3(p.size.x + 1.0, 0.04, 0.5)],
			[Vector3(p.position.x - 0.25, 0.01, p.get_center().y), Vector3(0.5, 0.04, p.size.y)],
			[Vector3(p.end.x + 0.25, 0.01, p.get_center().y), Vector3(0.5, 0.04, p.size.y)]]:
		_bbox("stone", Transform3D(Basis(), e[0]), e[1])
	# Opaque dark water (nothing to sort) with a ripple shader.
	var water := MeshInstance3D.new()
	water.name = "Water"
	var plane := PlaneMesh.new()
	plane.size = Vector2(p.size.x, p.size.y)
	water.mesh = plane
	var wm := ShaderMaterial.new()
	wm.shader = load(SHADERS + "glass_pond.gdshader")
	water.material_override = wm
	water.position = Vector3(p.get_center().x, WATER_Y, p.get_center().y)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dressing.add_child(water)
	# Giant lily pads.
	for i in 30:
		var lp := Vector3(_rng.randf_range(p.position.x + 0.9, p.end.x - 0.9), WATER_Y + 0.02, _rng.randf_range(p.position.y + 0.9, p.end.y - 0.9))
		if absf(lp.x) < 2.0:
			continue
		var sc := _rng.randf_range(0.6, 1.4)
		_add_multi("glass_lily_pad", Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(sc, 1.0, sc)), lp))
	# The bridge over the pond from the gallery door to the north balcony.
	var bz0 := -APO - WALL_T - 0.2
	_prism(lily, "Bridge", [Vector3(-1.6, 0, bz0), Vector3(1.6, 0, bz0), Vector3(1.6, 0, BRIDGE_END), Vector3(-1.6, 0, BRIDGE_END)], GAL_Y - SLAB, GAL_Y,
		"grate", "iron_dark")
	for sx: float in [-1.0, 1.0]:
		_railing(lily, "BridgeRail%d" % int(sx), Vector3(sx * 1.6, GAL_Y, bz0), Vector3(sx * 1.6, GAL_Y, BRIDGE_END))
	for z in [-28.0, -36.0, -42.0]:
		for sx: float in [-1.0, 1.0]:
			_post(lily, "BridgePost%d%d" % [int(-z), int(sx)], 0.15, GAL_Y - SLAB - POND_Y, Vector3(sx * 1.3, POND_Y, z))
			_bcyl("iron_dark", Vector3(sx * 1.3, (GAL_Y - SLAB + POND_Y) * 0.5, z), 0.12, GAL_Y - SLAB - POND_Y, 8)
		_bbeam("iron", Vector3(-1.3, GAL_Y - SLAB - 0.2, z), Vector3(1.3, GAL_Y - SLAB - 0.2, z), Vector2(0.15, 0.3))
	# North balcony across the house; stairs down both sides.
	var nb := LILY_END + 0.3
	_prism(lily, "Balcony", [Vector3(-WING_HALF, 0, BRIDGE_END), Vector3(WING_HALF, 0, BRIDGE_END), Vector3(WING_HALF, 0, nb), Vector3(-WING_HALF, 0, nb)],
		GAL_Y - SLAB, GAL_Y, "grate", "iron_dark")
	_railing(lily, "BalconyRailW", Vector3(-5.0, GAL_Y, BRIDGE_END), Vector3(-1.6, GAL_Y, BRIDGE_END))
	_railing(lily, "BalconyRailE", Vector3(1.6, GAL_Y, BRIDGE_END), Vector3(5.0, GAL_Y, BRIDGE_END))
	for sx: float in [-1.0, 1.0]:
		_straight_stair(lily, "Stair%d" % int(sx), Vector3(sx * 6.5, GAL_Y, BRIDGE_END), Vector3(sx * 6.5, 0, -33.0), 3.0)
		_railing(lily, "StairRail%d" % int(sx), Vector3(sx * 5.0, GAL_Y, BRIDGE_END), Vector3(sx * 5.0, 0.0, -33.0))
		_post(lily, "BalconyPost%d" % int(sx), 0.15, GAL_Y - SLAB, Vector3(sx * 3.5, 0, BRIDGE_END - 0.3))
		_bcyl("iron_dark", Vector3(sx * 3.5, (GAL_Y - SLAB) * 0.5, BRIDGE_END - 0.3), 0.12, GAL_Y - SLAB, 8)
	# Stone urns by the pond's south edge (cover).
	for sx: float in [-1.0, 1.0]:
		_urn(lily, "Urn%d" % int(sx), Vector3(sx * 6.6, 0, -22.8))


## A stone urn with a fern in it (solid, cover).
func _urn(parent: Node3D, urn_name: String, pos: Vector3) -> void:
	_post(parent, urn_name, 0.78, 1.3, pos)
	_prop(dressing, "glass_urn", urn_name, pos, _rng.randf() * 360.0, Vector3(1.5, 1.3, 1.5))
	_add_multi("jungle_fern", Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * 1.1), pos + Vector3(0, 1.2, 0)))


# ---------------------------------------------------------------------------
# Vestibule (south), the spawn sheds, the roofs
# ---------------------------------------------------------------------------

func _build_vestibule() -> void:
	var v := Node3D.new()
	v.name = "Vestibule"
	geo.add_child(v)
	var hw := WING_HALF + WALL_T * 0.5
	var z0 := APO + WALL_T - 0.3
	_wall(v, "WallW", Vector3(-hw, 0, z0), Vector3(-hw, 0, VEST_END + WALL_T), [], 8.0)
	_wall(v, "WallE", Vector3(hw, 0, z0), Vector3(hw, 0, VEST_END + WALL_T), [], 8.0)
	_wall(v, "WallS", Vector3(-hw, 0, VEST_END + WALL_T * 0.5), Vector3(hw, 0, VEST_END + WALL_T * 0.5), [], 8.0)
	for z in [26.0, 31.0]:
		for sx: float in [-1.0, 1.0]:
			_solid_prop(v, "glass_bench", "Bench%d%d" % [int(z), int(sx)], Vector3(sx * 6.9, 0, z), 90.0 * sx, Vector3(2.4, 1.0, 0.85))
	for sx: float in [-1.0, 1.0]:
		_urn(v, "VestUrn%d" % int(sx), Vector3(sx * 6.4, 0, 22.6))


## The doors the horde comes through: a brick shed outside each, so nothing
## behind a door is a void. Floor-level sheds at the wing ends and the lily
## house; potting lofts on the gallery level in the NE and NW.
func _build_sheds() -> void:
	var sheds := Node3D.new()
	sheds.name = "Sheds"
	geo.add_child(sheds)
	var brick := _textured("brick", "glass_brick", 0.5, 0.85)
	var roof := _mat("shed_roof", Color(0.16, 0.18, 0.2), 0.8)
	for s: float in [-1.0, 1.0]:
		_shed(sheds, "Shed%d" % int(s), Vector3(s * (WING_END + WALL_T + 3.2), 0, 0), Vector3(6.4, 4.2, 7.4), brick, roof)
	_shed(sheds, "ShedN", Vector3(0, 0, LILY_END - WALL_T - 3.2), Vector3(7.4, 4.2, 6.4), brick, roof)
	for k in [1, 7]:
		var c := _sp(k, APO + WALL_T + 2.3, 0.0)
		var yaw := Basis(Vector3.UP, -k * PI / 4.0)
		var pts := [_sp(k, APO + WALL_T, -2.8), _sp(k, APO + WALL_T, 2.8), _sp(k, APO + WALL_T + 4.6, 2.8), _sp(k, APO + WALL_T + 4.6, -2.8)]
		_prism(sheds, "LoftFloor%d" % k, pts, 0.0, GAL_Y, "planks", "brick")
		var back := _box(sheds, "LoftBack%d" % k, Vector3(5.6, 3.6, 0.4), c + _dir(k) * 2.5 + Vector3(0, GAL_Y + 1.8, 0), brick)
		back.basis = yaw
		for sgn: float in [-1.0, 1.0]:
			var side := _box(sheds, "LoftSide%d%d" % [k, int(sgn)], Vector3(0.4, 3.6, 5.0), c + _tan(k) * sgn * 2.6 + Vector3(0, GAL_Y + 1.8, 0), brick)
			side.basis = yaw
		var top := _box(sheds, "LoftRoof%d" % k, Vector3(6.0, 0.3, 5.4), c + Vector3(0, GAL_Y + 3.75, 0), roof)
		top.basis = yaw
		_omni(dressing, "LoftLamp%d" % k, c + Vector3(0, GAL_Y + 3.0, 0), Color(1.0, 0.6, 0.3), 0.8, 6.0)


## A closed brick shed: three walls and a roof round its open side, which
## faces the door it stands outside.
func _shed(parent: Node3D, shed_name: String, centre: Vector3, size: Vector3, brick: Material, roof: Material) -> void:
	var open_x := absf(centre.x) > absf(centre.z)
	var sgn := signf(centre.x) if open_x else signf(centre.z)
	if open_x:
		_box(parent, shed_name + "Back", Vector3(0.4, size.y, size.z), centre + Vector3(sgn * (size.x * 0.5 - 0.2), size.y * 0.5, 0), brick)
		for t: float in [-1.0, 1.0]:
			_box(parent, shed_name + "Side%d" % int(t), Vector3(size.x, size.y, 0.4), centre + Vector3(0, size.y * 0.5, t * (size.z * 0.5 - 0.2)), brick)
	else:
		_box(parent, shed_name + "Back", Vector3(size.x, size.y, 0.4), centre + Vector3(0, size.y * 0.5, sgn * (size.z * 0.5 - 0.2)), brick)
		for t: float in [-1.0, 1.0]:
			_box(parent, shed_name + "Side%d" % int(t), Vector3(0.4, size.y, size.z), centre + Vector3(t * (size.x * 0.5 - 0.2), size.y * 0.5, 0), brick)
	_box(parent, shed_name + "Roof", Vector3(size.x + 0.4, 0.3, size.z + 0.4), centre + Vector3(0, size.y + 0.15, 0), roof)
	_omni(dressing, shed_name + "Lamp", centre + Vector3(0, size.y - 0.6, 0), Color(1.0, 0.55, 0.3), 0.7, 6.0)


func _build_roofs() -> void:
	# The rotunda's octagonal dome: eight curved facets of glass up to a lantern.
	var rings := 7
	for k in 8:
		for i in rings:
			var a0 := PI * 0.5 * i / rings
			var a1 := PI * 0.5 * (i + 1) / rings
			var r0 := (APO + WALL_T) * cos(a0) + 3.0 * sin(a0)
			var r1 := (APO + WALL_T) * cos(a1) + 3.0 * sin(a1)
			var y0 := WALL_H + (DOME_TOP - WALL_H) * sin(a0)
			var y1 := WALL_H + (DOME_TOP - WALL_H) * sin(a1)
			var p00 := _sf(k, r0, 0.0, y0)
			var p01 := _sf(k, r0, 1.0, y0)
			_quad(_st("glass"), p00, p01, _sf(k, r1, 1.0, y1), _sf(k, r1, 0.0, y1), -_dir(k))
			_bbeam("iron", p00, p01, Vector2(0.12, 0.16))
			_bbeam("iron", p01, _sf(k, r1, 1.0, y1), Vector2(0.22, 0.3))
			for f in [0.25, 0.5, 0.75]:
				_bbeam("iron", _sf(k, r0, f, y0), _sf(k, r1, f, y1), Vector2(0.06, 0.08))
	# The lantern on top.
	for k in 8:
		_bbeam("iron", _sf(k, 3.0, 0.0, DOME_TOP), _sf(k, 3.0, 0.0, DOME_TOP + 2.4), Vector2(0.12, 0.12))
		_bbeam("iron", _sf(k, 3.0, 0.0, DOME_TOP + 2.4), _sf(k, 3.0, 1.0, DOME_TOP + 2.4), Vector2(0.16, 0.16))
		_quad(_st("glass"), _sf(k, 3.0, 0.0, DOME_TOP), _sf(k, 3.0, 1.0, DOME_TOP), _sf(k, 3.0, 1.0, DOME_TOP + 2.4), _sf(k, 3.0, 0.0, DOME_TOP + 2.4), -_dir(k))
	_bcyl("iron_dark", Vector3(0, DOME_TOP + 2.7, 0), 3.4, 0.5, 8)
	_bcyl("brass", Vector3(0, DOME_TOP + 3.6, 0), 0.25, 1.6, 8)
	# Barrel vaults over the wings, the lily house and the vestibule.
	_vault(Vector3(APO + WALL_T, 0, 0), Vector3(WING_END + WALL_T, 0, 0), WALL_H, 5.0)
	_vault(Vector3(-APO - WALL_T, 0, 0), Vector3(-WING_END - WALL_T, 0, 0), WALL_H, 5.0)
	_vault(Vector3(0, 0, -APO - WALL_T), Vector3(0, 0, LILY_END - WALL_T), WALL_H, 5.5)
	_vault(Vector3(0, 0, APO + WALL_T), Vector3(0, 0, VEST_END + WALL_T), 8.0, 3.5)


## A glass barrel vault along a..b (floor points on the centre line) springing
## from the wall tops at `spring` and rising `rise`, ribbed every 4 m, glazed
## gable ends.
func _vault(a: Vector3, b: Vector3, spring: float, rise: float) -> void:
	var along := (b - a).normalized()
	var side := Vector3(-along.z, 0, along.x)
	var hw := WING_HALF + WALL_T
	var n := 10
	var ribs := int(a.distance_to(b) / 4.0)
	for i in n:
		var t0 := PI * i / n
		var t1 := PI * (i + 1) / n
		var o0 := side * hw * cos(t0) + Vector3(0, spring + rise * sin(t0), 0)
		var o1 := side * hw * cos(t1) + Vector3(0, spring + rise * sin(t1), 0)
		_quad(_st("glass"), a + o0, b + o0, b + o1, a + o1, -(o0 + o1 - Vector3(0, spring * 2.0, 0)).normalized())
		_bbeam("iron", a + o0, b + o0, Vector2(0.08, 0.1))
		for r in ribs + 1:
			var p := a.lerp(b, float(r) / ribs)
			_bbeam("iron", p + o0, p + o1, Vector2(0.14, 0.24))
		for e in [a, b]:
			var c: Vector3 = e + Vector3(0, spring, 0)
			_quad(_st("glass"), c, c, e + o1, e + o0, along)


# ---------------------------------------------------------------------------
# Station, beds, hazards, lamps
# ---------------------------------------------------------------------------

func _build_station() -> void:
	var station: Node3D = (load("res://scenes/props/glass_station.tscn") as PackedScene).instantiate()
	station.name = "Station"
	geo.add_child(station)
	station.position = STATION
	station.rotation.y = PI
	# A brass compass rose set in the tiles round it.
	for i in 16:
		var a := TAU * i / 16
		var ray := 7.5 if i % 4 == 0 else (5.5 if i % 2 == 0 else 4.2)
		var p := Vector3(sin(a), 0.01, -cos(a)) * (3.6 + ray * 0.5)
		_bbox("brass", Transform3D(Basis(Vector3.UP, -a), Vector3(p.x, 0.01, p.z)), Vector3(0.16, 0.02, ray))


func _build_rotunda_beds() -> void:
	var beds := Node3D.new()
	beds.name = "PalmBeds"
	geo.add_child(beds)
	for i in 4:
		var a := PI * 0.25 + PI * 0.5 * i
		var c := Vector3(sin(a), 0, -cos(a)) * 9.5
		_post(beds, "PalmBed%d" % i, 2.3, 0.9, c)
		_bcyl("brick", c + Vector3(0, 0.45, 0), 2.3, 0.9, 20)
		_bcyl("stone", c + Vector3(0, 0.92, 0), 2.45, 0.12, 20)
		_bcyl("soil", c + Vector3(0, 0.96, 0), 2.15, 0.06, 20)
		var palm := _prop(dressing, "jungle_palm", "Palm%d" % i, c + Vector3(0, 0.9, 0), i * 77.0, Vector3(1, 8, 1))
		palm.scale = Vector3.ONE * 1.25
		_late(palm, "res://scripts/props/ambient_motion.gd", {"rock_degrees": 0.6, "bob_seconds": 6.0 + i * 0.5})
		for j in 5:
			var b := TAU * j / 5 + i
			_add_multi("jungle_elephant_ear" if j % 2 == 0 else "jungle_fern", Transform3D(Basis(Vector3.UP, b).scaled(Vector3.ONE * 0.9),
				c + Vector3(cos(b) * 1.5, 0.96, sin(b) * 1.5)))
	# Urns in the under-gallery band.
	for k in [7, 1]:
		_urn(beds, "BandUrn%d" % k, _sf(k, 18.0, 0.5))


## Snapping flytraps (scripts/props/glass_flytrap.gd): giant potted traps by
## the Carnivore House beds and the lily pond. They gape and glow when the
## player comes close, then snap shut.
func _build_flytraps() -> void:
	var traps := Node3D.new()
	traps.name = "Flytraps"
	geo.add_child(traps)
	var spots := [Vector3(-27.0, 0.0, 2.4), Vector3(-35.0, 0.0, -4.4), Vector3(-43.0, 0.0, 2.4), Vector3(-51.0, 0.0, -4.4),
		Vector3(6.4, 0.0, -27.0), Vector3(-6.4, 0.0, -29.5)]
	var i := 0
	for p in spots:
		var trap := _prop(traps, "glass_flytrap", "Flytrap%d" % i, p, 180.0 + 40.0 * i, Vector3(1.4, 2.4, 1.4))
		_late(trap, "res://scripts/props/glass_flytrap.gd", {})
		_post(traps, "Flytrap%dPot" % i, 0.78, 1.0, p)
		i += 1


func _build_lamps() -> void:
	var lamps := Node3D.new()
	lamps.name = "Lamps"
	geo.add_child(lamps)
	var warm := Color(1.0, 0.74, 0.42)
	var spots := [Vector3(-12.5, 0, 4.0), Vector3(12.5, 0, 4.0), Vector3(0, 0, -13.0), Vector3(-4.0, 0, 14.0), Vector3(4.0, 0, 14.0),
		Vector3(40.0, 0, 6.6), Vector3(54.0, 0, 6.6), Vector3(-40.0, 0, -6.6), Vector3(-54.0, 0, -6.6),
		Vector3(-6.8, 0, -51.0), Vector3(6.8, 0, -51.0), Vector3(-6.8, 0, 35.0), Vector3(6.8, 0, 35.0)]
	var i := 0
	for p in spots:
		_prop(dressing, "glass_lamp", "Lamp%d" % i, p, 0.0, Vector3(0.4, 3.6, 0.4))
		_post(lamps, "Lamp%dPost" % i, 0.2, 3.4, p)
		_omni(dressing, "Lamp%dLight" % i, p + Vector3(0, 3.3, 0), warm, 1.3, 11.0)
		i += 1
	# Moon-blue lanterns on the gallery, the catwalks and the bridge.
	var cool := Color(0.55, 0.85, 1.0)
	for k in [7, 0, 1]:
		_omni(dressing, "GalleryLight%d" % k, _sf(k, 19.0, 0.5, GAL_Y + 2.6), cool, 0.9, 9.0)
	for s: float in [-1.0, 1.0]:
		_omni(dressing, "CatwalkLight%d" % int(s), Vector3(s * 33.0, GAL_Y + 2.4, -s * 6.4), cool, 0.9, 9.0)
	_omni(dressing, "BridgeLight", Vector3(0, GAL_Y + 2.4, -40.0), cool, 1.0, 10.0)
	_omni(dressing, "PondGlowS", Vector3(0, 0.4, -30.0), Color(0.5, 1.0, 0.75), 0.9, 8.0)
	_omni(dressing, "PondGlowN", Vector3(0, 0.4, -40.0), Color(0.6, 0.9, 1.0), 0.9, 8.0)
	_omni(dressing, "StationGlow", Vector3(0, 4.5, 0), Color(0.6, 1.0, 0.8), 1.0, 12.0)


# ---------------------------------------------------------------------------
# Outside: the night garden beyond the glass
# ---------------------------------------------------------------------------

func _build_exterior() -> void:
	var grass := _mat("lawn", Color(0.09, 0.14, 0.1), 0.95)
	# The lawn has a hole over the pond basin (which lies below it).
	var p := POND
	_visual_box(dressing, "LawnS", Vector3(400, 0.1, 200.0 - p.end.y), Vector3(0, -0.1, (200.0 + p.end.y) * 0.5), grass)
	_visual_box(dressing, "LawnN", Vector3(400, 0.1, 200.0 + p.position.y), Vector3(0, -0.1, (-200.0 + p.position.y) * 0.5), grass)
	_visual_box(dressing, "LawnW", Vector3(200.0 + p.position.x, 0.1, p.size.y), Vector3((-200.0 + p.position.x) * 0.5, -0.1, p.get_center().y), grass)
	_visual_box(dressing, "LawnE", Vector3(200.0 - p.end.x, 0.1, p.size.y), Vector3((200.0 + p.end.x) * 0.5, -0.1, p.get_center().y), grass)
	# Clipped hedges and a ring of dark trees beyond them.
	var hedge := _mat("hedge", Color(0.07, 0.16, 0.09), 0.9)
	var hedges := [[Vector3(40, 1.2, 22), Vector3(30, 2.4, 2)], [Vector3(-40, 1.2, 22), Vector3(30, 2.4, 2)], [Vector3(40, 1.2, -22), Vector3(30, 2.4, 2)],
		[Vector3(-40, 1.2, -22), Vector3(30, 2.4, 2)], [Vector3(22, 1.2, -40), Vector3(2, 2.4, 30)], [Vector3(-22, 1.2, -40), Vector3(2, 2.4, 30)],
		[Vector3(22, 1.2, 34), Vector3(2, 2.4, 20)], [Vector3(-22, 1.2, 34), Vector3(2, 2.4, 20)]]
	var i := 0
	for e in hedges:
		_visual_box(dressing, "Hedge%d" % i, e[1], e[0], hedge)
		i += 1
	for t in 70:
		var a := TAU * t / 70 + _rng.randf_range(-0.03, 0.03)
		var r := _rng.randf_range(85.0, 110.0)
		_add_multi("faire_tree" if t % 3 else "faire_pine", Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(1.6, 2.6)),
			Vector3(cos(a) * r, 0, sin(a) * r)))
	for t in 14:
		var a := TAU * t / 14 + 0.2
		var r := _rng.randf_range(42.0, 55.0)
		var q := Vector3(cos(a) * r * 1.3, 0, sin(a) * r)
		if absf(q.z) < 12.0 or absf(q.x) < 12.0:
			continue
		_add_multi("faire_tree", Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * 1.4), q))


# ---------------------------------------------------------------------------
# Exit and markers
# ---------------------------------------------------------------------------

func _build_exit() -> void:
	var portal: Node3D = (load("res://scenes/props/glass_portal.tscn") as PackedScene).instantiate()
	portal.name = "Portal"
	geo.add_child(portal)
	portal.position = PORTAL
	portal.rotation.y = PI
	# Glowing lily lanterns along the way out.
	var lights := Node3D.new()
	lights.name = "ExitLights"
	level.add_child(lights)
	for k in 4:
		for sx: float in [-1.0, 1.0]:
			var lamp := _prop(lights, "glass_exit_lily", "ExitLily%02d%s" % [k, "L" if sx < 0 else "R"], Vector3(sx * 2.8, 0, 12.0 + k * 6.0), k * 31.0,
				Vector3(0.6, 1.0, 0.6))
			_late(lamp, "res://scripts/props/toy_exit_star.gd", {"order": k})


func _build_markers() -> void:
	var start := Marker3D.new()
	start.name = "PlayerSpawn"
	start.position = Vector3(0.0, 0.1, 27.0)
	start.add_to_group("player_spawn", true)
	level.add_child(start)
	var spawns := Node3D.new()
	spawns.name = "EnemySpawns"
	level.add_child(spawns)
	var list := [
		["BoilerHouse", Vector3(WING_END + 3.6, 0.1, 0), Vector3(-1, 0, 0)],
		["CompostYard", Vector3(-WING_END - 3.6, 0.1, 0), Vector3(1, 0, 0)],
		["GardenDoor", Vector3(0, 0.1, LILY_END - 3.6), Vector3(0, 0, 1)],
		["LoftNE", _sp(1, APO + WALL_T + 2.2, 0.0, GAL_Y + 0.1), -_dir(1)],
		["LoftNW", _sp(7, APO + WALL_T + 2.2, 0.0, GAL_Y + 0.1), -_dir(7)],
	]
	for e in list:
		var m := Marker3D.new()
		m.name = "Spawn" + e[0]
		m.position = e[1]
		var d: Vector3 = e[2]
		m.rotation.y = atan2(-d.x, -d.z)
		m.add_to_group("enemy_spawn", true)
		spawns.add_child(m)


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
	mesh.filter_baking_aabb = AABB(Vector3(-WING_END - 8.0, -2.0, LILY_END - 8.0), Vector3(WING_END * 2 + 16.0, 10.0, VEST_END - LILY_END + 10.0))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, region)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	var before := mesh.get_polygon_count()
	region.navigation_mesh = _largest_island(mesh)
	print("build_night_conservatory: navmesh polygons = %d (dropped %d on islands)" % [region.navigation_mesh.get_polygon_count(),
		before - region.navigation_mesh.get_polygon_count()])


## Keeps only the largest connected set of polygons (drops the tops of props
## and the ground outside the glass).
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
# Batching: every box, beam and quad of one material goes into one mesh
# ---------------------------------------------------------------------------

func _st(key: String) -> SurfaceTool:
	if not _batch.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batch[key] = st
	return _batch[key]


## Two triangles (a b c, a c d) facing `normal` (the winding follows it).
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-8:
		n = (c - a).cross(d - a)
	var tris := [a, c, b, a, d, c] if n.dot(normal) > 0.0 else [a, b, c, a, c, d]
	var uv := [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]
	var nn := normal.normalized()
	for i in 6:
		st.set_normal(nn)
		st.set_uv(uv[i])
		st.add_vertex(tris[i])


## A box of `size` centred on xform's origin (its basis turns it), batched.
func _bbox(key: String, xform: Transform3D, size: Vector3) -> void:
	var st := _st(key)
	var h := size * 0.5
	var faces := [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.BACK], [Vector3.UP, Vector3.BACK, Vector3.RIGHT],
		[Vector3.DOWN, Vector3.BACK, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.RIGHT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]
	for f in faces:
		var n: Vector3 = f[0]
		var c: Vector3 = n * h
		var du: Vector3 = f[1] * h
		var dv: Vector3 = f[2] * h
		_quad(st, xform * (c - du - dv), xform * (c - du + dv), xform * (c + du + dv), xform * (c + du - dv), xform.basis * n)


## A square beam from a to b, `section` (width, height) across it.
func _bbeam(key: String, a: Vector3, b: Vector3, section: Vector2) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var z := (b - a) / length
	var up := Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT
	var x := up.cross(z).normalized()
	var y := z.cross(x)
	_bbox(key, Transform3D(Basis(x, y, z), (a + b) * 0.5), Vector3(section.x, section.y, length))


## An upright cylinder (centre `c`), batched.
func _bcyl(key: String, c: Vector3, radius: float, height: float, segments: int) -> void:
	var st := _st(key)
	var h := height * 0.5
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var p0 := Vector3(cos(a0) * radius, 0, sin(a0) * radius)
		var p1 := Vector3(cos(a1) * radius, 0, sin(a1) * radius)
		_quad(st, c + p0 + Vector3(0, -h, 0), c + p1 + Vector3(0, -h, 0), c + p1 + Vector3(0, h, 0), c + p0 + Vector3(0, h, 0), ((p0 + p1) * 0.5).normalized())
		_quad(st, c + Vector3(0, h, 0), c + Vector3(0, h, 0), c + p1 + Vector3(0, h, 0), c + p0 + Vector3(0, h, 0), Vector3.UP)


## A vertical prism over the convex floor polygon `pts` (x, z) from y0 to y1:
## top in `top_key`, sides and underside in `side_key`; with a parent, a
## matching convex collider.
func _prism(parent: Node3D, prism_name: String, pts: Array, y0: float, y1: float, top_key: String, side_key: String) -> void:
	var n := pts.size()
	var centre := Vector3.ZERO
	for p in pts:
		centre += Vector3(p.x, 0, p.z)
	centre /= n
	var top := _st(top_key)
	var side := _st(side_key)
	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % n]
		var ta := Vector3(a.x, y1, a.z)
		var tb := Vector3(b.x, y1, b.z)
		_quad(top, Vector3(centre.x, y1, centre.z), Vector3(centre.x, y1, centre.z), tb, ta, Vector3.UP)
		_quad(side, Vector3(centre.x, y0, centre.z), Vector3(centre.x, y0, centre.z), Vector3(b.x, y0, b.z), Vector3(a.x, y0, a.z), Vector3.DOWN)
		var out := Vector3(b.z - a.z, 0, -(b.x - a.x)).normalized()
		if out.dot(Vector3(a.x, 0, a.z) - centre) < 0.0:
			out = -out
		_quad(side, Vector3(a.x, y0, a.z), Vector3(b.x, y0, b.z), tb, ta, out)
	if parent == null:
		return
	var hull := PackedVector3Array()
	for p in pts:
		hull.append(Vector3(p.x, y0, p.z))
		hull.append(Vector3(p.x, y1, p.z))
	_convex(parent, prism_name, hull)


func _convex(parent: Node3D, body_name: String, pts: PackedVector3Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var convex := ConvexPolygonShape3D.new()
	convex.points = pts
	shape.shape = convex
	body.add_child(shape)
	return body


## A solid wedge from `top` down to `bottom` (its top face is the slope), drawn in stone.
func _ramp_collider(parent: Node3D, ramp_name: String, top: Vector3, bottom: Vector3, width: float) -> void:
	var dir := Vector3(bottom.x - top.x, 0, bottom.z - top.z).normalized()
	var side := Vector3(-dir.z, 0, dir.x) * width * 0.5
	var low := minf(top.y, bottom.y) - 0.6
	var pts := PackedVector3Array()
	for sgn: float in [-1.0, 1.0]:
		pts.append(top + side * sgn)
		pts.append(bottom + side * sgn)
		pts.append(Vector3(top.x, low, top.z) + side * sgn)
		pts.append(Vector3(bottom.x, low, bottom.z) + side * sgn)
	_convex(parent, ramp_name, pts)
	_quad(_st("stone"), top - side, top + side, bottom + side, bottom - side, Vector3.UP)


func _flush_batch() -> void:
	var holder := Node3D.new()
	holder.name = "Framework"
	dressing.add_child(holder)
	for key in _batch:
		var st: SurfaceTool = _batch[key]
		var mesh := st.commit()
		var mi := MeshInstance3D.new()
		mi.name = (key as String).to_pascal_case()
		mi.mesh = mesh
		mi.material_override = _batch_material(key)
		if key == "glass":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)


func _batch_material(key: String) -> Material:
	match key:
		"glass":
			var gm := StandardMaterial3D.new()
			gm.resource_name = "conservatory_glass"
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gm.albedo_color = Color(0.62, 0.85, 0.88, 0.1)
			gm.roughness = 0.08
			gm.metallic_specular = 0.9
			gm.cull_mode = BaseMaterial3D.CULL_DISABLED
			return gm
		"tiles":
			return _textured("tiles", "glass_tiles", 0.25, 0.55)
		"grate":
			return _textured("grate", "glass_grate", 0.5, 0.6)
		"brick":
			return _textured("brick", "glass_brick", 0.5, 0.85)
		"soil":
			return _textured("soil", "glass_soil", 0.5, 0.95)
		"planks":
			return _textured("planks", "jungle_planks", 0.3, 0.8)
		"iron":
			return _mat("iron", Color(0.16, 0.24, 0.22), 0.45)
		"iron_dark":
			return _mat("iron_dark", Color(0.08, 0.11, 0.11), 0.5)
		"stone":
			return _mat("stone", Color(0.62, 0.6, 0.55), 0.8)
		"brass":
			return _mat("brass", Color(0.86, 0.68, 0.32), 0.3)
		"pipe":
			return _mat("pipe", Color(0.32, 0.22, 0.16), 0.5)
		"terracotta":
			return _mat("terracotta", Color(0.66, 0.34, 0.22), 0.8)
	return _mat(key, Color(0.7, 0.7, 0.7), 0.8)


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


## Queues one instance of a model for its shared MultiMesh.
func _add_multi(model: String, xform: Transform3D) -> void:
	if not _multi.has(model):
		_multi[model] = []
	_multi[model].append(xform)


func _flush_multi() -> void:
	var holder := Node3D.new()
	holder.name = "Batched"
	dressing.add_child(holder)
	for model in _multi:
		var list: Array = _multi[model]
		var mesh := _model_mesh(model)
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = (model as String).to_pascal_case()
		mmi.multimesh = mm
		if (model as String).begins_with("faire_") or model == "glass_lily_pad":
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mmi)


func _model_mesh(model: String) -> Mesh:
	if _mesh_cache.has(model):
		return _mesh_cache[model]
	var path := MODELS + model + ".glb"
	if not ResourceLoader.exists(path):
		push_warning("build_night_conservatory: missing model " + model)
		return null
	var source: Node3D = (load(path) as PackedScene).instantiate()
	var mesh: Mesh = (source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	source.free()
	_mesh_cache[model] = mesh
	return mesh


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


## A prop with a matching box collider (footprint `size`, standing on `pos`).
func _solid_prop(parent: Node3D, model: String, prop_name: String, pos: Vector3, yaw_degrees: float, size: Vector3) -> Node3D:
	var node := _prop(dressing, model, prop_name, pos, yaw_degrees, size)
	var c := _collider(parent, prop_name + "Collision", size, pos + Vector3(0, size.y * 0.5, 0))
	c.rotation.y = deg_to_rad(yaw_degrees)
	return node


## Instances art/models/<model>.glb, or a grey stand-in box if it is missing.
func _prop(parent: Node3D, model: String, prop_name: String, pos: Vector3, yaw_degrees: float, placeholder_size: Vector3) -> Node3D:
	var path := MODELS + model + ".glb"
	var node: Node3D
	if ResourceLoader.exists(path):
		node = (load(path) as PackedScene).instantiate()
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = _box_mesh(placeholder_size, _mat("placeholder", Color(0.75, 0.72, 0.8), 0.8))
		var holder := Node3D.new()
		mi.name = "Placeholder"
		mi.position.y = placeholder_size.y * 0.5
		holder.add_child(mi)
		node = holder
	node.name = prop_name
	parent.add_child(node)
	node.position = pos
	node.rotation.y = deg_to_rad(yaw_degrees)
	return node


func _own(node: Node) -> void:
	for child in node.get_children():
		child.owner = level
		if child.scene_file_path == "":
			_own(child)
