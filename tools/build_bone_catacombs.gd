extends SceneTree
## Generator for World 16 "The Undercroft" / level "Bone Catacombs".
##
## Rebuilds scenes/levels/bone_catacombs.tscn: the catacombs under the
## fairground. Five linked spaces on three heights, every one with its own
## light so the player always knows where they are:
##
##   - the Ossuary Hall (centre, warm candlelight): the station, skull-lined
##     walls, a U of galleries 3.5 m up (west, east and a bridge over the north
##     door) reached by two stairs in the hall, a high door to the crypt stair
##     and a high door to the cavern ledge;
##   - the Collapsed Crypt (north, pale green): sarcophagi, columns, rubble,
##     the stair up to the bridge, two tomb doors (entrances);
##   - the Mushroom Cavern (east, teal and violet): 1.5 m below the hall, giant
##     glowing mushrooms, rock spires, the ledge stair down from the high door,
##     three tunnels (entrances);
##   - the Underground Canal (west, cold blue): a canal in a parapeted channel
##     with two bridges, towpaths both sides, two sluice tunnels (entrances);
##   - the Candle Shrine (south, warm): pews and candle racks, the altar and
##     the exit portal; side passages to the canal and the cavern.
##
## Passages crypt-canal, crypt-cavern, shrine-canal and shrine-cavern close
## the loops, so every space has two ways in and the horde flanks.
##
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/build_bone_catacombs.gd
##
## Run it with a renderer (not --headless): the headless renderer keeps no
## MultiMesh instance data, so the repeated props would save empty.
##
## NOTE: running this overwrites hand edits made to bone_catacombs.tscn.
##
## Layout (metres, top view; -Z = north; hall floor at y 0):
##   - Hall x -14..14, z -12..12; galleries y 3.5 (x -14..-10 and 10..14,
##     z -12..6; bridge z -12..-9); stairs down to x +-3.6 at z 4.8.
##   - Crypt x -12..12, z -30..-12. Cavern x 14..42, z -24..18, floor y -1.5.
##   - Canal x -42..-14, z -24..18; channel x -31..-26; bridges at z -10, 8.
##   - Shrine x -10..10, z 12..30; portal at z 28.4.

const OUT_PATH := "res://scenes/levels/bone_catacombs.tscn"
const MODELS := "res://art/models/"
const TEXTURES := "res://art/textures/"
const KIT := "under_kit"

const GALLERY_Y := 3.5
const CAVE_Y := -1.5
const HALL := Rect2(-14.0, -12.0, 28.0, 24.0)
const CRYPT := Rect2(-12.0, -30.0, 24.0, 18.0)
const CAVE := Rect2(14.0, -24.0, 28.0, 42.0)
const CANAL := Rect2(-42.0, -24.0, 28.0, 42.0)
const SHRINE := Rect2(-10.0, 12.0, 20.0, 18.0)
const CHANNEL := Vector2(-31.0, -26.0)
const BRIDGES := [-10.0, 8.0]
const STATION := Vector3(0.0, 0.0, -1.0)
const PORTAL := Vector3(0.0, 0.0, 28.4)
const WALL_T := 1.0

var level: Node3D
var geo: Node3D          # collidable geometry (navmesh source)
var dressing: Node3D     # non-colliding scenery
var lights: Node3D
var _materials := {}
var _boxes := {}
var _light_count := 0
var _kits := {}
var _rows := {}          # kit mesh name -> Array[Transform3D] (one MultiMesh each)


func _initialize() -> void:
	level = Node3D.new()
	level.name = "BoneCatacombs"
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
	lights = Node3D.new()
	lights.name = "Lights"
	level.add_child(lights)

	_build_hall()
	_build_galleries()
	_build_crypt()
	_build_cavern()
	_build_canal()
	_build_shrine()
	_build_passages()
	_build_station()
	_build_exit()
	_build_markers()
	_finish_rows()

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
	print("build_bone_catacombs: saved %s (error %d), %d omni lights" % [OUT_PATH, err, _light_count])
	level.free()
	quit(0 if err == OK else 1)


# ---------------------------------------------------------------------------
# Environment: no sky underground; a cool ambient fill keeps every space
# readable, the warm and glowing lights give each its colour
# ---------------------------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.04, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.55, 0.74)
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.4
	env.tonemap_exposure = 1.12
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.1, 0.18)
	env.fog_density = 0.008
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	level.add_child(we)
	# A soft key from above (light through the fairground's grates): no
	# shadows, since the vaults would shade everything.
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.transform = Transform3D(Basis.looking_at(Vector3(0.3, -1.0, 0.45).normalized(), Vector3.UP), Vector3(0, 30, 0))
	sun.light_color = Color(0.72, 0.74, 1.0)
	sun.light_energy = 0.42
	sun.shadow_enabled = false
	level.add_child(sun)


# ---------------------------------------------------------------------------
# The Ossuary Hall
# ---------------------------------------------------------------------------

func _build_hall() -> void:
	var hall := Node3D.new()
	hall.name = "OssuaryHall"
	geo.add_child(hall)
	var h := 9.5
	_floor(hall, "HallFloor", HALL, 0.0, _textured("floor", "faire_cobble", 0.25, 0.9, Color(0.78, 0.74, 0.8)))
	_ceiling("HallVault", HALL, h)
	var wall := _wall_mat()
	# North wall: the crypt door (x -3..3, 3 m), the high door to the crypt stair (x 6..8.5).
	_wall_x(hall, "HallN", -12.0, [[-14.5, -3.0], [3.0, 6.0], [8.5, 14.5]], h, wall)
	_lintel_x(hall, "HallNDoor", -12.0, -3.0, 3.0, 3.0, h, wall)
	_lintel_x(hall, "HallNHighLow", -12.0, 6.0, 8.5, 0.0, GALLERY_Y, wall)
	_lintel_x(hall, "HallNHigh", -12.0, 6.0, 8.5, GALLERY_Y + 2.8, h, wall)
	# South wall: the shrine door (x -3.5..3.5, 4.5 m).
	_wall_x(hall, "HallS", 12.0, [[-14.5, -3.5], [3.5, 14.5]], h, wall)
	_lintel_x(hall, "HallSDoor", 12.0, -3.5, 3.5, 4.5, h, wall)
	# West wall: two doors to the canal towpath.
	_wall_z(hall, "HallW", -14.0, [[-11.5, -8.0], [-4.0, 7.5], [10.5, 11.5]], h, wall)
	_lintel_z(hall, "HallWDoorN", -14.0, -8.0, -4.0, 3.0, h, wall)
	_lintel_z(hall, "HallWDoorS", -14.0, 7.5, 10.5, 3.0, h, wall)
	# East wall: the high door to the cavern ledge, the wide cavern opening.
	_wall_z(hall, "HallE", 14.0, [[-11.5, -10.0], [-7.5, -2.0], [4.0, 11.5]], h, wall)
	_lintel_z(hall, "HallEHighLow", 14.0, -10.0, -7.5, 0.0, GALLERY_Y, wall)
	_lintel_z(hall, "HallEHigh", 14.0, -10.0, -7.5, GALLERY_Y + 2.8, h, wall)
	_lintel_z(hall, "HallEOpen", 14.0, -2.0, 4.0, 4.5, h, wall)
	_door_frames_hall()
	# Skull-lined walls: ossuary modules under and above the galleries and
	# along the south wall.
	for z: float in [-10.5, -1.5, 1.5]:
		_row_add("OssuaryWall", Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3(1, 0.88, 1)), Vector3(-13.25, 0, z)))
		_row_add("OssuaryWall", Transform3D(Basis(Vector3.UP, -PI * 0.5).scaled(Vector3(1, 0.88, 1)), Vector3(13.25, 0, z)))
	for z: float in [-10.0, -7.0, -4.0, -1.0, 2.0]:
		_row_add("OssuaryWall", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-13.25, GALLERY_Y, z)))
		if z > -9.0 and z < -6.0:
			continue
		_row_add("OssuaryWall", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(13.25, GALLERY_Y, z)))
	for x: float in [-12.0, -9.0, -6.0, 6.0, 9.0, 12.0]:
		_row_add("OssuaryWall", Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, 11.25)))
	for x: float in [-10.5, -7.5, -4.5, -1.5, 1.5, 4.0, 11.5]:
		_row_add("OssuaryWall", Transform3D(Basis(), Vector3(x, GALLERY_Y, -11.25)))
	# Floor props: sarcophagi as cover, bone piles, candelabra.
	_kit_prop(hall, "Sarcophagus", "HallSarcW", Vector3(-7.5, 0, -5.5), 90.0, Vector3(2.2, 1.1, 1.0))
	_kit_prop(hall, "Sarcophagus", "HallSarcE", Vector3(7.5, 0, -5.5), 90.0, Vector3(2.2, 1.1, 1.0))
	_kit_prop(hall, "BonePile", "HallBonesNW", Vector3(-9.0, 0, -9.5), 30.0, Vector3(1.4, 0.7, 1.1))
	_kit_prop(hall, "BonePile", "HallBonesSE", Vector3(9.0, 0, 9.5), 200.0, Vector3(1.4, 0.7, 1.1))
	_kit_prop(hall, "BonePile", "HallBonesSW", Vector3(-8.5, 0, 9.5), 120.0, Vector3(1.4, 0.7, 1.1))
	for p: Vector3 in [Vector3(-5.0, 0, -8.0), Vector3(5.0, 0, -8.0)]:
		_candelabrum(hall, p, false)
	for p: Vector3 in [Vector3(-6.5, 0, 9.5), Vector3(6.5, 0, 9.5)]:
		_candelabrum(hall, p)
	# Columns carrying the galleries and the bridge.
	for x: float in [-10.45, 10.45]:
		for z: float in [-6.0, 0.5]:
			_column(hall, Vector3(x, 0, z), GALLERY_Y - 0.4)
	for x: float in [-6.0, 6.0]:
		_column(hall, Vector3(x, 0, -9.45), GALLERY_Y - 0.4)
	# Hanging lanterns over the hall and the warm light they give.
	for p: Vector3 in [Vector3(-5.5, 6.5, -3.0), Vector3(5.5, 6.5, -3.0), Vector3(-5.5, 6.5, 7.0), Vector3(5.5, 6.5, 7.0)]:
		_hanging_lantern(p, h)
		_omni(p + Vector3(0, -0.6, 0), Color(1.0, 0.72, 0.42), 1.5, 11.0)
	_omni(Vector3(-12.0, GALLERY_Y + 2.4, -3.0), Color(1.0, 0.7, 0.45), 0.9, 9.0)
	_omni(Vector3(12.0, GALLERY_Y + 2.4, -3.0), Color(1.0, 0.7, 0.45), 0.9, 9.0)
	_omni(Vector3(0.0, GALLERY_Y + 2.4, -10.5), Color(1.0, 0.7, 0.45), 0.9, 9.0)


## Stone frames round the hall's doors, a skull over each (dressing).
func _door_frames_hall() -> void:
	var trim := _mat("trim", Color(0.36, 0.32, 0.4), 0.8)
	for d in [[Vector3(0, 0, -12.0), 6.0, 3.0, 0.0], [Vector3(0, 0, 12.0), 7.0, 4.5, 0.0], [Vector3(-14.0, 0, -6.0), 4.0, 3.0, 90.0],
			[Vector3(-14.0, 0, 9.0), 3.0, 3.0, 90.0], [Vector3(14.0, 0, 1.0), 6.0, 4.5, 90.0], [Vector3(7.25, GALLERY_Y, -12.0), 2.5, 2.8, 0.0],
			[Vector3(14.0, GALLERY_Y, -8.75), 2.5, 2.8, 90.0]]:
		var c: Vector3 = d[0]
		var w: float = d[1]
		var hh: float = d[2]
		var basis := Basis(Vector3.UP, deg_to_rad(d[3]))
		for s: float in [-1.0, 1.0]:
			var post := _visual_box(dressing, "Jamb", Vector3(0.35, hh, 1.2), c + basis * Vector3(s * (w * 0.5 + 0.12), hh * 0.5, 0), trim)
			post.basis = basis
		var top := _visual_box(dressing, "Head", Vector3(w + 0.6, 0.4, 1.2), c + Vector3(0, hh + 0.2, 0), trim)
		top.basis = basis
		for k: float in [1.0, -1.0]:
			_row_add("Skull", Transform3D(basis.rotated(Vector3.UP, 0.0 if k > 0 else PI) * Basis.from_scale(Vector3.ONE * 1.6),
				c + Vector3(0, hh + 0.4, 0) + basis * Vector3(0, 0, 0.45 * k)))


# ---------------------------------------------------------------------------
# Galleries: a U of stone galleries 3.5 m up, two stairs down into the hall
# ---------------------------------------------------------------------------

func _build_galleries() -> void:
	var g := Node3D.new()
	g.name = "Galleries"
	geo.add_child(g)
	var deck := _textured("deck", "faire_cobble", 0.25, 0.9, Color(0.7, 0.66, 0.74))
	var under := _mat("gallery_under", Color(0.3, 0.27, 0.34), 0.9)
	var y := GALLERY_Y
	for entry in [["GalleryW", Rect2(-13.5, -11.5, 3.5, 17.5)], ["GalleryE", Rect2(10.0, -11.5, 3.5, 17.5)], ["Bridge", Rect2(-10.0, -11.5, 20.0, 2.5)]]:
		var r: Rect2 = entry[1]
		var body := _collider(g, entry[0], Vector3(r.size.x, 0.4, r.size.y), Vector3(r.get_center().x, y - 0.2, r.get_center().y))
		var top := MeshInstance3D.new()
		top.name = "Deck"
		top.mesh = _box_mesh(Vector3(r.size.x, 0.12, r.size.y), deck)
		top.position.y = 0.14
		body.add_child(top)
		var bottom := MeshInstance3D.new()
		bottom.name = "Underside"
		bottom.mesh = _box_mesh(Vector3(r.size.x, 0.3, r.size.y), under)
		bottom.position.y = -0.06
		body.add_child(bottom)
	# Stairs from the gallery ends down towards the station (east-west runs).
	_stairs(g, "StairW", Vector3(-10.0, y, 4.8), Vector3(-3.6, 0.0, 4.8), 2.2)
	_stairs(g, "StairE", Vector3(10.0, y, 4.8), Vector3(3.6, 0.0, 4.8), 2.2)
	# Balustrades along every open edge (the stair heads left open).
	_rail(g, "RailW1", Vector3(-10.0, y, -9.0), Vector3(-10.0, y, 3.6))
	_rail(g, "RailWS", Vector3(-13.5, y, 6.0), Vector3(-10.0, y, 6.0))
	_rail(g, "RailE1", Vector3(10.0, y, -9.0), Vector3(10.0, y, 3.6))
	_rail(g, "RailES", Vector3(10.0, y, 6.0), Vector3(13.5, y, 6.0))
	_rail(g, "RailBridge", Vector3(-10.0, y, -9.0), Vector3(10.0, y, -9.0))
	# Up on the galleries: candles, bone piles, a sarcophagus to crouch behind.
	_kit_prop(g, "Sarcophagus", "GalSarcW", Vector3(-12.2, y, -4.0), 90.0, Vector3(2.2, 1.1, 1.0))
	_kit_prop(g, "Sarcophagus", "GalSarcE", Vector3(12.2, y, 0.5), 90.0, Vector3(2.2, 1.1, 1.0))
	_kit_prop(g, "BonePile", "GalBonesN", Vector3(-6.0, y, -10.6), 0.0, Vector3(1.4, 0.7, 1.1))
	for p: Vector3 in [Vector3(-12.6, y, 4.8), Vector3(12.6, y, 4.8), Vector3(-2.0, y, -10.8), Vector3(12.6, y, -10.9)]:
		_row_add("Candles", Transform3D(Basis(Vector3.UP, p.x), p))


# ---------------------------------------------------------------------------
# The Collapsed Crypt (north)
# ---------------------------------------------------------------------------

func _build_crypt() -> void:
	var c := Node3D.new()
	c.name = "Crypt"
	geo.add_child(c)
	var h := 7.5
	_floor(c, "CryptFloor", CRYPT, 0.0, _textured("crypt_floor", "frost_stone", 0.2, 0.9, Color(0.62, 0.66, 0.62)))
	_ceiling("CryptVault", CRYPT, h)
	var wall := _wall_mat()
	_wall_x(c, "CryptN", -30.0, [[-12.5, 12.5]], h, wall)
	_wall_z(c, "CryptW", -12.0, [[-30.5, -19.0], [-16.0, -12.5]], h, wall)
	_lintel_z(c, "CryptWDoor", -12.0, -19.0, -16.0, 3.2, h, wall)
	_wall_z(c, "CryptE", 12.0, [[-30.5, -22.0], [-19.0, -12.5]], h, wall)
	_lintel_z(c, "CryptEDoor", 12.0, -22.0, -19.0, 3.2, h, wall)
	# The landing and stair up to the bridge's high door.
	var stone := _textured("stairstone", "frost_stone", 0.25, 0.9, Color(0.7, 0.7, 0.72))
	_box(c, "CryptLanding", Vector3(2.5, GALLERY_Y, 1.6), Vector3(7.25, GALLERY_Y * 0.5, -12.8), stone)
	_stairs(c, "CryptStair", Vector3(7.25, GALLERY_Y, -13.6), Vector3(7.25, 0.0, -20.0), 2.5)
	# Tomb doors in the north wall (entrances): dark arches.
	for x: float in [0.0, -8.5]:
		_tomb_door(Vector3(x, 0, -29.45), 0.0)
	# Sarcophagi in rows, columns, rubble from the collapse in the north-west.
	var k := 0
	for entry in [[Vector3(-5.5, 0, -16.5), 0.0], [Vector3(-5.5, 0, -21.5), 0.0], [Vector3(2.0, 0, -24.0), 90.0], [Vector3(-1.5, 0, -18.5), 0.0],
			[Vector3(9.5, 0, -26.5), 0.0]]:
		_kit_prop(c, "Sarcophagus", "CryptSarc%d" % k, entry[0], entry[1], Vector3(2.2, 1.1, 1.0))
		k += 1
	for p: Vector3 in [Vector3(-8.5, 0, -14.5), Vector3(3.0, 0, -15.0), Vector3(-8.5, 0, -24.0), Vector3(5.5, 0, -27.5)]:
		_column(c, p, h)
	_kit_prop(c, "Rubble", "CryptCollapse", Vector3(-4.6, 0, -28.3), 10.0, Vector3(2.6, 1.0, 1.9))
	_kit_prop(c, "Rubble", "CryptRubbleE", Vector3(10.0, 0, -15.5), 110.0, Vector3(2.6, 1.0, 1.9))
	# A fallen column lying across the middle (low cover).
	var fallen := _collider(c, "FallenColumn", Vector3(5.0, 0.95, 0.95), Vector3(-5.2, 0.475, -14.4))
	fallen.rotation.y = 0.25
	var shaft := MeshInstance3D.new()
	shaft.name = "Shaft"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.47
	cyl.bottom_radius = 0.47
	cyl.height = 5.0
	cyl.material = _textured("column", "faire_stone", 0.35, 0.85, Color(0.72, 0.7, 0.76))
	shaft.mesh = cyl
	shaft.rotation.z = PI * 0.5
	fallen.add_child(shaft)
	_kit_prop(c, "BonePile", "CryptBones", Vector3(-10.5, 0, -21.5), 70.0, Vector3(1.4, 0.7, 1.1))
	for z: float in [-26.0, -23.0]:
		_row_add("OssuaryWall", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(11.25, 0, z)))
	for x: float in [4.0, 7.0]:
		_row_add("OssuaryWall", Transform3D(Basis(), Vector3(x, 0, -29.25)))
	for z: float in [-27.0, -24.0, -14.5]:
		_row_add("OssuaryWall", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-11.25, 0, z)))
	for p: Vector3 in [Vector3(4.5, 0, -18.0), Vector3(-6.0, 0, -25.0), Vector3(-2.0, 0, -14.0)]:
		_row_add("Stalactite", Transform3D(Basis(Vector3.UP, p.x), Vector3(p.x, h, p.z)))
	# Pale ghost-green light through the crypt.
	for p: Vector3 in [Vector3(-4.0, 4.5, -16.0), Vector3(5.0, 4.5, -23.0), Vector3(0.0, 3.0, -27.6), Vector3(-8.5, 3.0, -27.6)]:
		_omni(p, Color(0.62, 1.0, 0.7), 1.3, 12.0)
	for p: Vector3 in [Vector3(-1.5, 1.1, -18.5), Vector3(-5.5, 1.1, -21.5)]:
		_row_add("Candles", Transform3D(Basis(Vector3.UP, p.x), p))


# ---------------------------------------------------------------------------
# The Mushroom Cavern (east), 1.5 m below the hall
# ---------------------------------------------------------------------------

func _build_cavern() -> void:
	var cave := Node3D.new()
	cave.name = "Cavern"
	geo.add_child(cave)
	var y := CAVE_Y
	var h := 11.0
	var rock := _rock_mat()
	_floor(cave, "CaveFloor", CAVE, y, _textured("cave_floor", "jungle_dirt", 0.2, 0.95, Color(0.42, 0.4, 0.5)))
	_ceiling("CaveVault", CAVE, h, rock)
	# Boundary rock walls (the hall's east wall closes the west side for z -12..12).
	_wall_x(cave, "CaveN", -24.0, [[13.5, 42.5]], h - y, rock, y)
	_wall_x(cave, "CaveS", 18.0, [[13.5, 42.5]], h - y, rock, y)
	_wall_z(cave, "CaveE", 42.0, [[-24.5, 18.5]], h - y, rock, y)
	_wall_z(cave, "CaveWN", 14.0, [[-24.5, -22.0], [-19.0, -11.5]], h - y, rock, y)
	_lintel_z(cave, "CaveWNDoor", 14.0, -22.0, -19.0, 3.2, h, rock)
	_wall_z(cave, "CaveWS", 14.0, [[11.5, 14.0], [17.0, 18.5]], h - y, rock, y)
	_lintel_z(cave, "CaveWSDoor", 14.0, 14.0, 17.0, 3.2, h, rock)
	_lintel_z(cave, "CaveWNSill", 14.0, -22.0, -19.0, y, 0.0, rock)
	_lintel_z(cave, "CaveWSSill", 14.0, 14.0, 17.0, y, 0.0, rock)
	_lintel_z(cave, "CaveWOpenSill", 14.0, -2.0, 4.0, y, 0.0, rock)
	# The hall opening steps down into the cave, 6 m wide.
	_stairs(cave, "CaveSteps", Vector3(14.5, 0.0, 1.0), Vector3(19.5, y, 1.0), 6.0)
	# The ledge outside the hall's high door and the long stair down from it.
	_box(cave, "Ledge", Vector3(3.5, GALLERY_Y - y, 5.0), Vector3(16.25, (GALLERY_Y + y) * 0.5, -8.75), rock)
	_stairs(cave, "LedgeStair", Vector3(18.0, GALLERY_Y, -8.75), Vector3(28.0, y, -8.75), 2.5)
	_rail(cave, "LedgeRailS", Vector3(14.5, GALLERY_Y, -6.35), Vector3(18.0, GALLERY_Y, -6.35))
	_rail(cave, "LedgeRailN", Vector3(14.5, GALLERY_Y, -11.15), Vector3(18.0, GALLERY_Y, -11.15))
	# Side passages' steps down (crypt and shrine).
	_stairs(cave, "CryptSteps", Vector3(14.5, 0.0, -20.5), Vector3(19.0, y, -20.5), 3.0)
	_stairs(cave, "ShrineSteps", Vector3(14.5, 0.0, 15.5), Vector3(19.0, y, 15.5), 3.0)
	# Giant mushrooms (cover: the stalks block, the caps are overhead).
	for entry in [[Vector3(25.0, y, 5.5), 0.0, 1.0], [Vector3(33.0, y, -3.0), 1.2, 1.15], [Vector3(36.0, y, 10.0), 2.4, 0.9],
			[Vector3(31.0, y, -16.0), 3.1, 1.0], [Vector3(23.5, y, -2.5), 4.0, 0.8], [Vector3(38.5, y, -12.0), 5.2, 1.05]]:
		var p: Vector3 = entry[0]
		var s: float = entry[2]
		_row_add("ShroomGiant", Transform3D(Basis(Vector3.UP, entry[1]).scaled(Vector3.ONE * s), p))
		_post(cave, "Stalk%d_%d" % [int(p.x), int(p.z)], 0.42 * s, 3.6 * s, p)
		_omni(p + Vector3(0.2, 3.0 * s, 0), Color(0.35, 0.95, 0.82), 1.5, 9.0)
	for entry in [[Vector3(28.5, y, 12.5), 0.5], [Vector3(20.5, y, 9.0), 1.7], [Vector3(37.0, y, 3.0), 2.9], [Vector3(24.5, y, -13.0), 0.2],
			[Vector3(39.0, y, -20.0), 4.4], [Vector3(21.0, y, -16.0), 3.3]]:
		var p: Vector3 = entry[0]
		_row_add("ShroomTall", Transform3D(Basis(Vector3.UP, entry[1]), p))
		_post(cave, "TallStalk%d_%d" % [int(p.x), int(p.z)], 0.22, 2.6, p)
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	for k in 24:
		var p := Vector3(rng.randf_range(16.0, 41.0), y, rng.randf_range(-23.0, 17.0))
		if absf(p.z - 1.0) < 3.8 and p.x < 21.0:
			continue
		if absf(p.z + 8.75) < 2.0 and p.x < 29.0:
			continue
		if (absf(p.z + 20.5) < 2.0 or absf(p.z - 15.5) < 2.0) and p.x < 20.0:
			continue
		_row_add("ShroomCluster", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p))
	# Rock spires: cover in the open middle.
	for entry in [[Vector3(29.0, y, 2.0), 1.1, 3.2], [Vector3(31.5, y, 8.5), 0.9, 2.4], [Vector3(27.0, y, -5.0), 1.0, 2.8],
			[Vector3(35.5, y, -8.5), 1.2, 3.6], [Vector3(22.5, y, 13.0), 0.9, 2.2], [Vector3(38.0, y, 15.0), 1.3, 4.0]]:
		_spire(cave, entry[0], entry[1], entry[2], rock)
	for p: Vector3 in [Vector3(23.0, 0, -21.0), Vector3(34.0, 0, 15.8), Vector3(40.3, 0, -6.0), Vector3(17.5, 0, 9.5)]:
		_kit_prop(cave, "Rubble", "CaveRubble%d_%d" % [int(p.x), int(p.z)], Vector3(p.x, y, p.z), p.x * 20.0, Vector3(2.6, 1.0, 1.9))
	for k in 16:
		var p := Vector3(rng.randf_range(16.0, 41.0), h, rng.randf_range(-23.0, 17.0))
		_row_add("Stalactite", Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.6)), p))
	# Tunnel mouths (entrances).
	_tomb_door(Vector3(41.45, y, 0.0), -90.0, true)
	_tomb_door(Vector3(35.0, y, -23.45), 0.0, true)
	_tomb_door(Vector3(30.0, y, 17.45), 180.0, true)
	for p: Vector3 in [Vector3(39.5, y + 2.5, 0.0), Vector3(16.5, 5.6, -8.75), Vector3(23.0, 1.5, -8.75), Vector3(18.0, 1.5, 1.0)]:
		_omni(p, Color(0.4, 0.95, 0.85), 1.0, 9.0)


func _rock_mat() -> Material:
	return _textured("rock", "jungle_stone", 0.16, 0.95, Color(0.74, 0.7, 0.9))


func _spire(parent: Node3D, base: Vector3, radius: float, height: float, rock: Material) -> void:
	var body := _post(parent, "Spire%d_%d" % [int(base.x), int(base.z)], radius * 0.75, height, base)
	var mi := MeshInstance3D.new()
	mi.name = "Rock"
	var cone := CylinderMesh.new()
	cone.bottom_radius = radius
	cone.top_radius = radius * 0.25
	cone.height = height
	cone.radial_segments = 7
	cone.rings = 1
	cone.material = rock
	mi.mesh = cone
	body.add_child(mi)


# ---------------------------------------------------------------------------
# The Underground Canal (west)
# ---------------------------------------------------------------------------

func _build_canal() -> void:
	var c := Node3D.new()
	c.name = "Canal"
	geo.add_child(c)
	var h := 8.0
	var path_mat := _textured("towpath", "city_sidewalk", 0.22, 0.9, Color(0.56, 0.6, 0.66))
	var wall := _wall_mat()
	var west := Rect2(CANAL.position.x, CANAL.position.y, CHANNEL.x - CANAL.position.x, CANAL.size.y)
	var east := Rect2(CHANNEL.y, CANAL.position.y, CANAL.end.x - CHANNEL.y, CANAL.size.y)
	_floor(c, "TowpathW", west, 0.0, path_mat, 2.0)
	_floor(c, "TowpathE", east, 0.0, path_mat, 2.0)
	_floor(c, "ChannelBed", Rect2(CHANNEL.x, CANAL.position.y, CHANNEL.y - CHANNEL.x, CANAL.size.y), -1.8, _mat("bed", Color(0.12, 0.14, 0.16), 0.9))
	_ceiling("CanalVault", CANAL, h)
	# The water.
	var water := MeshInstance3D.new()
	water.name = "Water"
	var plane := PlaneMesh.new()
	plane.size = Vector2(CHANNEL.y - CHANNEL.x, CANAL.size.y)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.1, 0.32, 0.36, 0.82)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.roughness = 0.08
	wm.metallic = 0.3
	wm.emission_enabled = true
	wm.emission = Color(0.08, 0.35, 0.38)
	wm.emission_energy_multiplier = 0.6
	plane.material = wm
	water.mesh = plane
	water.position = Vector3((CHANNEL.x + CHANNEL.y) * 0.5, -0.75, CANAL.get_center().y)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dressing.add_child(water)
	# Walls.
	_wall_x(c, "CanalN", -24.0, [[-42.5, -13.5]], h, wall, -1.8)
	_wall_x(c, "CanalS", 18.0, [[-42.5, -13.5]], h, wall, -1.8)
	_wall_z(c, "CanalW", -42.0, [[-24.5, 18.5]], h, wall)
	_wall_z(c, "CanalEN", -14.0, [[-24.5, -19.0], [-16.0, -11.5]], h, wall)
	_lintel_z(c, "CanalENDoor", -14.0, -19.0, -16.0, 3.2, h, wall)
	_wall_z(c, "CanalES", -14.0, [[11.5, 14.0], [17.0, 18.5]], h, wall)
	_lintel_z(c, "CanalESDoor", -14.0, 14.0, 17.0, 3.2, h, wall)
	# Sluice arches where the canal runs in and out (dark: the water goes on).
	_tomb_door(Vector3((CHANNEL.x + CHANNEL.y) * 0.5, -1.8, -23.45), 0.0, false, 5.0)
	_tomb_door(Vector3((CHANNEL.x + CHANNEL.y) * 0.5, -1.8, 17.45), 180.0, false, 5.0)
	# Parapets with gaps at the bridges, and player walls above the parapets
	# (drawn: the balustrade is the reason) so nobody hops into the water.
	var walls := _player_walls()
	for side: float in [CHANNEL.x, CHANNEL.y]:
		var z0 := CANAL.position.y + 0.5
		for b: float in BRIDGES:
			_rail(c, "Parapet%d_%d" % [int(side), int(z0)], Vector3(side, 0, z0), Vector3(side, 0, b - 1.65))
			_player_wall(walls, "ParapetWall%d_%d" % [int(side), int(z0)], Vector3(side, 0, z0), Vector3(side, 0, b - 1.65), 4.0)
			z0 = b + 1.65
		_rail(c, "Parapet%d_end" % int(side), Vector3(side, 0, z0), Vector3(side, 0, CANAL.end.y - 0.5))
		_player_wall(walls, "ParapetWall%d_end" % int(side), Vector3(side, 0, z0), Vector3(side, 0, CANAL.end.y - 0.5), 4.0)
	var deck := _textured("bridge", "faire_stone", 0.3, 0.85, Color(0.66, 0.64, 0.7))
	for b: float in BRIDGES:
		_box(c, "Bridge%d" % int(b), Vector3(CHANNEL.y - CHANNEL.x + 0.6, 0.5, 3.3), Vector3((CHANNEL.x + CHANNEL.y) * 0.5, -0.25, b), deck)
		_visual_box(dressing, "BridgeArch%d" % int(b), Vector3(CHANNEL.y - CHANNEL.x, 0.6, 2.6), Vector3((CHANNEL.x + CHANNEL.y) * 0.5, -0.8, b), deck)
		for s: float in [-1.0, 1.0]:
			_rail(c, "BridgeRail%d_%d" % [int(b), int(s)], Vector3(CHANNEL.x, 0, b + s * 1.5), Vector3(CHANNEL.y, 0, b + s * 1.5))
			_player_wall(walls, "BridgeWall%d_%d" % [int(b), int(s)], Vector3(CHANNEL.x, 0, b + s * 1.5), Vector3(CHANNEL.y, 0, b + s * 1.5), 4.0)
	# Boats moored in the channel, crates and bones on the towpaths.
	for entry in [[Vector3(-28.5, -0.85, -18.0), 0.06], [Vector3(-28.5, -0.85, 1.0), -0.04], [Vector3(-28.5, -0.85, 14.0), 0.03]]:
		_row_add("Boat", Transform3D(Basis(Vector3.UP, PI * 0.5 + entry[1]), entry[0]))
	var crate := _textured("crate", "cove_planks", 0.4, 0.85, Color(0.55, 0.45, 0.4))
	for entry in [[Vector3(-37.0, 0, -6.0), 0.3], [Vector3(-36.0, 0, 4.0), -0.2], [Vector3(-20.0, 0, -18.0), 0.1], [Vector3(-19.0, 0, 2.0), 0.5],
			[Vector3(-38.5, 0, -20.0), 0.0]]:
		var b := _box(c, "Crate%d_%d" % [int(entry[0].x), int(entry[0].z)], Vector3(1.4, 1.2, 1.4), entry[0] + Vector3(0, 0.6, 0), crate)
		b.rotation.y = entry[1]
	_kit_prop(c, "BonePile", "CanalBonesW", Vector3(-39.5, 0, 15.5), 0.0, Vector3(1.4, 0.7, 1.1))
	_kit_prop(c, "Sarcophagus", "CanalSarcE", Vector3(-17.5, 0, -2.5), 0.0, Vector3(2.2, 1.1, 1.0))
	_kit_prop(c, "Sarcophagus", "CanalSarcW", Vector3(-35.0, 0, -14.5), 90.0, Vector3(2.2, 1.1, 1.0))
	for z: float in [-20.0, -4.0, 4.0, 14.5]:
		_column(c, Vector3(-40.8, 0, z), h)
	# Tunnel mouths (entrances) in the west wall.
	for z: float in [-14.0, 10.0]:
		_tomb_door(Vector3(-41.45, 0, z), 90.0, true)
	# Cold blue lamps along both towpaths, and the water's glow.
	var k := 0
	for z: float in [-18.0, -6.0, 6.0, 15.0]:
		for x: float in [-41.0, -14.8]:
			var p := Vector3(x, 3.4, z)
			_row_add("Lantern", Transform3D(Basis.from_scale(Vector3.ONE * 1.4), p + Vector3(0, 0.6, 0)))
			# Every other lamp casts light (staggered across the canal).
			if k % 2 == (0 if z < 0.0 else 1):
				_omni(p, Color(0.55, 0.8, 1.0), 1.4, 13.0)
			k += 1
	_omni(Vector3(-28.5, 0.6, -2.0), Color(0.3, 0.9, 0.95), 1.0, 12.0)


# ---------------------------------------------------------------------------
# The Candle Shrine (south) and the passages that close the loops
# ---------------------------------------------------------------------------

func _build_shrine() -> void:
	var s := Node3D.new()
	s.name = "Shrine"
	geo.add_child(s)
	var h := 8.0
	_floor(s, "ShrineFloor", SHRINE, 0.0, _textured("shrine_floor", "faire_cobble", 0.25, 0.9, Color(0.8, 0.72, 0.66)))
	_ceiling("ShrineVault", SHRINE, h)
	var wall := _wall_mat()
	_wall_x(s, "ShrineS", 30.0, [[-10.5, 10.5]], h, wall)
	_wall_z(s, "ShrineW", -10.0, [[12.5, 14.0], [17.0, 30.5]], h, wall)
	_lintel_z(s, "ShrineWDoor", -10.0, 14.0, 17.0, 3.2, h, wall)
	_wall_z(s, "ShrineE", 10.0, [[12.5, 14.0], [17.0, 30.5]], h, wall)
	_lintel_z(s, "ShrineEDoor", 10.0, 14.0, 17.0, 3.2, h, wall)
	# Pews either side of the aisle (low cover), candle racks along the walls.
	var pew := _textured("pew", "cove_planks", 0.4, 0.8, Color(0.5, 0.36, 0.3))
	for z: float in [19.5, 22.5]:
		for x: float in [-5.5, 5.5]:
			_box(s, "Pew%d_%d" % [int(x), int(z)], Vector3(4.6, 0.9, 0.8), Vector3(x, 0.45, z), pew)
	for p: Vector3 in [Vector3(-9.0, 0, 21.0), Vector3(9.0, 0, 21.0), Vector3(-9.0, 0, 26.0), Vector3(9.0, 0, 26.0)]:
		_box(s, "Rack%d_%d" % [int(p.x), int(p.z)], Vector3(0.9, 1.0, 3.0), p + Vector3(0, 0.5, 0), _mat("rack", Color(0.25, 0.2, 0.24), 0.8))
		for k in 3:
			_row_add("Candles", Transform3D(Basis(Vector3.UP, k + p.z), p + Vector3(0, 1.0, -1.0 + k * 1.0)))
		if p.z < 25.0:
			_omni(p + Vector3(0, 2.0, 1.5), Color(1.0, 0.7, 0.4), 1.2, 9.0)
	# The altar before the portal, with candelabra.
	_box(s, "Altar", Vector3(3.6, 1.0, 1.4), Vector3(0, 0.5, 25.2), _textured("altar", "faire_stone", 0.3, 0.85, Color(0.82, 0.78, 0.84)))
	_row_add("Candles", Transform3D(Basis(), Vector3(-1.1, 1.0, 25.2)))
	_row_add("Candles", Transform3D(Basis(Vector3.UP, 1.0), Vector3(1.1, 1.0, 25.2)))
	_row_add("Skull", Transform3D(Basis.from_scale(Vector3.ONE * 1.3), Vector3(0, 1.0, 25.2)))
	for p: Vector3 in [Vector3(-3.4, 0, 26.2), Vector3(3.4, 0, 26.2)]:
		_candelabrum(s, p)
	for x: float in [-7.5, 7.5]:
		_row_add("OssuaryWall", Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, 29.25)))
	_omni(Vector3(0, 4.5, 16.0), Color(1.0, 0.72, 0.45), 1.3, 12.0)
	_omni(Vector3(0, 4.0, 23.0), Color(1.0, 0.72, 0.45), 1.0, 10.0)


func _build_passages() -> void:
	var p := Node3D.new()
	p.name = "Passages"
	geo.add_child(p)
	var wall := _wall_mat()
	var floor_mat := _textured("passage", "frost_stone", 0.22, 0.9, Color(0.6, 0.6, 0.64))
	# Crypt-canal (x -14..-12), crypt-cavern (x 12..14), shrine-canal (x -14..-10), shrine-cavern (x 10..14).
	for r: Rect2 in [Rect2(-14.0, -19.0, 2.0, 3.0), Rect2(12.0, -22.0, 2.0, 3.0), Rect2(-14.0, 14.0, 4.0, 3.0), Rect2(10.0, 14.0, 4.0, 3.0)]:
		var tag := "%d_%d" % [int(r.position.x), int(r.position.y)]
		_floor(p, "PassageFloor" + tag, r, 0.0, floor_mat)
		_ceiling("PassageVault" + tag, r, 3.2)
		_wall_x(p, "PassN" + tag, r.position.y - 0.5, [[r.position.x, r.end.x]], 3.2, wall)
		_wall_x(p, "PassS" + tag, r.end.y + 0.5, [[r.position.x, r.end.x]], 3.2, wall)


func _build_station() -> void:
	var station: Node3D = (load("res://scenes/props/under_station.tscn") as PackedScene).instantiate()
	station.name = "Station"
	geo.add_child(station)
	station.position = STATION


func _build_exit() -> void:
	var portal: Node3D = (load("res://scenes/props/under_portal.tscn") as PackedScene).instantiate()
	portal.name = "Portal"
	geo.add_child(portal)
	portal.position = PORTAL
	portal.rotation.y = PI


# ---------------------------------------------------------------------------
# Markers
# ---------------------------------------------------------------------------

func _build_markers() -> void:
	var start := Marker3D.new()
	start.name = "PlayerSpawn"
	start.position = Vector3(0.0, 0.1, 20.5)
	start.add_to_group("player_spawn", true)
	level.add_child(start)
	var spawns := Node3D.new()
	spawns.name = "EnemySpawns"
	level.add_child(spawns)
	var points := {
		"SpawnTombN": [Vector3(0.0, 0.1, -27.0), 180.0],
		"SpawnTombNW": [Vector3(-8.5, 0.1, -27.0), 180.0],
		"SpawnCaveE": [Vector3(39.5, CAVE_Y + 0.1, 0.0), -90.0],
		"SpawnCaveNE": [Vector3(35.0, CAVE_Y + 0.1, -21.5), 180.0],
		"SpawnCaveSE": [Vector3(30.0, CAVE_Y + 0.1, 15.5), 0.0],
		"SpawnSluiceNW": [Vector3(-39.5, 0.1, -14.0), 90.0],
		"SpawnSluiceSW": [Vector3(-39.5, 0.1, 10.0), 90.0],
	}
	for point_name in points:
		var m := Marker3D.new()
		m.name = point_name
		m.position = points[point_name][0]
		m.rotation.y = deg_to_rad(points[point_name][1])
		m.add_to_group("enemy_spawn", true)
		spawns.add_child(m)


# ---------------------------------------------------------------------------
# Building blocks
# ---------------------------------------------------------------------------

## A floor slab (collider and textured top), `thick` metres deep under `y`.
func _floor(parent: Node3D, floor_name: String, r: Rect2, y: float, material: Material, thick := 1.0) -> void:
	_box(parent, floor_name, Vector3(r.size.x, thick, r.size.y), Vector3(r.get_center().x, y - thick * 0.5, r.get_center().y), material)


## A vault slab over a space (visual only), `thick` metres from `y` up.
func _ceiling(ceil_name: String, r: Rect2, y: float, material: Material = null, thick := 1.0) -> void:
	var m := material if material else _textured("vault", "faire_stone", 0.2, 0.95, Color(0.42, 0.38, 0.46))
	var mi := _visual_box(dressing, ceil_name, Vector3(r.size.x + 1.0, thick, r.size.y + 1.0), Vector3(r.get_center().x, y + thick * 0.5, r.get_center().y), m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _wall_mat() -> Material:
	return _textured("wall", "faire_stone", 0.28, 0.9, Color(0.66, 0.62, 0.7))


## Wall runs along X at z (thickness WALL_T), each span [x0, x1], from `base` up to `h`.
func _wall_x(parent: Node3D, wall_name: String, z: float, spans: Array, h: float, material: Material, base := 0.0) -> void:
	var k := 0
	for s in spans:
		var x0: float = s[0]
		var x1: float = s[1]
		_box(parent, "%s%d" % [wall_name, k], Vector3(x1 - x0, h - base, WALL_T), Vector3((x0 + x1) * 0.5, (base + h) * 0.5, z), material)
		k += 1


func _wall_z(parent: Node3D, wall_name: String, x: float, spans: Array, h: float, material: Material, base := 0.0) -> void:
	var k := 0
	for s in spans:
		var z0: float = s[0]
		var z1: float = s[1]
		_box(parent, "%s%d" % [wall_name, k], Vector3(WALL_T, h - base, z1 - z0), Vector3(x, (base + h) * 0.5, (z0 + z1) * 0.5), material)
		k += 1


## The wall over (or under) a doorway in an X wall: from y0 to y1.
func _lintel_x(parent: Node3D, wall_name: String, z: float, x0: float, x1: float, y0: float, y1: float, material: Material) -> void:
	_box(parent, wall_name, Vector3(x1 - x0, y1 - y0, WALL_T), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z), material)


func _lintel_z(parent: Node3D, wall_name: String, x: float, z0: float, z1: float, y0: float, y1: float, material: Material) -> void:
	_box(parent, wall_name, Vector3(WALL_T, y1 - y0, z1 - z0), Vector3(x, (y0 + y1) * 0.5, (z0 + z1) * 0.5), material)


## A dark arched doorway set into a wall face (an entrance the horde comes
## out of): jambs, a black void and a skull over it. Dressing only.
func _tomb_door(at: Vector3, yaw_degrees: float, rocky := false, width := 3.0) -> void:
	var basis := Basis(Vector3.UP, deg_to_rad(yaw_degrees))
	var void_mat := _mat("void", Color(0.01, 0.01, 0.02), 1.0)
	var frame := _rock_mat() if rocky else _mat("trim", Color(0.36, 0.32, 0.4), 0.8)
	var hole := _visual_box(dressing, "TombVoid", Vector3(width, 3.2, 0.12), at + Vector3(0, 1.6, 0), void_mat)
	hole.basis = basis
	for s: float in [-1.0, 1.0]:
		var jamb := _visual_box(dressing, "TombJamb", Vector3(0.5, 3.6, 0.5), at + basis * Vector3(s * (width * 0.5 + 0.25), 1.8, 0.1), frame)
		jamb.basis = basis
	var head := _visual_box(dressing, "TombHead", Vector3(width + 1.0, 0.6, 0.5), at + basis * Vector3(0, 3.5, 0.1), frame)
	head.basis = basis
	_row_add("Skull", Transform3D(basis * Basis.from_scale(Vector3.ONE * 1.8), at + basis * Vector3(0, 3.82, 0.3)))


## A crypt column (kit Pillar, scaled to `h`) with a round collider.
func _column(parent: Node3D, base: Vector3, h: float) -> void:
	_row_add("Pillar", Transform3D(Basis().scaled(Vector3(0.75, h / 8.0, 0.75)), base))
	_post(parent, "Column%d_%d_%d" % [int(base.x), int(base.y), int(base.z)], 0.42, h, base)


## A standing candelabrum with a post collider; `lit` adds its warm light.
func _candelabrum(parent: Node3D, base: Vector3, lit := true) -> void:
	_row_add("Candelabrum", Transform3D(Basis(Vector3.UP, base.x), base))
	_post(parent, "Candelabrum%d_%d" % [int(base.x), int(base.z)], 0.3, 2.2, base)
	if lit:
		_omni(base + Vector3(0, 2.6, 0), Color(1.0, 0.7, 0.4), 1.0, 7.0)


## A lantern on a chain from the vault at `h` down to `p`.
func _hanging_lantern(p: Vector3, h: float) -> void:
	_row_add("Lantern", Transform3D(Basis.from_scale(Vector3.ONE * 1.6), p))
	var chain := MeshInstance3D.new()
	chain.name = "Chain"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.025
	cyl.bottom_radius = 0.025
	cyl.height = h - p.y
	cyl.radial_segments = 4
	cyl.material = _mat("iron", Color(0.2, 0.19, 0.23), 0.5)
	chain.mesh = cyl
	chain.position = Vector3(p.x, (h + p.y) * 0.5, p.z)
	chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dressing.add_child(chain)


## A balustrade from a to b (kit modules, one MultiMesh) with a matching collider.
func _rail(parent: Node3D, rail_name: String, a: Vector3, b: Vector3) -> void:
	var length := a.distance_to(b)
	if length < 0.3:
		return
	var body := StaticBody3D.new()
	body.name = rail_name
	parent.add_child(body)
	body.position = (a + b) * 0.5
	var dir := (b - a).normalized()
	body.rotation.y = atan2(-dir.z, dir.x)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = Vector3(length, 1.15, 0.3)
	shape.shape = box
	shape.position.y = 0.575
	body.add_child(shape)
	body.add_child(_module_row("Modules", "Balustrade", length, 2.0))


func _player_walls() -> Node3D:
	var walls := level.get_node_or_null("PlayerWalls") as Node3D
	if walls == null:
		walls = Node3D.new()
		walls.name = "PlayerWalls"
		level.add_child(walls)
	return walls


## A player-only wall (layer 5) from a to b, standing on the balustrade it
## extends (from 1.15 m up), so the reason it is there is drawn.
func _player_wall(parent: Node3D, wall_name: String, a: Vector3, b: Vector3, height: float) -> void:
	var length := a.distance_to(b)
	if length < 0.2:
		return
	var wall := StaticBody3D.new()
	wall.name = wall_name
	wall.collision_layer = 16
	wall.collision_mask = 0
	parent.add_child(wall)
	wall.position = (a + b) * 0.5 + Vector3(0, 1.15 + height * 0.5, 0)
	var dir := (b - a).normalized()
	wall.rotation.y = atan2(-dir.z, dir.x)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = Vector3(length, height, 0.3)
	shape.shape = box
	wall.add_child(shape)


## A stair run from `top` down to `bottom` (along X or Z), `width` wide: a
## sloped collider under visual steps, solid stringers and balustrades.
func _stairs(parent: Node3D, stair_name: String, top: Vector3, bottom: Vector3, width: float) -> void:
	var run := Vector3(bottom.x - top.x, 0, bottom.z - top.z)
	var length := run.length()
	var rise := top.y - bottom.y
	var dir := run / length
	var yaw := atan2(-dir.z, dir.x)
	var body := StaticBody3D.new()
	body.name = stair_name
	parent.add_child(body)
	body.position = (top + bottom) * 0.5
	body.rotation.y = yaw
	var angle := atan2(rise, length)
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = Vector3(sqrt(length * length + rise * rise) + 0.3, 0.4, width)
	shape.shape = box
	shape.rotation.z = -angle
	shape.position = Vector3(0, -0.2 / cos(angle) + 0.06, 0)
	body.add_child(shape)
	var steps := int(round(rise / 0.25))
	var tread := _textured("stairstone", "frost_stone", 0.25, 0.9, Color(0.7, 0.7, 0.72))
	var riser := _mat("riser", Color(0.3, 0.28, 0.34), 0.9)
	for k in steps:
		var hk := rise - (k + 1) * rise / steps
		var mi := MeshInstance3D.new()
		mi.name = "Step%d" % k
		mi.mesh = _box_mesh(Vector3(length / steps + 0.02, rise / steps, width), tread)
		mi.position = Vector3(-length * 0.5 + length / steps * (k + 0.5), hk + rise / steps * 0.5 - rise * 0.5, 0)
		body.add_child(mi)
		if hk > 0.01:
			var fill := MeshInstance3D.new()
			fill.name = "Riser%d" % k
			fill.mesh = _box_mesh(Vector3(length / steps + 0.02, hk, width - 0.02), riser)
			fill.position = Vector3(-length * 0.5 + length / steps * (k + 0.5), hk * 0.5 - rise * 0.5, 0)
			body.add_child(fill)
	for s: float in [-1.0, 1.0]:
		var side := StaticBody3D.new()
		side.name = "%sSide%d" % [stair_name, int(s)]
		parent.add_child(side)
		side.position = (top + bottom) * 0.5 + Vector3(-dir.z, 0, dir.x) * s * (width * 0.5 + 0.15)
		side.rotation.y = yaw
		var wedge := CollisionShape3D.new()
		wedge.name = "CollisionShape3D"
		var convex := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for zz in [-0.15, 0.15]:
			pts.append(Vector3(-length * 0.5, rise * 0.5 + 1.1, zz))
			pts.append(Vector3(-length * 0.5, -rise * 0.5, zz))
			pts.append(Vector3(length * 0.5, -rise * 0.5, zz))
			pts.append(Vector3(length * 0.5, -rise * 0.5 + 1.1, zz))
		convex.points = pts
		wedge.shape = convex
		side.add_child(wedge)
		side.add_child(_stringer(length, rise, riser))
		var rail := _module_row("Rail", "Balustrade", sqrt(length * length + rise * rise), 2.0)
		rail.rotation.z = -angle
		rail.position.y = 0.0
		side.add_child(rail)


## The solid side of a stair (a wedge of masonry under its balustrade).
func _stringer(length: float, rise: float, material: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var poly := [Vector3(-length * 0.5, rise * 0.5, 0), Vector3(-length * 0.5, -rise * 0.5, 0), Vector3(length * 0.5, -rise * 0.5, 0),
		Vector3(length * 0.5, -rise * 0.5 + 0.05, 0)]
	for zz: float in [-0.15, 0.15]:
		var n := Vector3(0, 0, signf(zz))
		var tris := [[0, 1, 2], [0, 2, 3]] if zz > 0.0 else [[0, 2, 1], [0, 3, 2]]
		for tri in tris:
			for i: int in tri:
				st.set_normal(n)
				st.add_vertex(poly[i] + Vector3(0, 0, zz))
	# The sloped top and the back face.
	var top_n := Vector3(rise, length, 0).normalized()
	for v: Vector3 in [poly[0] + Vector3(0, 0, -0.15), poly[3] + Vector3(0, 0, 0.15), poly[3] + Vector3(0, 0, -0.15),
			poly[0] + Vector3(0, 0, -0.15), poly[0] + Vector3(0, 0, 0.15), poly[3] + Vector3(0, 0, 0.15)]:
		st.set_normal(top_n)
		st.add_vertex(v)
	for v: Vector3 in [poly[0] + Vector3(0, 0, -0.15), poly[1] + Vector3(0, 0, -0.15), poly[1] + Vector3(0, 0, 0.15),
			poly[0] + Vector3(0, 0, -0.15), poly[1] + Vector3(0, 0, 0.15), poly[0] + Vector3(0, 0, 0.15)]:
		st.set_normal(Vector3.LEFT)
		st.add_vertex(v)
	st.set_material(material)
	var mi := MeshInstance3D.new()
	mi.name = "Stringer"
	mi.mesh = st.commit()
	return mi


## Modules of a kit mesh laid end to end along local X (one MultiMesh).
func _module_row(row_name: String, kit_mesh: String, length: float, module_len: float) -> MultiMeshInstance3D:
	var count := maxi(1, int(round(length / module_len)))
	var step := length / count
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _kit_mesh(KIT, kit_mesh)
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(step / module_len, 1, 1)), Vector3(-length * 0.5 + step * (i + 0.5), 0, 0)))
	var modules := MultiMeshInstance3D.new()
	modules.name = row_name
	modules.multimesh = mm
	return modules


## Queues one instance of a kit mesh for its shared MultiMesh.
func _row_add(kit_mesh: String, xform: Transform3D) -> void:
	if not _rows.has(kit_mesh):
		_rows[kit_mesh] = []
	_rows[kit_mesh].append(xform)


func _finish_rows() -> void:
	var holder := Node3D.new()
	holder.name = "Repeats"
	dressing.add_child(holder)
	for kit_mesh in _rows:
		var xforms: Array = _rows[kit_mesh]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _kit_mesh(KIT, kit_mesh)
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = kit_mesh + "s"
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mmi)


func _omni(pos: Vector3, color: Color, energy: float, light_range: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = "Light%d" % _light_count
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.2
	l.shadow_enabled = false
	lights.add_child(l)
	_light_count += 1
	return l


func _mat(key: String, color: Color, roughness := 0.7) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.resource_name = key
	m.albedo_color = color
	m.roughness = roughness
	_materials[key] = m
	return m


## World-projected texture (triplanar) tinted by `tint`, with its normal map when present.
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


## Upright cylinder collider for posts, stalks and round props.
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


## The named mesh from a kit .glb (cached).
func _kit_mesh(kit: String, mesh_name: String) -> Mesh:
	var key := kit + "/" + mesh_name
	if _kits.has(key):
		return _kits[key]
	var source: Node3D = (load(MODELS + kit + ".glb") as PackedScene).instantiate()
	for n in source.find_children("*", "MeshInstance3D", true, false):
		_kits[kit + "/" + String(n.name)] = (n as MeshInstance3D).mesh
	source.free()
	assert(_kits.has(key), "missing kit mesh " + key)
	return _kits[key]


## A kit prop (one instance of its MultiMesh) with a matching box collider
## (footprint `size`, standing on `pos`).
func _kit_prop(parent: Node3D, mesh_name: String, prop_name: String, pos: Vector3, yaw_degrees: float, size: Vector3) -> void:
	_row_add(mesh_name, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_degrees)), pos))
	var c := _collider(parent, prop_name + "Collision", size, pos + Vector3(0, size.y * 0.5, 0))
	c.rotation.y = deg_to_rad(yaw_degrees)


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
	mesh.filter_baking_aabb = AABB(Vector3(-43.0, CAVE_Y - 1.0, -31.0), Vector3(86.0, GALLERY_Y + 3.0 - CAVE_Y, 62.0))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, region)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	var before := mesh.get_polygon_count()
	region.navigation_mesh = _largest_island(mesh)
	print("build_bone_catacombs: navmesh polygons = %d (dropped %d on islands)" % [region.navigation_mesh.get_polygon_count(),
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


func _own(node: Node) -> void:
	for child in node.get_children():
		child.owner = level
		if child.scene_file_path == "":
			_own(child)
