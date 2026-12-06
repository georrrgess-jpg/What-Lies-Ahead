class_name CosmeticThumbs
extends SubViewport
## Bakes 3D thumbnails for Locker cards (operators, weapon skins, charms,
## decals, gloves) in an offscreen viewport, one per frame, and keeps them for
## the session. Add one to the tree, then:
##
##   thumbs.request(item, func(tex: Texture2D): rect.texture = tex)
##
## Each is lit like a product shot: a warm key, a cool fill and a rim light in
## the item's rarity colour from behind, at a 3/4 hero angle. The item is
## framed to fill BAND, a wide band across the middle of the square picture,
## so a card that scales the band to its own wide art area
## (ItemCard.fill_with_thumbnail()) shows the item filling it.

const SIZE := 256
## The part of the picture the item is fitted into (fractions of its width
## and height, centred): the shape of a card's art area.
const BAND := Vector2(0.8, 0.58)
## A mesh with more triangle corners than this is framed by its box instead.
const MAX_POINTS := 60000
## Oldest thumbnails are dropped beyond this many (each is about 260 KB).
const MAX_CACHED := 160
const BAKED_SLOTS := [&"avatar", &"weapon_finish", &"weapon_charm", &"weapon_decal", &"gloves", &"weapon_sight"]

static var _cache := {}

var _queue: Array = []
var _job: Array = []
var _frames := 0
var _stage: Node3D
var _camera: Camera3D
## The rim light behind the item, in its rarity colour.
var _rim: DirectionalLight3D


## The band of the picture `item` is framed to fill (BAND; a head and
## shoulders a little taller).
static func band(item: CosmeticItem) -> Vector2:
	return BAND * (Vector2(1.0, 1.15) if item and item.slot == &"avatar" else Vector2.ONE)


static func can_bake(item: CosmeticItem) -> bool:
	return item != null and item.slot in BAKED_SLOTS


## Cache key: weapon skins (and iron sights) are shown on the weapon they are browsed for.
static func key(item: CosmeticItem, weapon: WeaponData) -> String:
	var on_weapon := item.slot == &"weapon_finish" or item.slot == &"weapon_sight" and WeaponSights.optic_name(item) == ""
	if on_weapon and weapon:
		return "%s@%s" % [item.id, weapon.id]
	return String(item.id)


static func cached(item: CosmeticItem, weapon: WeaponData = null) -> Texture2D:
	return _cache.get(key(item, weapon)) if item else null


func _init() -> void:
	size = Vector2i(SIZE, SIZE)
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func _ready() -> void:
	set_process(false)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.68, 0.9)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# Key (warm, high front left), fill (cool, low right), top, and the rim
	# from behind, last (coloured per item in _start_next()).
	for spec in [[Vector3(-35, 35, 0), 1.45, Color(1.0, 0.94, 0.86)], [Vector3(-5, -50, 0), 0.55, Color(0.62, 0.8, 1.0)],
			[Vector3(-85, 0, 0), 0.35, Color(1.0, 1.0, 1.0)], [Vector3(-20, 160, 0), 2.2, Color.WHITE]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = spec[0]
		l.light_energy = spec[1]
		l.light_color = spec[2]
		add_child(l)
		_rim = l
	_camera = Camera3D.new()
	_camera.fov = 30.0
	add_child(_camera)


## Calls `done(texture)` once the item's thumbnail is ready (maybe right away).
## `weapon` picks the model weapon skins are shown on.
func request(item: CosmeticItem, done: Callable, weapon: WeaponData = null) -> void:
	if not can_bake(item):
		return
	var k := key(item, weapon)
	if _cache.has(k):
		done.call(_cache[k])
		return
	_queue.append([item, done, weapon, k])
	set_process(true)


## Forgets the thumbnails asked for and not started yet (a page that shows
## other items now asks again for what it still needs). The bake under way
## finishes and is cached.
func drop_queued() -> void:
	_queue.clear()


## Like request(), for a Prize Print (its finish worn with the print's rolls)
## on `weapon`. Cached per print and weapon.
func request_print(p: Dictionary, done: Callable, weapon: WeaponData = null) -> void:
	var fin := PrizePrints.finish_of(p)
	if fin == null:
		return
	var k := "print:%s@%s" % [p.get("id", ""), weapon.id if weapon else &""]
	if _cache.has(k):
		done.call(_cache[k])
		return
	_queue.append([fin, done, weapon, k, p])
	set_process(true)


static func cached_print(p: Dictionary, weapon: WeaponData = null) -> Texture2D:
	return _cache.get("print:%s@%s" % [p.get("id", ""), weapon.id if weapon else &""])


# One bake at a time: build the scene, render it once, read it back two
# frames later (polled, so a freed Locker never leaves a coroutine behind).
func _process(_delta: float) -> void:
	if _job.is_empty():
		_start_next()
		return
	_frames += 1
	if _frames < 2:
		return
	var image := get_texture().get_image()
	if image:
		_cache[_job[3]] = ImageTexture.create_from_image(image)
		while _cache.size() > MAX_CACHED:
			_cache.erase(_cache.keys()[0])
	_stage.queue_free()
	_stage = null
	_deliver(_job)
	_job = []
	# Start the next bake now rather than next frame: two frames a thumbnail.
	_start_next()


func _start_next() -> void:
	while not _queue.is_empty():
		var job: Array = _queue.pop_at(_next_index())
		var item: CosmeticItem = job[0]
		if _cache.has(job[3]):
			_deliver(job)
			continue
		_stage = _build(item, job[2]) if job.size() < 5 else _weapon({"finish": item, "print": job[4]}, false, job[2])
		if _stage == null:
			continue
		add_child(_stage)
		_rim.light_color = CosmeticItem.rarity_color(item.rarity).lerp(Color.WHITE, 0.25 if item.rarity != CosmeticItem.Rarity.COMMON else 0.6)
		_rim.light_energy = 1.4 if item.rarity == CosmeticItem.Rarity.COMMON else 2.4
		_frame(_stage, item)
		render_target_update_mode = SubViewport.UPDATE_ONCE
		_job = job
		_frames = 0
		return
	set_process(false)


## The queued job to bake next: the first whose picture is on screen now
## (a long tray asks for its cards top to bottom, but the player may be
## looking at the bottom of it), else the oldest.
func _next_index() -> int:
	for i in _queue.size():
		var target := (_queue[i][1] as Callable).get_object() as Control
		if target and _on_screen(target):
			return i
	return 0


## Whether `c` is drawn and at least partly inside its scroll boxes and the window.
static func _on_screen(c: Control) -> bool:
	if not c.is_visible_in_tree():
		return false
	var rect := c.get_global_rect()
	var view := c.get_viewport_rect()
	if not view.intersects(rect):
		return false
	var parent := c.get_parent()
	while parent:
		if parent is Control and (parent as Control).clip_contents and not (parent as Control).get_global_rect().intersects(rect):
			return false
		parent = parent.get_parent()
	return true


func _deliver(job: Array) -> void:
	var done: Callable = job[1]
	if done.is_valid() and _cache.has(job[3]):
		done.call(_cache[job[3]])


func _build(item: CosmeticItem, weapon: WeaponData) -> Node3D:
	match item.slot:
		&"avatar":
			var op := Operators.instantiate(item)
			var anim := Operators.animation_player(op)
			if anim and anim.current_animation != "":
				anim.seek(0.4, true)
				anim.pause()
			op.rotation_degrees.y = 18.0
			return op
		&"weapon_finish":
			return _weapon({"finish": item}, false, weapon)
		&"gloves":
			return _weapon({"arms": item}, true)
		&"weapon_sight":
			# An optic on its own, from the eye's side so its reticle shows;
			# iron sights on the weapon they belong to.
			var optic := WeaponSights.build_optic(item)
			if optic == null:
				return _weapon({}, false, weapon)
			optic.rotation_degrees = Vector3(6, 28, 0)
			return optic
		&"weapon_decal" when not item.params.has("emblem"):
			# A tint of a weapon's own emblem: show it on that weapon.
			return _weapon({"decal": item}, false, GameData.weapon(item.weapon_id))
		&"weapon_charm", &"weapon_decal":
			var lib := WeaponCosmetics.CHARMS_SCENE if item.slot == &"weapon_charm" else WeaponCosmetics.DECALS_SCENE
			var node_name := ("Charm_" + String(item.params.get("charm", ""))) if item.slot == &"weapon_charm" else ("Emblem_" + String(item.params.get("emblem", "")))
			var mesh := WeaponCosmetics.prop_mesh(lib, node_name)
			if mesh == null:
				return null
			var root := Node3D.new()
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			root.add_child(mi)
			if item.slot == &"weapon_decal":
				# Stickers face -X; turn them to the camera and colour them.
				mi.rotation_degrees.y = 90.0
				mi.scale = Vector3.ONE * 0.8
				for i in mesh.get_surface_count():
					var base := mesh.surface_get_material(i) as StandardMaterial3D
					if base:
						mi.set_surface_override_material(i, WeaponCosmetics.sticker_material(item, base))
			else:
				for i in mesh.get_surface_count():
					var base := mesh.surface_get_material(i) as BaseMaterial3D
					var special := Operators.special_material(base) if base else null
					if special:
						mi.set_surface_override_material(i, special)
				mi.rotation_degrees.y = 20.0
				# A turning part (a wheel, a saucer) sits beside the charm in the library.
				var spin_mesh := WeaponCosmetics.prop_mesh(lib, node_name + "Spin")
				if spin_mesh:
					var spin := WeaponCharm.charm_mesh(spin_mesh)
					spin.transform = WeaponCosmetics.prop_transform(lib, node_name + "Spin")
					mi.add_child(spin)
			return root
	return null


## A weapon model (default: the first weapon) wearing `loadout`. arms_only
## shows just the right arm instead of the weapon.
func _weapon(loadout: Dictionary, arms_only: bool, weapon: WeaponData = null) -> Node3D:
	if weapon == null and not GameData.weapons().is_empty():
		weapon = GameData.weapons()[0]
	if weapon == null or weapon.viewmodel == null:
		return null
	var model: Node3D = weapon.viewmodel.instantiate()
	WeaponCosmetics.prepare_preview(model, arms_only)
	WeaponCosmetics.apply(model, weapon, loadout)
	if arms_only:
		# Just the firing hand: hide the weapon and the other arm.
		for node in model.find_children("*", "MeshInstance3D", true, false):
			if not String(node.name).begins_with("ArmR"):
				(node as MeshInstance3D).visible = false
	model.rotation_degrees = Vector3(10, -65, 0) if not arms_only else Vector3(15, 205, 0)
	return model


## Points the camera at the visible geometry of `root` from a little above,
## so that it fills BAND of the picture: every point of every mesh is
## projected, the aim is moved to the middle of the projection, and the
## camera steps back until the nearest corners fit too.
func _frame(root: Node3D, item: CosmeticItem) -> void:
	var corners := PackedVector3Array()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		# The mesh's own points (a turned box's corners would overstate it).
		var faces := mi.mesh.get_faces()
		if faces.size() > MAX_POINTS:
			_add_corners(corners, mi.global_transform * mi.mesh.get_aabb())
			continue
		var xf := mi.global_transform
		for i in range(0, faces.size(), 3):
			corners.append(xf * faces[i])
	if item.slot == &"avatar":
		# Head and shoulders.
		corners.clear()
		_add_corners(corners, AABB(Vector3(-0.38, 1.26, -0.3), Vector3(0.76, 0.8, 0.6)))
	elif item.slot == &"gloves":
		# The hand and cuff (the forearm runs on off-screen).
		var arm := root.find_child("ArmR", true, false) as Node3D
		var hand := arm.global_position if arm else Vector3.ZERO
		corners.clear()
		_add_corners(corners, AABB(hand + Vector3(-0.18, -0.18, -0.15), Vector3(0.3, 0.3, 0.3)))
	if corners.is_empty():
		return
	var back := Vector3(0, 0.22 if item.slot != &"avatar" else 0.08, 1).normalized()
	var basis := Basis.looking_at(-back)
	var right := basis.x
	var up := basis.y
	var centre := Vector3.ZERO
	for p in corners:
		centre += p
	centre /= corners.size()
	# Aim at the middle of the outline as seen from the camera.
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in corners:
		var v := Vector2((p - centre).dot(right), (p - centre).dot(up))
		lo = lo.min(v)
		hi = hi.max(v)
	var mid := (lo + hi) * 0.5
	centre += right * mid.x + up * mid.y
	var b := band(item)
	var tan_y := tan(deg_to_rad(_camera.fov * 0.5)) * b.y
	var tan_x := tan(deg_to_rad(_camera.fov * 0.5)) * b.x
	var dist := 0.0
	for p in corners:
		var l := p - centre
		var z := l.dot(back)
		dist = maxf(dist, z + absf(l.dot(right)) / tan_x)
		dist = maxf(dist, z + absf(l.dot(up)) / tan_y)
	_camera.look_at_from_position(centre + back * dist, centre)


static func _add_corners(out: PackedVector3Array, box: AABB) -> void:
	for i in 8:
		out.append(box.get_endpoint(i))
