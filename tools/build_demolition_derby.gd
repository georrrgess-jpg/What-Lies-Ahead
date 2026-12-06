extends SceneTree
## Generator for World 20 / "Demolition Derby" (Thunder Speedway): a ruined
## racetrack at night.
##
## Rebuilds scenes/levels/demolition_derby.tscn: the east half of an oval
## (two straights and a banked turn), the pit building with a walkable roof,
## a footbridge over the main straight to the race-control tower and the
## grandstand, a tunnel under the back straight to the paddock, burning
## wrecks, floodlights, the loadout station, the exit portal and the navmesh.
## Walkable and blocking shapes are built from the same points as the meshes
## that draw them, so what stops the player is what the player sees.
##
##   xvfb-run godot --rendering-driver opengl3 --path . --script res://tools/build_demolition_derby.gd
##
## Run it with a renderer (not --headless): the headless dummy renderer keeps no
## MultiMesh instance data.
##
## Layout (metres, top view, -Z north; the player starts in the pit lane facing west):
##   - Main straight Z 4..14 and back straight Z -34..-24, X -46..14; the banked
##     turn round (14, -10), radius 14..24, rising 2.4 m to its outer wall.
##   - Pit building X -24..5, Z -9..-3: five piers, four drive-through bays, a
##     roof deck at 4.5 m with ramps at both ends; the pit lane in front.
##   - Footbridge (4.5 m) from the pit roof over the straight to the race-control
##     tower roof, which joins the grandstand concourse (4.5 m). The stands
##     (X -30..-14 and -6..10) slope from the apron up to the concourse.
##   - The infield ("the bowl") north of the pits: wrecks, tyres, a burning pile.
##   - Tunnel X -18..-13: down from the bowl, under the back straight, up into
##     the paddock (Z -50..-35) with the team haulers and the exit portal.
##   - Zombie entrances: both straights from the west, the turn's access ramp
##     (east), two concourse stairwells (south) and two paddock gates (north).

const OUT_PATH := "res://scenes/levels/demolition_derby.tscn"
const MODELS := "res://art/models/"
const TEX := "res://art/textures/"

const TURN_C := Vector3(14, 0, -10)
const R_IN := 14.0
const R_OUT := 24.0
const BANK := 2.4
## Sloped rails end this far (metres along the floor) short of a ramp's foot:
## a tilted rail would otherwise overhang the floor there and snag walkers.
const RAIL_SHORT := 2.0
const WEST := -46.0
const EDGE_W := -34.0           # west edge of the play area
const S_IN := 4.0               # main straight, inner edge
const S_OUT := 14.0
const N_IN := -24.0             # back straight, inner edge
const N_OUT := -34.0
const WALL_T := 0.6
const WALL_H := 1.2             # concrete wall above the track
const FENCE_H := 4.0            # catch fence top above the track
const DECK := 4.5               # pit roof, bridge, tower roof and concourse
const TRENCH := Vector2(-18.0, -13.0)
const TUNNEL_Y := -4.0
const STAND_Z := Vector2(16.0, 26.0)   # stand slope front and top
const BACK_Z := 30.4
const STATION_POS := Vector3(-4, 0, 0.6)
const PORTAL_POS := Vector3(-5, 0, -46.5)

var level: Node3D
var geo: Node3D          # collidable geometry (navmesh source)
var dressing: Node3D     # non-colliding scenery
var _materials := {}
var _meshes := {}


func _initialize() -> void:
	level = Node3D.new()
	level.name = "DemolitionDerby"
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
	_build_track()
	_build_track_walls()
	_build_pits()
	_build_bridge_and_tower()
	_build_grandstand()
	_build_tunnel()
	_build_paddock()
	_build_west_end()
	_build_east_gate()
	_build_bowl()
	_build_station_and_portal()
	_build_paint()
	_build_lights()
	_build_backdrop()
	_build_markers()

	get_root().add_child(level)
	await process_frame
	_bake_navigation(nav)
	get_root().remove_child(level)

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
	print("build_demolition_derby: saved %s (error %d)" % [OUT_PATH, err])
	level.free()
	quit(0 if err == OK else 1)


# ---------------------------------------------------------------------------
# Environment: a cloudy night lit by floodlights and fires
# ---------------------------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.03, 0.04, 0.09)
	sm.sky_horizon_color = Color(0.32, 0.15, 0.1)
	sm.sky_curve = 0.12
	sm.ground_bottom_color = Color(0.02, 0.02, 0.03)
	sm.ground_horizon_color = Color(0.22, 0.11, 0.08)
	sm.sun_angle_max = 6.0
	sm.sun_curve = 0.3
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.44, 0.62)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.2
	env.tonemap_exposure = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.2, 0.14, 0.14)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.3
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	level.add_child(we)

	# A cold moon high in the south-west: soft shadows, so the floodlights and
	# fires carry the colour.
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.transform = Transform3D(Basis.looking_at(Vector3(0.45, -0.75, -0.5).normalized(), Vector3.UP), Vector3(0, 30, 0))
	sun.light_color = Color(0.66, 0.74, 1.0)
	sun.light_energy = 0.55
	sun.shadow_enabled = true
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_opacity = 0.7
	level.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.name = "FillLight"
	fill.transform = Transform3D(Basis.looking_at(Vector3(-0.4, -0.5, 0.7).normalized(), Vector3.UP), Vector3(0, 30, 0))
	fill.light_color = Color(1.0, 0.62, 0.42)
	fill.light_energy = 0.28
	fill.shadow_enabled = false
	level.add_child(fill)


# ---------------------------------------------------------------------------
# Materials (world-space triplanar, so generated shapes need no UVs)
# ---------------------------------------------------------------------------

func _tex_mat(key: String, tex: String, normal: String, tint: Color, scale: float, roughness := 0.85) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.resource_name = key
	m.albedo_texture = load(TEX + tex)
	m.albedo_color = tint
	if normal != "":
		m.normal_enabled = true
		m.normal_texture = load(TEX + normal)
	m.roughness = roughness
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_materials[key] = m
	return m


func _asphalt() -> StandardMaterial3D:
	return _tex_mat("asphalt", "city_asphalt.png", "city_asphalt_normal.png", Color(0.62, 0.6, 0.64), 0.16, 0.8)


func _concrete() -> StandardMaterial3D:
	return _tex_mat("concrete", "city_concrete.png", "city_concrete_normal.png", Color(0.78, 0.76, 0.74), 0.22)


func _concrete_dark() -> StandardMaterial3D:
	return _tex_mat("concrete_dark", "city_concrete.png", "city_concrete_normal.png", Color(0.46, 0.45, 0.48), 0.22)


func _mud() -> StandardMaterial3D:
	return _tex_mat("mud", "dune_sand.png", "dune_sand_normal.png", Color(0.42, 0.3, 0.24), 0.14, 0.95)


func _mat(key: String, color: Color, roughness := 0.7, metallic := 0.0, emission := 0.0) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.resource_name = key
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	_materials[key] = m
	return m


func _fence_mat() -> StandardMaterial3D:
	if _materials.has("fence"):
		return _materials["fence"]
	var m := StandardMaterial3D.new()
	m.resource_name = "CatchFence"
	m.albedo_color = Color(0.55, 0.58, 0.62, 0.32)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.5
	m.metallic = 0.6
	_materials["fence"] = m
	return m


func _steel() -> StandardMaterial3D:
	return _mat("steel", Color(0.48, 0.5, 0.55), 0.4, 0.7)


func _stripe_red() -> StandardMaterial3D:
	return _mat("wall_stripe", Color(0.85, 0.16, 0.18), 0.6)


# ---------------------------------------------------------------------------
# Ground: slabs everywhere but the tunnel trench, drawn as separate floors
# ---------------------------------------------------------------------------

func _build_ground() -> void:
	var ground := Node3D.new()
	ground.name = "Ground"
	geo.add_child(ground)
	# Colliders: one metre thick slabs, top at y = 0, leaving the trench open.
	var t0 := TRENCH.x
	var t1 := TRENCH.y
	for spec in [[Vector2(-64, -64), Vector2(t0, 52)], [Vector2(t1, -64), Vector2(64, 52)],
			[Vector2(t0, -12), Vector2(t1, 52)], [Vector2(t0, -64), Vector2(t1, -46)]]:
		_collider(ground, "Slab%d" % ground.get_child_count(), Vector3(spec[1].x - spec[0].x, 1.0, spec[1].y - spec[0].y),
			Vector3((spec[0].x + spec[1].x) * 0.5, -0.5, (spec[0].y + spec[1].y) * 0.5))
	# The back straight crosses the trench on a slab (the tunnel roof).
	_box(ground, "TunnelRoof", Vector3(t1 - t0, 0.6, N_IN - (N_OUT - WALL_T)), Vector3((t0 + t1) * 0.5, -0.3, (N_IN + N_OUT - WALL_T) * 0.5), _concrete_dark())

	# Floors: asphalt straights (the turn is its own mesh), the mud infield,
	# concrete pit lane, apron and paddock, gravel run-off outside.
	var floors := Node3D.new()
	floors.name = "Floors"
	dressing.add_child(floors)
	_floor(floors, "MainStraight", Rect2(WEST, S_IN, 14.0 - WEST, S_OUT - S_IN), 0.01, _asphalt())
	_floor(floors, "BackStraightW", Rect2(WEST, N_OUT, t0 - WEST, N_IN - N_OUT), 0.01, _asphalt())
	_floor(floors, "BackStraightE", Rect2(t1, N_OUT, 14.0 - t1, N_IN - N_OUT), 0.01, _asphalt())
	_floor(floors, "BackStraightBridge", Rect2(t0, N_OUT, t1 - t0, N_IN - N_OUT), 0.011, _asphalt())
	_floor(floors, "PitLane", Rect2(EDGE_W, -3.0, 14.0 - EDGE_W, S_IN + 3.0), 0.012, _concrete())
	_floor(floors, "PitFloor", Rect2(EDGE_W, -9.0, 14.0 - EDGE_W, 6.0), 0.012, _concrete_dark())
	_floor(floors, "BowlW", Rect2(EDGE_W, N_IN, t0 - EDGE_W, -9.0 - N_IN), 0.008, _mud())
	_floor(floors, "BowlE", Rect2(t1, N_IN, 14.0 - t1, -9.0 - N_IN), 0.008, _mud())
	_floor(floors, "BowlMouth", Rect2(t0, -12.0, t1 - t0, 3.0), 0.008, _mud())
	_turn_infield(floors)
	_floor(floors, "Apron", Rect2(EDGE_W, S_OUT, 14.0 - EDGE_W, STAND_Z.x - S_OUT + 0.5), 0.006, _concrete())
	_floor(floors, "PaddockW", Rect2(EDGE_W, -51.0, t0 - EDGE_W, 51.0 + N_OUT), 0.006, _concrete())
	_floor(floors, "PaddockE", Rect2(t1, -51.0, 14.6 - t1, 51.0 + N_OUT), 0.006, _concrete())
	_floor(floors, "PaddockMouth", Rect2(t0, -51.0, t1 - t0, 5.0), 0.006, _concrete())
	# Run-off outside everything (around the trench).
	var gravel := _tex_mat("gravel", "city_rubble.png", "", Color(0.36, 0.34, 0.36), 0.2, 0.95)
	_floor(floors, "OuterW", Rect2(-64, -64, t0 + 64, 116), -0.004, gravel)
	_floor(floors, "OuterE", Rect2(t1, -64, 64 - t1, 116), -0.004, gravel)
	_floor(floors, "OuterS", Rect2(t0, -12, t1 - t0, 64), -0.004, gravel)
	_floor(floors, "OuterN", Rect2(t0, -64, t1 - t0, 18), -0.004, gravel)


## A flat floor (drawn only) over the rectangle at height y.
func _floor(parent: Node3D, floor_name: String, r: Rect2, y: float, material: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = floor_name
	var plane := PlaneMesh.new()
	plane.size = r.size
	plane.material = material
	mi.mesh = plane
	mi.position = Vector3(r.position.x + r.size.x * 0.5, y, r.position.y + r.size.y * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## The half disc of infield inside the turn (mud), a fan.
func _turn_infield(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 36
	var c := TURN_C + Vector3(0, 0.008, 0)
	for i in n:
		var a0 := deg_to_rad(-90.0 + 180.0 * i / n)
		var a1 := deg_to_rad(-90.0 + 180.0 * (i + 1) / n)
		var p0 := c + Vector3(cos(a0) * R_IN, 0, sin(a0) * R_IN)
		var p1 := c + Vector3(cos(a1) * R_IN, 0, sin(a1) * R_IN)
		_add_face(st, [c, p0, p1, c], c - Vector3.UP)
	var mi := MeshInstance3D.new()
	mi.name = "TurnInfield"
	mi.mesh = st.commit()
	mi.material_override = _mud()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


# ---------------------------------------------------------------------------
# The banked turn
# ---------------------------------------------------------------------------

## Height of the banked surface at radius r and angle phi (degrees, -90 at the
## back straight, 90 at the main straight): flat at both ends, full banking
## from 58 degrees in.
func _bank(r: float, phi: float) -> float:
	var k := clampf((r - R_IN) / (R_OUT - R_IN), 0.0, 1.0)
	var blend := smoothstep(90.0, 58.0, absf(phi))
	return BANK * k * blend


func _turn_point(r: float, phi: float, y_offset := 0.0) -> Vector3:
	var a := deg_to_rad(phi)
	return TURN_C + Vector3(cos(a) * r, _bank(r, phi) + y_offset, sin(a) * r)


func _build_track() -> void:
	var turn := Node3D.new()
	turn.name = "BankedTurn"
	geo.add_child(turn)
	var body := StaticBody3D.new()
	body.name = "Surface"
	turn.add_child(body)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 36
	var rings := [R_IN, R_IN + 5.0, R_OUT + WALL_T]
	for i in steps:
		var p0 := -90.0 + 180.0 * i / steps
		var p1 := -90.0 + 180.0 * (i + 1) / steps
		for j in rings.size() - 1:
			var ra: float = rings[j]
			var rb: float = rings[j + 1]
			var top: Array[Vector3] = [_turn_point(ra, p0), _turn_point(rb, p0), _turn_point(rb, p1), _turn_point(ra, p1)]
			var bottom: Array[Vector3] = []
			var mid := Vector3.ZERO
			for v in top:
				bottom.append(Vector3(v.x, -0.3, v.z))
				mid += v * 0.25
			_add_face(st, top, mid - Vector3.UP)
			var shape := CollisionShape3D.new()
			shape.name = "Cell%02d_%d" % [i, j]
			var convex := ConvexPolygonShape3D.new()
			convex.points = PackedVector3Array(top + bottom)
			shape.shape = convex
			body.add_child(shape)
	var mi := MeshInstance3D.new()
	mi.name = "Asphalt"
	mi.mesh = st.commit()
	mi.material_override = _asphalt()
	body.add_child(mi)


# ---------------------------------------------------------------------------
# Track walls with catch fences
# ---------------------------------------------------------------------------

func _build_track_walls() -> void:
	var walls := Node3D.new()
	walls.name = "TrackWalls"
	geo.add_child(walls)
	# Main straight outer wall, with two gates up to the stands.
	for run in [[WEST, -23.0], [-20.0, 1.0], [4.0, 14.0]]:
		_fence_wall(walls, Vector3(run[0], 0, S_OUT + WALL_T * 0.5), Vector3(run[1], 0, S_OUT + WALL_T * 0.5))
	# Back straight outer wall, with the paddock gate.
	for run in [[WEST, 0.0], [4.0, 14.0]]:
		_fence_wall(walls, Vector3(run[0], 0, N_OUT - WALL_T * 0.5), Vector3(run[1], 0, N_OUT - WALL_T * 0.5))
	# Round the turn, leaving the east access gate.
	var r := R_OUT + WALL_T * 0.5
	var steps := 36
	for i in steps:
		var p0 := -90.0 + 180.0 * i / steps
		var p1 := -90.0 + 180.0 * (i + 1) / steps
		if absf((p0 + p1) * 0.5) < 6.0:
			continue
		var a := _turn_point(r, p0)
		var b := _turn_point(r, p1)
		_fence_wall(walls, Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z), maxf(a.y, b.y))
	# Gate posts beside the east gate.
	for phi in [-5.0, 5.0]:
		var p := _turn_point(r, phi)
		_post_drawn(walls, "EastGatePost%d" % int(phi), 0.35, BANK + FENCE_H, Vector3(p.x, 0, p.z))


## A concrete wall (WALL_H above `base`) topped with a catch fence (to
## FENCE_H above `base`), from a to b on the ground; one collider for the
## full height. `base` lifts the top onto the banking.
func _fence_wall(parent: Node3D, a: Vector3, b: Vector3, base := 0.0) -> void:
	var length := a.distance_to(b)
	var dir := (b - a).normalized()
	var yaw := atan2(-dir.z, dir.x)
	var body := StaticBody3D.new()
	body.name = "Wall%03d" % parent.get_child_count()
	body.position = (a + b) * 0.5
	body.rotation.y = yaw
	parent.add_child(body)
	var total := base + FENCE_H
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = Vector3(length + 0.02, total, WALL_T)
	shape.shape = box
	shape.position.y = total * 0.5
	body.add_child(shape)
	var wall_h := base + WALL_H
	var concrete := MeshInstance3D.new()
	concrete.name = "Concrete"
	concrete.mesh = _box_mesh(Vector3(length + 0.02, wall_h, WALL_T), _concrete())
	concrete.position.y = wall_h * 0.5
	body.add_child(concrete)
	# Red kerb paint along the top of the concrete.
	var stripe := MeshInstance3D.new()
	stripe.name = "Stripe"
	stripe.mesh = _box_mesh(Vector3(length + 0.03, 0.18, WALL_T + 0.02), _stripe_red())
	stripe.position.y = wall_h - 0.12
	body.add_child(stripe)
	var fence_h := total - wall_h
	var panel := MeshInstance3D.new()
	panel.name = "Fence"
	panel.mesh = _box_mesh(Vector3(length, fence_h, 0.04), _fence_mat())
	panel.position = Vector3(0, wall_h + fence_h * 0.5, 0)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(panel)
	var rail := MeshInstance3D.new()
	rail.name = "TopRail"
	rail.mesh = _box_mesh(Vector3(length, 0.08, 0.08), _steel())
	rail.position.y = total - 0.04
	body.add_child(rail)
	var count := maxi(1, int(ceil(length / 3.0)))
	for k in count + 1:
		var post := MeshInstance3D.new()
		post.name = "Post%02d" % k
		post.mesh = _box_mesh(Vector3(0.1, fence_h, 0.1), _steel())
		post.position = Vector3(-length * 0.5 + length * k / count, wall_h + fence_h * 0.5, 0)
		body.add_child(post)


# ---------------------------------------------------------------------------
# Pit building: piers, bays, roof deck, end ramps, the pit wall
# ---------------------------------------------------------------------------

const PIT_X := Vector2(-24.0, 5.0)
const PIT_Z := Vector2(-9.0, -3.0)
const PIERS := [Vector2(-24.0, -23.0), Vector2(-18.0, -16.0), Vector2(-11.0, -9.0), Vector2(-4.0, -2.0), Vector2(3.0, 5.0)]


func _build_pits() -> void:
	var pits := Node3D.new()
	pits.name = "PitBuilding"
	geo.add_child(pits)
	var depth := PIT_Z.y - PIT_Z.x
	var cz := (PIT_Z.x + PIT_Z.y) * 0.5
	var paint := [Color(0.85, 0.2, 0.2), Color(0.95, 0.72, 0.18), Color(0.2, 0.55, 0.85), Color(0.92, 0.45, 0.15), Color(0.85, 0.2, 0.2)]
	var i := 0
	for pier in PIERS:
		var w: float = pier.y - pier.x
		_box(pits, "Pier%d" % i, Vector3(w, DECK - 0.3, depth), Vector3((pier.x + pier.y) * 0.5, (DECK - 0.3) * 0.5, cz), _concrete())
		# A team-colour band on both faces of each pier.
		for side in [-1.0, 1.0]:
			var band := MeshInstance3D.new()
			band.name = "Band%d_%d" % [i, int(side)]
			band.mesh = _box_mesh(Vector3(w + 0.02, 0.5, 0.03), _mat("pit_band%d" % i, paint[i], 0.6))
			band.position = Vector3((pier.x + pier.y) * 0.5, 3.4, cz + side * (depth * 0.5 + 0.01))
			pits.add_child(band)
		i += 1
	_box(pits, "Roof", Vector3(PIT_X.y - PIT_X.x, 0.3, depth), Vector3((PIT_X.x + PIT_X.y) * 0.5, DECK - 0.15, cz), _concrete_dark())
	# Rolled-up shutters and the bay numbers over the openings.
	var bays := [Vector2(-23.0, -18.0), Vector2(-16.0, -11.0), Vector2(-9.0, -4.0), Vector2(-2.0, 3.0)]
	for b in bays.size():
		var bx: float = (bays[b].x + bays[b].y) * 0.5
		var bw: float = bays[b].y - bays[b].x
		for side in [-1.0, 1.0]:
			var shutter := MeshInstance3D.new()
			shutter.name = "Shutter%d_%d" % [b, int(side)]
			shutter.mesh = _box_mesh(Vector3(bw, 0.55, 0.5), _mat("shutter", Color(0.32, 0.34, 0.38), 0.5, 0.5))
			shutter.position = Vector3(bx, 3.9, cz + side * (depth * 0.5 - 0.3))
			pits.add_child(shutter)
		var label := _label(pits, "Bay%d" % b, "PIT %d" % (b + 1), Vector3(bx, 3.38, PIT_Z.y + 0.04), 0.0, 0.006, Color(1.0, 0.92, 0.75))
		label.font_size = 96
	# Roof edge rails (the bridge joins the south edge at X -12..-8).
	var y := DECK
	_rail(pits, "RoofRailN", Vector3(PIT_X.x, y, PIT_Z.x + 0.15), Vector3(PIT_X.y, y, PIT_Z.x + 0.15))
	_rail(pits, "RoofRailS0", Vector3(-27.5, y, PIT_Z.y - 0.15), Vector3(BRIDGE_X.x, y, PIT_Z.y - 0.15))
	_rail(pits, "RoofRailS1", Vector3(BRIDGE_X.y, y, PIT_Z.y - 0.15), Vector3(8.5, y, PIT_Z.y - 0.15))
	# End landings and ramps down into the bowl.
	for spec in [[-27.5, -24.0], [5.0, 8.5]]:
		var x0: float = spec[0]
		var x1: float = spec[1]
		var west: bool = x0 < -20.0
		var outer := x0 if west else x1
		var inner := x1 if west else x0
		var o_in := 0.15 if west else -0.15
		_box(pits, "Landing%d" % int(x0), Vector3(x1 - x0, DECK, depth), Vector3((x0 + x1) * 0.5, DECK * 0.5, cz), _concrete())
		_rail(pits, "LandingRail%d" % int(x0), Vector3(outer + o_in, y, PIT_Z.x), Vector3(outer + o_in, y, PIT_Z.y - 0.3))
		_ramp_z(pits, "Ramp%d" % int(x0), x0, x1, PIT_Z.x, PIT_Z.x - 12.0, DECK)
		# The rails stop short of the foot, so the tilted rail never overhangs the floor.
		var foot := Vector3(0.0, DECK * RAIL_SHORT / 12.0, PIT_Z.x - 12.0 + RAIL_SHORT)
		_rail_sloped(pits, "RampRailO%d" % int(x0), Vector3(outer + o_in, DECK, PIT_Z.x), foot + Vector3(outer + o_in, 0.0, 0.0))
		_rail_sloped(pits, "RampRailI%d" % int(x0), Vector3(inner - o_in, DECK, PIT_Z.x), foot + Vector3(inner - o_in, 0.0, 0.0))
	# The roof sign.
	var sign_board := MeshInstance3D.new()
	sign_board.name = "SignBoard"
	sign_board.mesh = _box_mesh(Vector3(14.0, 1.4, 0.12), _mat("sign_board", Color(0.08, 0.08, 0.12), 0.5))
	sign_board.position = Vector3(-17.0, DECK + 1.9, PIT_Z.x + 0.6)
	pits.add_child(sign_board)
	_label(pits, "Sign", "THUNDER SPEEDWAY", Vector3(-17.0, DECK + 1.9, PIT_Z.x + 0.67), 0.0, 0.016, Color(1.0, 0.78, 0.25))
	_label(pits, "SignBack", "THUNDER SPEEDWAY", Vector3(-17.0, DECK + 1.9, PIT_Z.x + 0.53), 180.0, 0.016, Color(1.0, 0.78, 0.25))
	for x in [-23.5, -10.5]:
		_box(pits, "SignLeg%d" % int(x), Vector3(0.2, 1.2, 0.2), Vector3(x, DECK + 0.6, PIT_Z.x + 0.6), _steel())

	# The pit wall between the pit lane and the main straight (cover), gaps at
	# both ends and under the bridge.
	for run in [[-30.0, -14.0], [-6.0, 7.0]]:
		_box(pits, "PitWall%d" % int(run[0]), Vector3(run[1] - run[0], 1.05, 0.5), Vector3((run[0] + run[1]) * 0.5, 0.525, S_IN - 0.25), _concrete())
		var stripe := MeshInstance3D.new()
		stripe.name = "PitWallStripe%d" % int(run[0])
		stripe.mesh = _box_mesh(Vector3(run[1] - run[0], 0.16, 0.52), _stripe_red())
		stripe.position = Vector3((run[0] + run[1]) * 0.5, 0.95, S_IN - 0.25)
		pits.add_child(stripe)
	# Tool chests and a parked car in the bays (cover; each bay stays passable).
	_box(pits, "ToolChest0", Vector3(1.6, 1.1, 0.8), Vector3(-21.6, 0.55, -8.3), _mat("chest_red", Color(0.78, 0.14, 0.16), 0.4, 0.3))
	_box(pits, "ToolChest1", Vector3(1.6, 1.1, 0.8), Vector3(-5.0, 0.55, -8.3), _mat("chest_blue", Color(0.18, 0.36, 0.72), 0.4, 0.3))
	_box(pits, "ToolChest2", Vector3(0.8, 1.1, 1.6), Vector3(2.4, 0.55, -6.0), _mat("chest_red", Color(0.78, 0.14, 0.16), 0.4, 0.3))
	_car(pits, "BayCar", "speedway_car_a", Vector3(-13.8, 0, -6.2), 6.0)


## A ramp running along Z from z_top (at y0 + height) down to z_foot (y0),
## between x0 and x1: one wedge for the drawn slab and its collider.
func _ramp_z(parent: Node3D, ramp_name: String, x0: float, x1: float, z_top: float, z_foot: float, height: float, y0 := 0.0) -> void:
	var top: Array[Vector3] = [Vector3(x0, y0 + height, z_top), Vector3(x1, y0 + height, z_top), Vector3(x1, y0, z_foot), Vector3(x0, y0, z_foot)]
	var bottom: Array[Vector3] = [Vector3(x0, y0 - 0.2, z_top), Vector3(x1, y0 - 0.2, z_top), Vector3(x1, y0 - 0.2, z_foot), Vector3(x0, y0 - 0.2, z_foot)]
	_solid(parent, ramp_name, top, bottom, _concrete())


# ---------------------------------------------------------------------------
# Footbridge and the race-control tower
# ---------------------------------------------------------------------------

const BRIDGE_X := Vector2(-12.0, -8.0)
const TOWER_X := Vector2(-14.0, -6.0)


func _build_bridge_and_tower() -> void:
	var holder := Node3D.new()
	holder.name = "Bridge"
	geo.add_child(holder)
	var z0 := PIT_Z.y
	var z1 := STAND_Z.x
	var cx := (BRIDGE_X.x + BRIDGE_X.y) * 0.5
	_box(holder, "Deck", Vector3(BRIDGE_X.y - BRIDGE_X.x, 0.5, z1 - z0), Vector3(cx, DECK - 0.25, (z0 + z1) * 0.5), _concrete_dark())
	for side in [BRIDGE_X.x + 0.15, BRIDGE_X.y - 0.15]:
		_rail(holder, "Rail%d" % int(side), Vector3(side, DECK, z0), Vector3(side, DECK, z1))
	# A finish banner on both faces of the span over the track.
	for face in [-1.0, 1.0]:
		var banner := MeshInstance3D.new()
		banner.name = "Banner%d" % int(face)
		banner.mesh = _box_mesh(Vector3(0.04, 0.9, 9.0), _mat("banner", Color(0.95, 0.72, 0.16), 0.6))
		banner.position = Vector3(cx + face * 2.04, DECK - 0.75, 9.0)
		holder.add_child(banner)
		var text := _label(holder, "BannerText%d" % int(face), "FINISH", Vector3(cx + face * 2.07, DECK - 0.75, 9.0), 90.0 * face, 0.009, Color(0.08, 0.06, 0.1))
		text.font_size = 96
	for z in [S_IN - 0.25, S_OUT + WALL_T * 0.5]:
		for x in [BRIDGE_X.x + 0.4, BRIDGE_X.y - 0.4]:
			_column(holder, "Column%d_%d" % [int(x), int(z)], 0.28, DECK - 0.5, Vector3(x, 0, z))

	var tower := Node3D.new()
	tower.name = "RaceControl"
	geo.add_child(tower)
	var tz := Vector2(STAND_Z.x, BACK_Z)
	_box(tower, "Block", Vector3(TOWER_X.y - TOWER_X.x, DECK, tz.y - tz.x), Vector3((TOWER_X.x + TOWER_X.y) * 0.5, DECK * 0.5, (tz.x + tz.y) * 0.5), _concrete())
	var glass := MeshInstance3D.new()
	glass.name = "Windows"
	glass.mesh = _box_mesh(Vector3(TOWER_X.y - TOWER_X.x - 0.8, 1.3, 0.05), _mat("control_glass", Color(0.95, 0.75, 0.42), 0.2, 0.0, 1.6))
	glass.position = Vector3((TOWER_X.x + TOWER_X.y) * 0.5, 2.4, tz.x - 0.01)
	tower.add_child(glass)
	_label(tower, "Name", "RACE CONTROL", Vector3((TOWER_X.x + TOWER_X.y) * 0.5, 3.6, tz.x - 0.03), 180.0, 0.006, Color(1.0, 0.9, 0.7))
	# Roof rails: the front (either side of the bridge) and the sides above the stands.
	_rail(tower, "RoofFrontW", Vector3(TOWER_X.x, DECK, tz.x + 0.15), Vector3(BRIDGE_X.x, DECK, tz.x + 0.15))
	_rail(tower, "RoofFrontE", Vector3(BRIDGE_X.y, DECK, tz.x + 0.15), Vector3(TOWER_X.y, DECK, tz.x + 0.15))
	_rail(tower, "RoofSideW", Vector3(TOWER_X.x + 0.15, DECK, tz.x), Vector3(TOWER_X.x + 0.15, DECK, STAND_Z.y))
	_rail(tower, "RoofSideE", Vector3(TOWER_X.y - 0.15, DECK, tz.x), Vector3(TOWER_X.y - 0.15, DECK, STAND_Z.y))


# ---------------------------------------------------------------------------
# Grandstand: two sloped stands, the concourse, back wall with stairwells
# ---------------------------------------------------------------------------

func _build_grandstand() -> void:
	var stand := Node3D.new()
	stand.name = "Grandstand"
	geo.add_child(stand)
	var colours := [Color(0.75, 0.18, 0.2), Color(0.9, 0.9, 0.86), Color(0.2, 0.42, 0.78)]
	for spec in [[-30.0, TOWER_X.x], [TOWER_X.y, 10.0]]:
		var x0: float = spec[0]
		var x1: float = spec[1]
		# Collider: the slope and the concourse in one convex prism.
		var body := StaticBody3D.new()
		body.name = "Stand%d" % int(x0)
		stand.add_child(body)
		var shape := CollisionShape3D.new()
		shape.name = "CollisionShape3D"
		var convex := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for x in [x0, x1]:
			pts.append_array([Vector3(x, 0.0, STAND_Z.x), Vector3(x, DECK, STAND_Z.y), Vector3(x, DECK, BACK_Z), Vector3(x, -0.2, BACK_Z), Vector3(x, -0.2, STAND_Z.x)])
		convex.points = pts
		shape.shape = convex
		body.add_child(shape)
		# Drawn: painted concrete terraces whose step noses straddle the slope.
		var rows := 10
		var row_d := (STAND_Z.y - STAND_Z.x) / rows
		for r in rows:
			var z := STAND_Z.x + row_d * r
			var top := DECK * (r + 0.55) / rows
			var step := MeshInstance3D.new()
			step.name = "Terrace%02d" % r
			step.mesh = _box_mesh(Vector3(x1 - x0, top + 0.2, row_d), _mat("terrace%d" % (r % 3), colours[r % 3].darkened(0.3), 0.8))
			step.position = Vector3((x0 + x1) * 0.5, (top - 0.2) * 0.5, z + row_d * 0.5)
			body.add_child(step)
		var deck := MeshInstance3D.new()
		deck.name = "Concourse"
		deck.mesh = _box_mesh(Vector3(x1 - x0, DECK + 0.2, BACK_Z - STAND_Z.y), _concrete())
		deck.position = Vector3((x0 + x1) * 0.5, (DECK - 0.2) * 0.5, (STAND_Z.y + BACK_Z) * 0.5)
		body.add_child(deck)
	# End walls (the stand's sides) from the track wall to the back wall.
	for x in [-30.3, 10.3]:
		_box(stand, "EndWall%d" % int(x), Vector3(0.6, 9.0, BACK_Z + 0.6 - S_OUT), Vector3(x, 4.5, (S_OUT + BACK_Z + 0.6) * 0.5), _concrete_dark())
	# Back wall with two stairwell doors; the stairwell landings behind them.
	for run in [[-30.6, -23.0], [-21.0, 1.0], [3.0, 10.6]]:
		_box(stand, "BackWall%d" % int(run[0]), Vector3(run[1] - run[0], 9.0, 0.6), Vector3((run[0] + run[1]) * 0.5, 4.5, BACK_Z + 0.3), _concrete_dark())
	for dx in [-22.0, 2.0]:
		_box(stand, "Lintel%d" % int(dx), Vector3(2.0, 9.0 - DECK - 2.8, 0.6), Vector3(dx, DECK + 2.8 + (9.0 - DECK - 2.8) * 0.5, BACK_Z + 0.3), _concrete_dark())
		_box(stand, "Stairwell%d" % int(dx), Vector3(4.0, DECK, 6.6), Vector3(dx, DECK * 0.5, BACK_Z + 3.3), _concrete_dark())
		for sx in [-1.0, 1.0]:
			_box(stand, "StairWall%d_%d" % [int(dx), int(sx)], Vector3(0.4, 3.2, 6.0), Vector3(dx + sx * 2.2, DECK + 1.6, BACK_Z + 3.6), _concrete_dark())
		_box(stand, "StairBack%d" % int(dx), Vector3(4.8, 3.2, 0.4), Vector3(dx, DECK + 1.6, BACK_Z + 6.8), _concrete_dark())
		_label(stand, "Exit%d" % int(dx), "GATE %s" % ("A" if dx < 0.0 else "B"), Vector3(dx, DECK + 3.3, BACK_Z - 0.02), 180.0, 0.006, Color(0.4, 1.0, 0.55))
		_cordon(stand, "DoorCordon%d" % int(dx), Vector3(dx - 1.0, DECK, BACK_Z + 0.3), Vector3(dx + 1.0, DECK, BACK_Z + 0.3))
	# The canopy over the stands (out of reach: drawn only).
	var canopy := MeshInstance3D.new()
	canopy.name = "Canopy"
	canopy.mesh = _box_mesh(Vector3(41.0, 0.4, 13.0), _mat("canopy", Color(0.22, 0.23, 0.27), 0.6, 0.4))
	canopy.position = Vector3(-10.0, 11.0, 24.5)
	dressing.add_child(canopy)
	var fascia := MeshInstance3D.new()
	fascia.name = "Fascia"
	fascia.mesh = _box_mesh(Vector3(41.0, 1.0, 0.3), _mat("fascia", Color(0.85, 0.2, 0.22), 0.6))
	fascia.position = Vector3(-10.0, 10.8, 18.0)
	dressing.add_child(fascia)
	_label(dressing, "StandName", "THUNDER SPEEDWAY", Vector3(-10.0, 10.8, 17.83), 180.0, 0.02, Color(1.0, 0.93, 0.8))


# ---------------------------------------------------------------------------
# Tunnel under the back straight
# ---------------------------------------------------------------------------

func _build_tunnel() -> void:
	var t := Node3D.new()
	t.name = "Tunnel"
	geo.add_child(t)
	var x0 := TRENCH.x
	var x1 := TRENCH.y
	var cx := (x0 + x1) * 0.5
	# Ramp down from the bowl (Z -12), the floor under the straight, ramp up to the paddock.
	_ramp_z(t, "RampSouth", x0, x1, -12.0, -22.0, -TUNNEL_Y, TUNNEL_Y)
	_box(t, "Floor", Vector3(x1 - x0, 1.0, 14.0), Vector3(cx, TUNNEL_Y - 0.5, -29.0), _concrete_dark())
	_ramp_z(t, "RampNorth", x0, x1, -46.0, -36.0, -TUNNEL_Y, TUNNEL_Y)
	# Retaining walls the full length (top flush with the ground), the portal beams.
	for x in [x0 - 0.3, x1 + 0.3]:
		_box(t, "Retaining%d" % int(x), Vector3(0.6, -TUNNEL_Y + 0.2, 34.0), Vector3(x, (TUNNEL_Y - 0.2) * 0.5, -29.0), _concrete())
	for z in [N_IN + 0.2, N_OUT - WALL_T - 0.2]:
		_box(t, "PortalBeam%d" % int(z), Vector3(x1 - x0, 0.5, 0.4), Vector3(cx, -0.85, z), _mat("portal_beam", Color(0.9, 0.7, 0.15), 0.6))
	# Guard rails along the open trench edges.
	for spec in [[-24.0, -12.0], [-46.0, N_OUT - WALL_T]]:
		for x in [x0 - 0.15, x1 + 0.15]:
			_rail(t, "Rail%d_%d" % [int(x), int(spec[0])], Vector3(x, 0, spec[0]), Vector3(x, 0, spec[1]))
	# Sodium lamps along the tunnel.
	for z in [-26.0, -32.0]:
		var lamp := MeshInstance3D.new()
		lamp.name = "Lamp%d" % int(z)
		lamp.mesh = _box_mesh(Vector3(1.2, 0.12, 0.3), _mat("sodium", Color(1.0, 0.62, 0.25), 0.3, 0.0, 3.0))
		lamp.position = Vector3(cx, -0.66, z)
		dressing.add_child(lamp)
		var light := OmniLight3D.new()
		light.name = "LampLight%d" % int(z)
		light.light_color = Color(1.0, 0.6, 0.28)
		light.light_energy = 1.6
		light.omni_range = 7.0
		light.position = Vector3(cx, -1.2, z)
		dressing.add_child(light)
	_label(t, "SignS", "TUNNEL TO PADDOCK", Vector3(cx, -0.85, N_IN + 0.41), 0.0, 0.0045, Color(0.1, 0.08, 0.06))
	_label(t, "SignN", "TUNNEL TO INFIELD", Vector3(cx, -0.85, N_OUT - WALL_T - 0.41), 180.0, 0.0045, Color(0.1, 0.08, 0.06))


# ---------------------------------------------------------------------------
# Paddock: haulers, tyres, the fences and gates
# ---------------------------------------------------------------------------

func _build_paddock() -> void:
	var p := Node3D.new()
	p.name = "Paddock"
	geo.add_child(p)
	for spec in [[Vector3(-27.0, 0, -41.0), 90.0], [Vector3(6.0, 0, -40.5), -90.0]]:
		var pos: Vector3 = spec[0]
		_prop(p, "speedway_hauler", "Hauler%d" % int(pos.x), pos, spec[1])
		_collider(p, "HaulerBody%d" % int(pos.x), Vector3(12.0, 3.8, 2.6), pos + Vector3(0, 1.9, 0))
	# Paddock fences: north (with the two gates), west and east.
	var fences := Node3D.new()
	fences.name = "Fences"
	p.add_child(fences)
	for run in [[EDGE_W - 0.6, -31.0], [-27.0, 8.0], [12.0, 14.9]]:
		_fence_wall(fences, Vector3(run[0], 0, -50.3), Vector3(run[1], 0, -50.3))
	_fence_wall(fences, Vector3(EDGE_W - 0.3, 0, -50.0), Vector3(EDGE_W - 0.3, 0, N_OUT - WALL_T))
	_fence_wall(fences, Vector3(14.6, 0, -50.0), Vector3(14.6, 0, N_OUT - WALL_T))
	_cordon(fences, "GateW", Vector3(-31.0, 0, -50.3), Vector3(-27.0, 0, -50.3))
	_cordon(fences, "GateE", Vector3(8.0, 0, -50.3), Vector3(12.0, 0, -50.3))
	_tyres(p, Vector3(-11.0, 0, -38.0), 3, 0.0)
	_tyres(p, Vector3(-9.5, 0, -48.4), 3, 0.0)
	_car(p, "PaddockCar", "speedway_car_b", Vector3(-4.0, 0, -38.6), 70.0)


# ---------------------------------------------------------------------------
# West end: the straights run on into the dark; the infield's tyre wall
# ---------------------------------------------------------------------------

func _build_west_end() -> void:
	var w := Node3D.new()
	w.name = "WestEnd"
	geo.add_child(w)
	# Corridor walls beyond the play area (the straights' infield sides), the
	# infield fence between them, and the far ends.
	_fence_wall(w, Vector3(WEST, 0, S_IN - 0.3), Vector3(EDGE_W, 0, S_IN - 0.3))
	_fence_wall(w, Vector3(WEST, 0, N_IN + 0.3), Vector3(EDGE_W, 0, N_IN + 0.3))
	_fence_wall(w, Vector3(EDGE_W - 0.3, 0, N_IN + 0.6), Vector3(EDGE_W - 0.3, 0, S_IN - 0.6))
	_fence_wall(w, Vector3(WEST - 0.3, 0, S_IN - 0.6), Vector3(WEST - 0.3, 0, S_OUT + WALL_T))
	_fence_wall(w, Vector3(WEST - 0.3, 0, N_OUT - WALL_T), Vector3(WEST - 0.3, 0, N_IN + 0.6))
	# Tyre wall along the infield's west fence (cover).
	for z in [-20.0, -14.0, -8.0]:
		_tyres(w, Vector3(EDGE_W + 0.9, 0, z), 3, 90.0)
	# Wrecks across the straights' mouths (cover, gaps to run through).
	_car(w, "MouthCarS", "speedway_car_burnt", Vector3(-29.5, 0, 6.6), 104.0)
	_car(w, "MouthCarN", "speedway_car_b", Vector3(-29.0, 0, -30.8), 72.0)
	_fire(w, Vector3(-29.5, 0.6, 6.6), 1.0)
	# Cordons where zombies come in.
	_cordon(w, "CordonS", Vector3(EDGE_W, 0, S_IN), Vector3(EDGE_W, 0, S_OUT))
	_cordon(w, "CordonN", Vector3(EDGE_W, 0, N_OUT), Vector3(EDGE_W, 0, N_IN))


# ---------------------------------------------------------------------------
# East gate: an access ramp from outside up to the top of the banking
# ---------------------------------------------------------------------------

func _build_east_gate() -> void:
	var e := Node3D.new()
	e.name = "EastGate"
	geo.add_child(e)
	var x0 := TURN_C.x + R_OUT + WALL_T
	# A flat landing level with the track's top edge (no step where they
	# meet), then the ramp down to the service road.
	var landing := x0 + 1.0
	var foot := x0 + 8.0
	var top: Array[Vector3] = [Vector3(x0 - WALL_T, BANK, -12.0), Vector3(x0 - WALL_T, BANK, -8.0), Vector3(landing, BANK, -8.0), Vector3(landing, BANK, -12.0)]
	var bottom: Array[Vector3] = []
	for v in top:
		bottom.append(Vector3(v.x, -0.2, v.z))
	_solid(e, "AccessLanding", top, bottom, _concrete_dark())
	top = [Vector3(landing, BANK, -12.0), Vector3(landing, BANK, -8.0), Vector3(foot, 0.0, -8.0), Vector3(foot, 0.0, -12.0)]
	bottom = []
	for v in top:
		bottom.append(Vector3(v.x, -0.2, v.z))
	_solid(e, "AccessRamp", top, bottom, _concrete_dark())
	var run := foot - landing
	for z in [-12.2, -7.8]:
		_rail(e, "LandingRail%d" % int(z), Vector3(x0 - 0.3, BANK, z), Vector3(landing, BANK, z))
		_rail_sloped(e, "RampRail%d" % int(z), Vector3(landing, BANK, z), Vector3(foot - RAIL_SHORT, BANK * RAIL_SHORT / run, z))
	var a := _turn_point(R_OUT, -6.0)
	var b := _turn_point(R_OUT, 6.0)
	_cordon(e, "Cordon", Vector3(a.x, BANK, a.z), Vector3(b.x, BANK, b.z))


# ---------------------------------------------------------------------------
# The bowl: wrecks, tyres and the burning pile
# ---------------------------------------------------------------------------

func _build_bowl() -> void:
	var b := Node3D.new()
	b.name = "Bowl"
	geo.add_child(b)
	# The burning pile at the heart of the bowl.
	_car(b, "PileA", "speedway_car_burnt", Vector3(-3.0, 0, -17.0), 30.0)
	_car(b, "PileB", "speedway_car_burnt", Vector3(-0.2, 0, -19.4), -62.0)
	_fire(b, Vector3(-2.6, 0.9, -17.4), 1.5)
	_fire(b, Vector3(-0.4, 0.8, -19.6), 1.0)
	# Derby cars where they stopped.
	_car(b, "CarW", "speedway_car_a", Vector3(-26.0, 0, -15.5), 125.0)
	_car(b, "CarMid", "speedway_car_b", Vector3(-9.0, 0, -20.6), -18.0)
	_car(b, "CarE", "speedway_car_a", Vector3(10.0, 0, -15.0), 80.0)
	_car(b, "TurnCar", "speedway_car_burnt", Vector3(20.0, 0, -4.0), 15.0)
	_fire(b, Vector3(20.2, 0.6, -4.2), 1.1)
	_car(b, "TrackCarS", "speedway_car_b", Vector3(-20.0, 0, 9.6), 96.0)
	_car(b, "TrackCarN", "speedway_car_burnt", Vector3(2.0, 0, -28.2), -80.0)
	_fire(b, Vector3(2.0, 0.6, -28.2), 1.2)
	# Tyre stacks.
	for spec in [[Vector3(-21.0, 0, -21.0), 0.0], [Vector3(4.6, 0, -13.0), 90.0], [Vector3(21.0, 0, -15.5), 30.0], [Vector3(-8.0, 0, -13.0), 0.0],
			[Vector3(14.0, 0, 9.0), 0.0], [Vector3(-27.0, 0, -27.2), 90.0]]:
		_tyres(b, spec[0], 2, spec[1])


## A derby car (one of the speedway_car models) with colliders fitted to its body.
func _car(parent: Node3D, car_name: String, model: String, pos: Vector3, yaw: float) -> void:
	var holder := StaticBody3D.new()
	holder.name = car_name
	holder.position = pos
	holder.rotation.y = deg_to_rad(yaw)
	parent.add_child(holder)
	var m := _instance(model)
	m.name = "Model"
	holder.add_child(m)
	var lift := 0.2 if model.ends_with("burnt") else 0.36
	# Body (bonnet to boot) and the cabin.
	var shape := CollisionShape3D.new()
	shape.name = "Body"
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, lift + 0.62, 4.5)
	shape.shape = box
	shape.position = Vector3(0, (lift + 0.62) * 0.5, 0)
	holder.add_child(shape)
	var cab := CollisionShape3D.new()
	cab.name = "Cabin"
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(1.4, 0.52, 1.8)
	cab.shape = cbox
	cab.position = Vector3(0, lift + 0.66 + 0.26, -0.35)
	holder.add_child(cab)


## A row of `count` tyre stacks (cover), 0.74 m apart, the row turned by yaw.
func _tyres(parent: Node3D, pos: Vector3, count: int, yaw: float) -> void:
	var dir := Vector3(cos(deg_to_rad(yaw)), 0, -sin(deg_to_rad(yaw)))
	for k in count:
		var p := pos + dir * (k - (count - 1) * 0.5) * 0.74
		var body := _post(parent, "Tyres%d" % parent.get_child_count(), 0.43, 1.05, p)
		var m := _instance("speedway_tyre_stack")
		m.name = "Model"
		m.position = Vector3(0, -0.525, 0)
		m.rotation.y = float(k) * 0.7
		body.add_child(m)


func _fire(parent: Node3D, pos: Vector3, size: float, with_light := true) -> void:
	var f: Node3D = (load("res://scenes/props/city_fire.tscn") as PackedScene).instantiate()
	f.name = "Fire%d" % parent.get_child_count()
	f.set("size", size)
	f.set("with_light", with_light)
	f.set("light_energy", 2.6)
	f.set("light_range", 8.0)
	dressing.add_child(f)
	f.position = pos


# ---------------------------------------------------------------------------
# Station, portal and the exit lights
# ---------------------------------------------------------------------------

func _build_station_and_portal() -> void:
	var station: Node3D = (load("res://scenes/props/city_station.tscn") as PackedScene).instantiate()
	station.name = "LoadoutStation"
	geo.add_child(station)
	station.position = STATION_POS
	# The container's roof sign belongs to Ashfall City: a speedway board covers it.
	var board := MeshInstance3D.new()
	board.name = "PitStopBoard"
	board.mesh = _box_mesh(Vector3(4.6, 0.9, 0.1), _mat("pit_board", Color(0.07, 0.06, 0.08), 0.6, 0.2))
	board.position = STATION_POS + Vector3(0, 3.45, 1.33)
	dressing.add_child(board)
	var trim := MeshInstance3D.new()
	trim.name = "PitStopTrim"
	trim.mesh = _box_mesh(Vector3(4.7, 0.06, 0.12), _mat("pit_trim", Color(1.0, 0.55, 0.12), 0.4, 0.0, 2.4))
	for y in [3.03, 3.87]:
		var t := trim.duplicate() as MeshInstance3D
		t.name = "PitStopTrim%d" % int(y * 100)
		t.position = STATION_POS + Vector3(0, y, 1.34)
		dressing.add_child(t)
	trim.free()
	_label(dressing, "PitStopSign", "PIT STOP", STATION_POS + Vector3(0, 3.45, 1.39), 0.0, 0.0045, Color(1.0, 0.8, 0.3))

	var portal: Node3D = (load("res://scenes/props/portal.tscn") as PackedScene).instantiate()
	portal.name = "Portal"
	geo.add_child(portal)
	portal.position = PORTAL_POS
	for x in [-2.6, 2.6]:
		_prop(dressing, "speedway_flag", "ExitFlag%d" % int(x), PORTAL_POS + Vector3(x, 0, 1.6), 0.0)

	var lights := Node3D.new()
	lights.name = "ExitLights"
	level.add_child(lights)
	var route: Array[Vector3] = [Vector3(-6.0, 0, 0.2), Vector3(-13.5, 0, -1.2), Vector3(-14.5, 0, -10.0), Vector3(-15.5, 0, -12.4),
		Vector3(-15.5, TUNNEL_Y, -22.0), Vector3(-15.5, TUNNEL_Y, -36.0), Vector3(-15.5, 0, -45.6), Vector3(-8.0, 0, -45.6)]
	var strip := BoxMesh.new()
	strip.size = Vector3(1.3, 0.04, 0.24)
	var light_script: Script = load("res://scripts/props/exit_light.gd")
	var order := 0
	for k in route.size() - 1:
		var a := route[k]
		var b := route[k + 1]
		var n := maxi(1, int(a.distance_to(b) / 2.4))
		var d := b - a
		var slope := atan2(d.y, Vector2(d.x, d.z).length())
		for s in n:
			var p := a.lerp(b, float(s) / n)
			var mi := MeshInstance3D.new()
			mi.name = "ExitLight%02d" % order
			mi.mesh = strip
			mi.position = p + Vector3(0, 0.05, 0)
			mi.rotation = Vector3(slope, atan2(d.x, d.z), 0.0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_script(light_script)
			mi.set("order", order)
			lights.add_child(mi)
			order += 1


# ---------------------------------------------------------------------------
# Paint: kerbs, the start/finish line
# ---------------------------------------------------------------------------

func _build_paint() -> void:
	var paint := Node3D.new()
	paint.name = "Paint"
	dressing.add_child(paint)
	var red: Array[Transform3D] = []
	var white: Array[Transform3D] = []
	var k := 0
	# Kerbs on the inside of the back straight and round the turn.
	var x := WEST
	while x < 14.0:
		(red if k % 2 == 0 else white).append(Transform3D(Basis(), Vector3(x + 0.5, 0.03, N_IN - 0.3)))
		x += 1.0
		k += 1
	var steps := 66
	for i in steps:
		var phi := -90.0 + 180.0 * (i + 0.5) / steps
		var p := _turn_point(R_IN - 0.3, phi, 0.03)
		var basis := Basis(Vector3.UP, -deg_to_rad(phi) - PI * 0.5) * Basis.from_scale(Vector3(R_IN * PI / steps, 1.0, 1.0))
		(red if i % 2 == 0 else white).append(Transform3D(basis, p))
	_kerb_set(paint, "KerbRed", red, Color(0.85, 0.16, 0.18))
	_kerb_set(paint, "KerbWhite", white, Color(0.92, 0.92, 0.9))
	# Chequered start/finish line under the bridge.
	_floor(paint, "StartLineDark", Rect2(-10.5, S_IN, 1.0, S_OUT - S_IN), 0.018, _mat("line_dark", Color(0.06, 0.06, 0.07), 0.7))
	var squares: Array[Transform3D] = []
	for i in 20:
		for j in 2:
			if (i + j) % 2 == 0:
				squares.append(Transform3D(Basis(), Vector3(-10.25 + j * 0.5, 0.024, S_IN + 0.25 + i * 0.5)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _box_mesh(Vector3(0.5, 0.01, 0.5), _mat("line_white", Color(0.9, 0.9, 0.88), 0.7))
	mm.instance_count = squares.size()
	for i in squares.size():
		mm.set_instance_transform(i, squares[i])
	var node := MultiMeshInstance3D.new()
	node.name = "StartLine"
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint.add_child(node)
	_label(paint, "TrackName", "DERBY", Vector3(-24.0, 0.03, 9.0), 90.0, 0.03, Color(0.95, 0.9, 0.85, 0.55), true)


func _kerb_set(parent: Node3D, set_name: String, transforms: Array[Transform3D], color: Color) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _box_mesh(Vector3(1.0, 0.05, 0.6), _mat("kerb_" + set_name, color, 0.6))
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.name = set_name
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


# ---------------------------------------------------------------------------
# Floodlights
# ---------------------------------------------------------------------------

func _build_lights() -> void:
	var lights := Node3D.new()
	lights.name = "Floodlights"
	geo.add_child(lights)
	# [mast base, the point its lamps aim at]
	var masts := [
		[Vector3(-32.6, 0, -22.4), Vector3(-12, 0, -12)],
		[TURN_C + Vector3(cos(deg_to_rad(-40.0)), 0, sin(deg_to_rad(-40.0))) * 28.0, Vector3(22, 0, -14)],
		[Vector3(-32.6, 0, 2.6), Vector3(-10, 0, 8)],
		[Vector3(13.2, 0, -36.4), Vector3(-4, 0, -43)],
	]
	for i in masts.size():
		var base: Vector3 = masts[i][0]
		var aim: Vector3 = masts[i][1]
		var flat := aim - base
		var body := _post(lights, "Mast%d" % i, 0.8, 16.0, base)
		var m := _instance("speedway_floodlight")
		m.name = "Model"
		m.position = Vector3(0, -8.0, 0)
		m.rotation.y = atan2(flat.x, flat.z)
		body.add_child(m)
		var spot := SpotLight3D.new()
		spot.name = "Flood%d" % i
		var head := base + Vector3(0, 17.0, 0)
		spot.transform = Transform3D(Basis.looking_at((aim - head).normalized(), Vector3.UP), head)
		spot.light_color = Color(1.0, 0.95, 0.85)
		spot.light_energy = 6.0
		spot.spot_range = 48.0
		spot.spot_angle = 48.0
		spot.spot_attenuation = 0.6
		spot.shadow_enabled = false
		dressing.add_child(spot)
	# Stand floodlights under the canopy fascia, over the main straight.
	for x in [-24.0, -10.0, 4.0]:
		var spot := SpotLight3D.new()
		spot.name = "StandFlood%d" % int(x)
		var head := Vector3(x, 10.2, 18.4)
		spot.transform = Transform3D(Basis.looking_at((Vector3(x, 0, 6) - head).normalized(), Vector3.UP), head)
		spot.light_color = Color(1.0, 0.92, 0.78)
		spot.light_energy = 3.5
		spot.spot_range = 26.0
		spot.spot_angle = 50.0
		dressing.add_child(spot)
		var lamp := MeshInstance3D.new()
		lamp.name = "StandLamp%d" % int(x)
		lamp.mesh = _box_mesh(Vector3(2.4, 0.5, 0.2), _mat("lamp_glow", Color(1.0, 0.95, 0.82), 0.3, 0.0, 5.0))
		lamp.position = head + Vector3(0, 0, -0.2)
		dressing.add_child(lamp)


# ---------------------------------------------------------------------------
# Backdrop: the rest of the speedway in the dark, distant fires
# ---------------------------------------------------------------------------

func _build_backdrop() -> void:
	var bd := Node3D.new()
	bd.name = "Backdrop"
	dressing.add_child(bd)
	for spec in [[Vector3(-70, 6, -10), Vector3(8, 12, 60)], [Vector3(60, 5, -10), Vector3(6, 10, 50)], [Vector3(-10, 6, -75), Vector3(70, 12, 6)]]:
		var mi := MeshInstance3D.new()
		mi.name = "FarStand%d" % bd.get_child_count()
		mi.mesh = _box_mesh(spec[1], _mat("far_stand", Color(0.08, 0.08, 0.1), 0.9))
		mi.position = spec[0]
		bd.add_child(mi)
	var lit: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 2525
	for i in 60:
		var p := Vector3.ZERO
		match i % 3:
			0: p = Vector3(-65.9, rng.randf_range(4, 10), rng.randf_range(-35, 18))
			1: p = Vector3(56.9, rng.randf_range(3, 8), rng.randf_range(-30, 12))
			_: p = Vector3(rng.randf_range(-40, 22), rng.randf_range(4, 10), -71.9)
		lit.append(Transform3D(Basis(), p))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _box_mesh(Vector3(0.9, 0.5, 0.9), _mat("far_window", Color(1.0, 0.66, 0.3), 0.5, 0.0, 2.5))
	mm.instance_count = lit.size()
	for i in lit.size():
		mm.set_instance_transform(i, lit[i])
	var node := MultiMeshInstance3D.new()
	node.name = "FarWindows"
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bd.add_child(node)
	for p in [Vector3(-58, 0, 20), Vector3(48, 0, -40), Vector3(-30, 0, -66)]:
		_fire(bd, p, 2.4, false)


# ---------------------------------------------------------------------------
# Markers and the player-only walls
# ---------------------------------------------------------------------------

func _build_markers() -> void:
	var start := Marker3D.new()
	start.name = "PlayerSpawn"
	start.position = Vector3(5.0, 0.1, 1.0)
	start.rotation.y = deg_to_rad(80.0)
	start.add_to_group("player_spawn", true)
	level.add_child(start)

	var spawns := Node3D.new()
	spawns.name = "EnemySpawns"
	level.add_child(spawns)
	var points := {
		"SpawnWestMain": [Vector3(-42.0, 0.1, 9.0), -90.0],
		"SpawnWestBack": [Vector3(-42.0, 0.1, -29.0), -90.0],
		"SpawnEastGate": [Vector3(TURN_C.x + R_OUT + 10.5, 0.1, -10.0), 90.0],
		"SpawnGateA": [Vector3(-22.0, DECK + 0.1, BACK_Z + 4.6), 0.0],
		"SpawnGateB": [Vector3(2.0, DECK + 0.1, BACK_Z + 4.6), 0.0],
		"SpawnPaddockW": [Vector3(-29.0, 0.1, -56.0), 180.0],
		"SpawnPaddockE": [Vector3(10.0, 0.1, -56.0), 180.0],
	}
	for point_name in points:
		var m := Marker3D.new()
		m.name = point_name
		m.position = points[point_name][0]
		m.rotation.y = deg_to_rad(points[point_name][1])
		m.add_to_group("enemy_spawn", true)
		spawns.add_child(m)

	# Player-only walls (layer 5), each on a drawn cordon.
	var pw := Node3D.new()
	pw.name = "PlayerWalls"
	level.add_child(pw)
	var h := 3.0
	_player_block(pw, "WestMain", Vector3(0.3, h, S_OUT - S_IN), Vector3(EDGE_W, h * 0.5, (S_IN + S_OUT) * 0.5))
	_player_block(pw, "WestBack", Vector3(0.3, h, N_IN - N_OUT), Vector3(EDGE_W, h * 0.5, (N_IN + N_OUT) * 0.5))
	var a := _turn_point(R_OUT, -6.0)
	var b := _turn_point(R_OUT, 6.0)
	_player_block(pw, "EastGate", Vector3(0.3, h, a.distance_to(b)), Vector3((a.x + b.x) * 0.5, BANK + h * 0.5, (a.z + b.z) * 0.5))
	for d in [-22.0, 2.0]:
		_player_block(pw, "Door%d" % int(d), Vector3(2.0, h, 0.3), Vector3(d, DECK + h * 0.5, BACK_Z + 0.3))
	for g in [-29.0, 10.0]:
		_player_block(pw, "PaddockGate%d" % int(g), Vector3(4.0, h, 0.3), Vector3(g, h * 0.5, -50.3))


## Hazard-tape cordon from a to b (on the floor at a.y): posts and three
## tapes, drawing the player-only wall that the zombies walk through.
func _cordon(parent: Node3D, cordon_name: String, a: Vector3, b: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = cordon_name
	parent.add_child(holder)
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var length := flat.length()
	var yaw := atan2(-flat.z, flat.x)
	var count := maxi(2, int(ceil(length / 2.5)) + 1)
	var tape := _mat("tape", Color(1.0, 0.78, 0.1), 0.5, 0.0, 0.6)
	var post_mat := _mat("cordon_post", Color(0.15, 0.15, 0.17), 0.5)
	for k in count:
		var post := MeshInstance3D.new()
		post.name = "Post%02d" % k
		post.mesh = _box_mesh(Vector3(0.12, 1.9, 0.12), post_mat)
		post.position = a.lerp(b, float(k) / (count - 1)) + Vector3(0, 0.95, 0)
		holder.add_child(post)
	for y in [0.35, 1.0, 1.65]:
		var strip := MeshInstance3D.new()
		strip.name = "Tape%d" % int(y * 100)
		strip.mesh = _box_mesh(Vector3(length, 0.12, 0.03), tape)
		strip.position = (a + b) * 0.5 + Vector3(0, y, 0)
		strip.rotation.y = yaw
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(strip)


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
	mesh.region_min_size = 8.0
	# From the tunnel floor to the decks; wall, hauler and fence tops stay out.
	mesh.filter_baking_aabb = AABB(Vector3(-64, TUNNEL_Y - 0.5, -64), Vector3(128, DECK + 1.1 - TUNNEL_Y, 116))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, region)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	var before := mesh.get_polygon_count()
	region.navigation_mesh = _largest_island(mesh)
	print("build_demolition_derby: navmesh polygons = %d (dropped %d on prop tops)" % [region.navigation_mesh.get_polygon_count(),
		before - region.navigation_mesh.get_polygon_count()])


## Keeps only the largest connected set of polygons (drops unreachable tops).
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
				var a := _find(parent, i)
				var b := _find(parent, owner_of[v])
				parent[a] = b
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
		var poly := mesh.get_polygon(i)
		var mapped := PackedInt32Array()
		for v in poly:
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

func _box_mesh(size: Vector3, material: Material) -> BoxMesh:
	var key := "%s|%s" % [size, material.get_instance_id()]
	if _meshes.has(key):
		return _meshes[key]
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	_meshes[key] = mesh
	return mesh


## Visible box with matching collision.
func _box(parent: Node3D, box_name: String, size: Vector3, pos: Vector3, material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = box_name
	body.position = pos
	parent.add_child(body)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = _box_mesh(size, material)
	body.add_child(mi)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	return body


## A six-sided solid from its four top corners and the four below them,
## drawn and colliding with the same points (ramps, wedges).
func _solid(parent: Node3D, solid_name: String, top: Array[Vector3], bottom: Array[Vector3], material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = solid_name
	parent.add_child(body)
	var centre := Vector3.ZERO
	for v in top + bottom:
		centre += v / 8.0
	var faces := [[top[0], top[1], top[2], top[3]], [bottom[3], bottom[2], bottom[1], bottom[0]]]
	for i in 4:
		var j := (i + 1) % 4
		faces.append([top[i], bottom[i], bottom[j], top[j]])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in faces:
		_add_face(st, f, centre)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = st.commit()
	mi.material_override = material
	body.add_child(mi)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var convex := ConvexPolygonShape3D.new()
	convex.points = PackedVector3Array(top + bottom)
	shape.shape = convex
	body.add_child(shape)
	return body


## Adds quad f (four corners in order round it) facing away from `centre`
## (Godot front faces wind clockwise), with a flat normal.
func _add_face(st: SurfaceTool, f: Array, centre: Vector3) -> void:
	var a: Vector3 = f[0]
	var b: Vector3 = f[1]
	var c: Vector3 = f[2]
	var d: Vector3 = f[3]
	var n := (b - a).cross(c - a)
	if n.length() < 1e-6:
		n = (c - a).cross(d - a)
	if n.length() < 1e-6:
		return
	var outward := (a + b + c + d) / 4.0 - centre
	if n.dot(outward) > 0.0:
		var t := b
		b = d
		d = t
		n = -n
	var normal := -n.normalized()
	for v in [a, b, c, a, c, d]:
		st.set_normal(normal)
		st.add_vertex(v)


## A railing (painted top rail, mid rail, kick plate, posts) from a to b
## standing on a.y, with a collider of its full height.
func _rail(parent: Node3D, rail_name: String, a: Vector3, b: Vector3) -> void:
	_rail_sloped(parent, rail_name, a, b)


## A railing that may slope (ramp sides): a and b are its foot at each end.
func _rail_sloped(parent: Node3D, rail_name: String, a: Vector3, b: Vector3) -> void:
	var length := a.distance_to(b)
	if length < 0.3:
		return
	var body := StaticBody3D.new()
	body.name = rail_name
	parent.add_child(body)
	var dir := (b - a).normalized()
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	var yaw := atan2(-flat.z, flat.x)
	var pitch := asin(clampf(dir.y, -1.0, 1.0))
	body.position = (a + b) * 0.5
	body.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = Vector3(length, 1.1, 0.22)
	shape.shape = box
	shape.position.y = 0.55
	body.add_child(shape)
	var paint := _mat("rail_paint", Color(0.95, 0.7, 0.12), 0.5, 0.3)
	for spec in [[1.06, 0.07, paint], [0.58, 0.05, _steel()], [0.08, 0.16, _steel()]]:
		var bar := MeshInstance3D.new()
		bar.name = "Bar%d" % int(spec[0] * 100)
		bar.mesh = _box_mesh(Vector3(length, spec[1], 0.06), spec[2])
		bar.position.y = spec[0]
		body.add_child(bar)
	var count := maxi(1, int(ceil(length / 1.6)))
	for k in count + 1:
		var post := MeshInstance3D.new()
		post.name = "Post%02d" % k
		post.mesh = _box_mesh(Vector3(0.06, 1.1, 0.06), _steel())
		post.position = Vector3(-length * 0.5 + length * k / count, 0.55, 0)
		body.add_child(post)


## Invisible player-only collider (physics layer 5: zombies, bullets and the
## navmesh ignore it).
func _player_block(parent: Node3D, block_name: String, size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = block_name
	body.collision_layer = 16
	body.collision_mask = 0
	body.position = pos
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	return body


## Upright cylinder collider (posts, masts, tyre stacks): zombies slide off it.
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


## A drawn concrete column with its collider.
func _column(parent: Node3D, column_name: String, radius: float, height: float, base: Vector3) -> void:
	var body := _post(parent, column_name, radius, height, base)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 12
	cyl.material = _concrete()
	mi.mesh = cyl
	body.add_child(mi)


## A drawn red gate post with its collider.
func _post_drawn(parent: Node3D, post_name: String, radius: float, height: float, base: Vector3) -> void:
	var body := _post(parent, post_name, radius, height, base)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 10
	cyl.material = _mat("gate_post", Color(0.85, 0.16, 0.18), 0.5, 0.3)
	mi.mesh = cyl
	body.add_child(mi)


## Invisible collision box (for props whose art comes from a .glb).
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


## A Label3D sign facing +Z turned by yaw (or lying face up on the floor).
func _label(parent: Node3D, label_name: String, text: String, pos: Vector3, yaw: float, pixel: float, color: Color, flat := false) -> Label3D:
	var l := Label3D.new()
	l.name = label_name
	l.text = text
	l.font = load("res://art/fonts/LilitaOne-Regular.ttf")
	l.font_size = 128
	l.pixel_size = pixel
	l.modulate = color
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.position = pos
	l.rotation = Vector3(-PI * 0.5 if flat else 0.0, deg_to_rad(yaw), 0)
	parent.add_child(l)
	return l


func _instance(model: String) -> Node3D:
	return (load(MODELS + model + ".glb") as PackedScene).instantiate()


## Instances art/models/<model>.glb at a position and yaw.
func _prop(parent: Node3D, model: String, prop_name: String, pos: Vector3, yaw_degrees: float) -> Node3D:
	var node := _instance(model)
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
