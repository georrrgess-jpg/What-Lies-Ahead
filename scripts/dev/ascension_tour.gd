extends RefCounted
## Stills of everything Ascension draws in the menus, in one run (saved as
## <shot>_<name>.png). Run it through the screenshot launcher with a
## renderer, on a copy of tools/fixtures/profiles/mastered.json:
##
##   gdx --resolution 1600x900 --fixed-fps 30 -- --profile=<copy> --shot=/tmp/asc.png \
##       --shot-scene=menu --shot-run=res://scripts/dev/ascension_tour.gd
##
## (--fixed-fps keeps the ceremony's frames on their cues however slow the renderer is.)
##
## --shot-tour-steps=a,b limits it to those steps (default: all of them):
##   sheet     the star row at 16, 24, 48 and 96 px, the tier meter and the rank badge
##   arsenal   the Arsenal with a ready weapon, with two stars, with five, an All-Time Great
##   confirm   the ASCEND confirm dialog
##   calm      the ceremony under Reduce motion (--shot-tour-calm-weapon=<id>)
##   ceremony  seven frames through the ceremony, then its last frame
##             (--shot-tour-weapon=<id>; --shot-tour-master=1 fills its lap first,
##             for a save with no stars: the star's reward card and WEAR IT)
##   career    the Career page: the mastery tray and the STARS header tile
##   home      the home screen (the Arsenal tile's badge), the Play and Locker plates
## The window size comes from --resolution (the smallest probe size is 1024x768).

const SETTLE := 1.0
const ALL_STEPS := "sheet,arsenal,confirm,career,home,calm,ceremony"
## The Arsenal stills: a weapon ready for its first star, one with two stars
## mid-lap, one with five, an All-Time Great, one with a star and the next ready.
const ARSENAL_WEAPONS: Array[StringName] = [&"scatter_blaster", &"ion_carbine", &"arc_coil", &"pulse_pistol", &"bumper_lobber"]
## Seconds into the ceremony of each frame: the lights, the count, the rush,
## the strike, the star over the turning weapon, the drop, the marquee.
const CEREMONY_TIMES: Array[float] = [0.5, 1.4, 2.5, 2.95, 3.8, 4.5, 5.3]

var _shot: Node
var _tree: SceneTree
var _menu: Node


func run(shot: Node, menu: Node) -> void:
	_shot = shot
	_menu = menu
	_tree = shot.get_tree()
	var steps := String(shot.args.get("tour-steps", ALL_STEPS)).split(",", false)
	for step in steps:
		match step:
			"sheet":
				await _sheet()
			"arsenal":
				await _arsenal()
			"confirm":
				await _confirm()
			"calm":
				await _ceremony(true)
			"ceremony":
				await _ceremony(false)
			"career":
				await _page("career", "career")
			"home":
				await _page("title", "home")
				await _page("play", "play")
				_menu._show("locker", false)
				_menu.page("locker").show_category(&"weapon_finish")
				await _page("locker", "locker")


## Waits `seconds` of game time (the clock the menus animate on).
func _wait(seconds: float) -> void:
	await _tree.create_timer(seconds).timeout


## Opens menu page `id` and saves it as `name` once its cards are built and
## have settled.
func _page(id: String, name: String) -> void:
	_menu._show(id, false)
	await _wait(SETTLE * 3.0)
	await _save(name)


## Waits until the Arsenal's weapon pictures are drawn.
func _wait_pictures(page: ArsenalPage) -> void:
	while page._thumbs._busy:
		await _tree.process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var file := "%s_%s.png" % [String(_shot.path).get_basename(), name]
	var err := _tree.root.get_texture().get_image().save_png(file)
	print("[tour] saved %s error=%d" % [file, err])


# --- the Arsenal --------------------------------------------------------------------

## The Arsenal page showing `id` (opened if it is not).
func _arsenal_page(id: StringName) -> ArsenalPage:
	_menu._show("arsenal")
	var page := _menu.page("arsenal") as ArsenalPage
	page._select(GameData.weapon(id))
	page._preview.flush()
	return page


func _arsenal() -> void:
	for id in ARSENAL_WEAPONS:
		await _wait_pictures(_arsenal_page(id))
		await _wait(SETTLE)
		await _save("arsenal_%s" % id)


func _confirm() -> void:
	var page := _arsenal_page(ARSENAL_WEAPONS[0])
	await _wait(SETTLE)
	var dialog := page._ascend_selected()
	await _wait(0.7)
	await _save("confirm")
	dialog._close(false)
	await _wait(0.4)


## The ceremony for one press: frames through the show, then the last frame
## (`calm`: under Reduce motion, the last frame only).
func _ceremony(calm: bool) -> void:
	var id := StringName(_shot.args.get("tour-calm-weapon" if calm else "tour-weapon", "bumper_lobber" if calm else "scatter_blaster"))
	if String(_shot.args.get("tour-master", "0")) == "1":
		DevTools.master_weapon(GameData.weapon(id))
	var page := _arsenal_page(id)
	await _wait(SETTLE)
	var was_calm: bool = Profile.data["settings"].get("reduce_motion", false)
	Profile.data["settings"]["reduce_motion"] = calm
	var ceremony := page._ascend(GameData.weapon(id))
	var tag := "calm" if calm else "ceremony"
	if not calm:
		var clock := 0.0
		for i in CEREMONY_TIMES.size():
			await _wait(CEREMONY_TIMES[i] - clock)
			clock = CEREMONY_TIMES[i]
			await _save("%s_%d" % [tag, i + 1])
	if not ceremony.is_settled():
		await ceremony.settled
	await _wait(0.8)
	await _save("%s_end" % tag)
	ceremony.close()
	await ceremony.finished
	Profile.data["settings"]["reduce_motion"] = was_calm
	await _wait(0.3)
	await _save("%s_after" % tag)


# --- the widget sheet ---------------------------------------------------------------

## Every state of the three mastery widgets on one screen.
func _sheet() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	_menu.add_child(layer)
	var bg := ColorRect.new()
	bg.color = UiKit.NAVY
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	layer.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	margin.add_child(col)
	col.add_child(UiKit.sign_label("STAR ROW  ·  16, 24, 48, 96 PX", UiKit.SIZE_LABEL, UiKit.AMBER))
	for px: float in [16.0, 24.0, 48.0, 96.0]:
		var row := _row(col, "%d px" % int(px))
		for state in [[0, false, false], [2, false, false], [2, false, true], [5, false, false], [5, true, false]]:
			var stars := StarRow.make(px)
			stars.set_stars(state[0], state[1], state[2])
			row.add_child(_centred(stars))
		if px <= 24.0:
			for n in [1, 3, 5]:
				var held := StarRow.make(px, 0)
				held.set_stars(n)
				row.add_child(_centred(held))
			var plate := UiKit.card_panel()
			var on_card := StarRow.make(px)
			on_card.set_stars(3)
			plate.add_child(on_card)
			row.add_child(_centred(plate))
	col.add_child(UiKit.sign_label("TIER METER", UiKit.SIZE_LABEL, UiKit.AMBER))
	var meters := GridContainer.new()
	meters.columns = 3
	meters.add_theme_constant_override("h_separation", 40)
	meters.add_theme_constant_override("v_separation", 12)
	col.add_child(meters)
	for state in [[0, 0.0, 0, 18.0], [3, 0.4, 0, 18.0], [7, 0.6, 0, 18.0], [9, 0.5, 0, 18.0], [10, 0.0, 0, 18.0], [4, 0.3, 2, 18.0],
			[0, 0.0, 1, 18.0], [6, 0.8, 0, 10.0], [10, 0.0, 5, 10.0]]:
		var meter := TierMeter.make(10, state[3])
		meter.custom_minimum_size.x = 440
		meter.set_ascension(state[2])
		meter.set_ranks(state[0], 10, state[1])
		meters.add_child(meter)
	var flat := RankPips.make(UiKit.AMBER)
	flat.custom_minimum_size.x = 440
	flat.set_ranks(4, 10, 0.5)
	meters.add_child(flat)
	col.add_child(UiKit.sign_label("RANK BADGE  ·  100, 62, 40, 28 PX", UiKit.SIZE_LABEL, UiKit.AMBER))
	for px: float in [100.0, 62.0, 40.0, 28.0]:
		var row := _row(col, "%d px" % int(px))
		for state in [[0, 0, false], [2, 0, false], [5, 0, false], [8, 0, false], [9, 0, false], [10, 0, false],
				[0, 1, false], [4, 2, false], [7, 3, false], [10, 4, false], [3, 5, false], [10, 5, true]]:
			row.add_child(_centred(RankBadge.make(state[0], px, state[1], state[2])))
		if px == 100.0:
			for tex_px in [96, 32]:
				var tex := TextureRect.new()
				tex.texture = StarRow.texture(96)
				tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tex.custom_minimum_size = Vector2(tex_px, tex_px)
				row.add_child(_centred(tex))
	await _wait(SETTLE)
	await _save("sheet")
	layer.queue_free()
	await _wait(0.1)


func _row(parent: Control, caption: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	var text := UiKit.label(caption, UiKit.SIZE_SMALL, UiKit.MUTED)
	text.custom_minimum_size.x = 70
	row.add_child(text)
	parent.add_child(row)
	return row


static func _centred(c: Control) -> Control:
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c
