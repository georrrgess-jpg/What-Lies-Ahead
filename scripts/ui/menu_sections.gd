class_name MenuSections
extends RefCounted
## The menu's sections, one look everywhere: each page id has an accent
## colour, an icon and a short line saying what it is for. The home screen's
## navigation rows, the top bar's tabs and every page's title plate
## (PageTitle) read them from here, so a section looks the same wherever it
## appears. A page registered by a UiExtension that is not listed here takes
## the extension's own accent and a plain icon.

## Accent of the Prizes page (its capsules' violet).
const PRIZES := Color(0.62, 0.55, 1.0)
## Accent of the Locker (a lighter pink than the PLAY button's).
const LOCKER := Color("ff7cc6")
## Accent of Settings (mint, kept apart from the Arsenal's cyan).
const SETTINGS := Color("6ff0c4")
## Page id -> [accent, what the page is for].
const TABLE := {
	"title": [UiKit.PINK, "Home"],
	"play": [UiKit.PINK, "Pick a world and deploy"],
	"endless": [EndlessCard.EMBER, "Waves without end"],
	"arsenal": [UiKit.CYAN, "Weapons and loadout"],
	"locker": [LOCKER, "Looks and operators"],
	"prizes": [PRIZES, "Prize Prints and capsules"],
	"shop": [Color("ffd84a"), "Deals for Arcade Tokens"],
	"career": [UiKit.AMBER, "Level and contracts"],
	"settings": [SETTINGS, "Controls, video, audio"],
}


## The accent of section `id`.
static func accent(id: String) -> Color:
	if TABLE.has(id):
		return TABLE[id][0]
	var ext := _extension(id)
	return ext.accent if ext else UiKit.CYAN


## One short line on what section `id` is for ("" if none).
static func purpose(id: String) -> String:
	return TABLE[id][1] if TABLE.has(id) else ""


## The icon of section `id`, `icon_size` canvas pixels square.
static func icon(id: String, icon_size := 40.0) -> Control:
	match id:
		"play":
			return UiKit.icon(&"icon_play", icon_size)
		"endless":
			return EndlessEmblem.make(icon_size)
		"arsenal":
			return blaster_icon(icon_size)
		"locker":
			return UiKit.icon(&"icon_star", icon_size)
		"shop":
			return UiKit.icon(&"icon_spark", icon_size)
		"prizes":
			return capsule_icon(icon_size)
		"career":
			return UiKit.level_badge(icon_size + 4.0)
		"title":
			return UiKit.icon(&"icon_home", icon_size)
	return UiKit.icon(&"icon_gear", icon_size)


static func _extension(id: String) -> UiExtension:
	for ext in GameData.ui_extensions(UiExtension.Kind.MENU_PAGE):
		if String(ext.id) == id:
			return ext
	return null


## The Arsenal's icon: a chunky toy blaster in profile.
static func blaster_icon(icon_size := 44.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(icon_size, icon_size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var k := icon_size / 44.0
		var body := PackedVector2Array([Vector2(4, 12), Vector2(34, 12), Vector2(38, 16), Vector2(38, 22),
			Vector2(20, 22), Vector2(16, 36), Vector2(8, 36), Vector2(10, 22), Vector2(4, 22)])
		for i in body.size():
			body[i] *= k
		var outline := body.duplicate()
		outline.append(body[0])
		c.draw_colored_polygon(body, UiKit.CYAN)
		c.draw_polyline(outline, UiKit.INK, 3.0 * k, true)
		c.draw_rect(Rect2(Vector2(38, 15) * k, Vector2(4, 6) * k), UiKit.PINK)
		c.draw_rect(Rect2(Vector2(8, 15) * k, Vector2(20, 3) * k), Color(1, 1, 1, 0.55))
		c.draw_circle(Vector2(30, 17) * k, 2.5 * k, UiKit.AMBER, true, -1.0, true))
	return c


## A prize capsule: a violet dome over a cream base, with a shine.
static func capsule_icon(icon_size := 52.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(icon_size, icon_size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var k := icon_size / 52.0
		var mid := Vector2(26, 26) * k
		c.draw_circle(mid, 22.0 * k, UiKit.INK, true, -1.0, true)
		c.draw_arc(mid, 10.0 * k, PI, TAU, 16, PRIZES, 20.0 * k, true)
		c.draw_arc(mid, 10.0 * k, 0.0, PI, 16, UiKit.CREAM, 20.0 * k, true)
		c.draw_line(Vector2(5, 26) * k, Vector2(47, 26) * k, UiKit.INK, 3.0 * k, true)
		c.draw_circle(mid + Vector2(-8, -9) * k, 4.0 * k, Color(1, 1, 1, 0.75), true, -1.0, true))
	return c
