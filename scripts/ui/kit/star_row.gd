class_name StarRow
extends Control
## Ascension stars (docs/ASCENSION.md): a row of marquee stars, the held ones
## in gold, the rest dark sockets. The star is drawn here in code, so it is
## the same glyph on every surface and at every size: a stout five-point
## star cut into ten facets (lit on the left of each arm), on a dark backing,
## with a marquee bulb on every tip once it is big enough to carry them.
## An All-Time Great's stars are prismatic.
##
##   var row := StarRow.make(24.0)
##   row.set_weapon(&"ion_carbine")        # its stars, ready socket, prismatic
##   row.set_stars(2)                      # or by hand: two of five held
##   StarRow.make(16.0, 0)                 # held stars only, no sockets (chips)
##   StarRow.draw_star(self, at, 18.0)     # one star inside another _draw
##   StarRow.texture(96)                   # one star as a texture (3D labels)
##
## Nothing runs per frame unless the row shows prismatic stars or a socket
## that is ready to be filled, and not then under Reduce motion.

## How a star is drawn.
enum Look { GOLD, SOCKET, PRISMATIC }

## The notches between the points, as a share of the points' radius: stout,
## so the star still reads as a star at 16 pixels.
const INNER := 0.52
## The gold face, as a share of the backing star behind it.
const FACE := 0.84
## Space between stars, as a share of their height.
const GAP := 0.14
## Smallest star (pixels across) that gets its ten facets, and its tip bulbs.
const FACET_SIZE := 20.0
const BULB_SIZE := 40.0
const SOCKET_EDGE := Color("4a3b86")

## Stars held, of `_count` shown (sockets for the rest).
var _held := 0
var _count := 5
var _prismatic := false
## The first empty socket glows: the star can be claimed now.
var _ready_next := false
var _height := 24.0
var _time := 0.0
## 0-1 flash per star (set by pop()).
var _flash := PackedFloat32Array()

## Star textures made so far, by size and look (texture()).
static var _textures := {}


## A row `height` pixels tall. `sockets` is how many places it shows (the
## held stars and dark sockets for the rest); -1 = every star a weapon can
## hold, 0 = the held stars only (the row hides itself while there are none).
static func make(height := 24.0, sockets := -1) -> StarRow:
	var row := StarRow.new()
	row._height = height
	row._count = Mastery.max_stars() if sockets < 0 else sockets
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row._fit()
	return row


## Shows `held` stars; `prismatic` for an All-Time Great; `ready_next` makes
## the next socket glow (the weapon can be ascended).
func set_stars(held: int, prismatic := false, ready_next := false) -> void:
	_held = maxi(0, held)
	_prismatic = prismatic
	_ready_next = ready_next
	_fit()
	set_process(_animated())
	queue_redraw()


## Shows what `weapon_id` holds.
func set_weapon(weapon_id: StringName) -> void:
	set_stars(Mastery.stars(weapon_id), Mastery.is_all_time_great(weapon_id), Mastery.can_ascend(weapon_id))


## Stars held, as shown.
func held() -> int:
	return _held


## Centre of star `index` (0 = the first), in this control's coordinates.
func star_center(index: int) -> Vector2:
	var places := _places()
	var total := places * _height + maxi(0, places - 1) * _height * GAP
	var x0 := (size.x - total) * 0.5
	return Vector2(x0 + index * _height * (1.0 + GAP) + _height * 0.5, size.y * 0.5)


## A white flash on star `index` that fades (a star just landed).
func pop(index: int) -> void:
	if index < 0 or index >= _places():
		return
	_flash.resize(_places())
	_flash[index] = 1.0
	set_process(true)
	queue_redraw()


func _ready() -> void:
	set_process(_animated())


func _process(delta: float) -> void:
	_time += delta
	var flashing := false
	for i in _flash.size():
		_flash[i] = maxf(0.0, _flash[i] - delta * 1.6)
		flashing = flashing or _flash[i] > 0.0
	if not flashing and not _animated():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var r := _height * 0.5
	for i in _places():
		var c := star_center(i)
		if i < _held:
			draw_star(self, c, r, Look.PRISMATIC if _prismatic else Look.GOLD, _time, 0.0, float(i) / maxf(1.0, _places()))
		else:
			var glow := 0.0
			if _ready_next and i == _held:
				glow = 0.75 if Settings.reduce_motion() else 0.725 + 0.275 * sin(_time * 4.0)
			draw_star(self, c, r, Look.SOCKET, _time, glow)
		if i < _flash.size() and _flash[i] > 0.0:
			draw_colored_polygon(points(c, r * (1.0 + 0.5 * (1.0 - _flash[i]))), Color(1, 1, 1, _flash[i] * 0.9))


## Places drawn: the sockets asked for, never fewer than the held stars
## plus the socket that is ready to be filled.
func _places() -> int:
	return maxi(_count, _held + (1 if _ready_next else 0))


## Whether the row moves: prismatic stars shimmer and a ready socket pulses,
## unless Reduce motion is on.
func _animated() -> bool:
	return (_prismatic and _held > 0 or _ready_next) and not Settings.reduce_motion()


## Sizes the row to the stars it draws; a row with none is hidden.
func _fit() -> void:
	var places := _places()
	custom_minimum_size = Vector2(places * _height + maxi(0, places - 1) * _height * GAP, _height)
	visible = places > 0


# --- the glyph ----------------------------------------------------------------------

## The star's outline round `center`: ten points, a tip first (pointing up).
static func points(center: Vector2, radius: float, inner := INNER) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + TAU * i / 10.0
		pts.append(center + Vector2(cos(a), sin(a)) * radius * (1.0 if i % 2 == 0 else inner))
	return pts


## Draws one star on `ci`, `radius` from centre to tip. `time` moves the
## prismatic colours and `phase` (0-1) shifts them, so the stars of a row
## differ and a small prismatic row still reads as a rainbow; `glow` (0-1)
## lights a socket's edge in gold.
static func draw_star(ci: CanvasItem, center: Vector2, radius: float, look := Look.GOLD, time := 0.0, glow := 0.0, phase := 0.0) -> void:
	var across := radius * 2.0
	if look == Look.SOCKET:
		ci.draw_colored_polygon(points(center, radius), Color(UiKit.INK, 0.9))
		var edge := SOCKET_EDGE.lerp(gold(), glow)
		var rim := points(center, radius * 0.86)
		rim.append(rim[0])
		ci.draw_polyline(rim, edge, maxf(1.0, across * (0.06 + 0.05 * glow)), true)
		if glow > 0.0:
			ci.draw_colored_polygon(points(center, radius * 0.5), Color(gold(), 0.35 * glow))
		return
	ci.draw_colored_polygon(points(center, radius), UiKit.INK)
	var face := points(center, radius * FACE)
	if across < FACET_SIZE:
		ci.draw_colored_polygon(face, facet_color(look, 0, time, phase).lerp(facet_color(look, 1, time, phase), 0.35))
	else:
		for i in 10:
			ci.draw_colored_polygon(PackedVector2Array([center, face[i], face[(i + 1) % 10]]), facet_color(look, i, time, phase))
		var rim := face.duplicate()
		rim.append(face[0])
		ci.draw_polyline(rim, Color(1, 1, 1, 0.55), maxf(1.0, across * 0.022), true)
	if across >= BULB_SIZE:
		for i in range(0, 10, 2):
			var at := center + (face[i] - center) * 0.8
			ci.draw_circle(at, across * 0.05, Color(1.0, 0.96, 0.8, 0.35))
			ci.draw_circle(at, across * 0.028, Color(1.0, 1.0, 0.94))


## Colour of facet `i` (0-9, clockwise from the left half of the top point):
## the left facet of every arm catches the light.
static func facet_color(look: Look, i: int, time := 0.0, phase := 0.0) -> Color:
	var lit := i % 2 == 1
	# The upper arms are brighter than the lower ones: light from above.
	var height := 0.5 + 0.5 * cos(TAU * (i + 0.5) / 10.0)
	if look == Look.PRISMATIC:
		# Both facets of an arm share its hue: arm 0 is the top point.
		var hue := fposmod(float(int((i + 1) * 0.5) % 5) / 5.0 + phase + time * 0.12, 1.0)
		return Color.from_hsv(hue, 0.42 if lit else 0.62, 1.0 if lit else 0.86)
	var base := gold()
	var shade := base.darkened(0.3).lerp(base.darkened(0.1), height)
	var light := Mastery.curve.star_highlight.lerp(base.lightened(0.25), 1.0 - height)
	return light if lit else shade


## The stars' gold (MasteryCurve.star_color).
static func gold() -> Color:
	return Mastery.curve.star_color


## One star as a square texture `px` across, for 3D labels and sprites
## (drawn pixel by pixel from the same outline and facets). Cached per size.
static func texture(px := 96, prismatic := false) -> ImageTexture:
	var key := "%d%s" % [px, "p" if prismatic else ""]
	if _textures.has(key):
		return _textures[key]
	var look := Look.PRISMATIC if prismatic else Look.GOLD
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var c := Vector2(px, px) * 0.5
	var back := points(c, px * 0.5)
	var face := points(c, px * 0.5 * FACE)
	# 3 x 3 samples per pixel: smooth edges without a viewport.
	var offsets := [1.0 / 6.0, 0.5, 5.0 / 6.0]
	for y in px:
		for x in px:
			var sum := Color(0, 0, 0, 0)
			for oy: float in offsets:
				for ox: float in offsets:
					var p := Vector2(x + ox, y + oy)
					var col := Color(0, 0, 0, 0)
					if Geometry2D.is_point_in_polygon(p, face):
						# Facet i lies between outline points i and i + 1.
						var turn := fposmod((p - c).angle() + PI * 0.5, TAU) / TAU
						col = facet_color(look, clampi(int(turn * 10.0), 0, 9))
					elif Geometry2D.is_point_in_polygon(p, back):
						col = UiKit.INK
					sum += Color(col.r * col.a, col.g * col.a, col.b * col.a, col.a)
			var a := sum.a / 9.0
			img.set_pixel(x, y, Color(sum.r / 9.0 / maxf(a, 0.001), sum.g / 9.0 / maxf(a, 0.001), sum.b / 9.0 / maxf(a, 0.001), a) if a > 0.0 else Color(0, 0, 0, 0))
	var tex := ImageTexture.create_from_image(img)
	_textures[key] = tex
	return tex
