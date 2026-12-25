extends RefCounted
## Stills for the level cap of 100 (update 30), several in one run:
##
##   gdx --resolution 1600x900 -- --profile=<scratch copy> --shot=/tmp/cap.png \
##       --shot-scene=menu --shot-run=res://scripts/dev/cap_stills.gd \
##       [--shot-cap=badges,...] [--shot-sizes=1600x900,1024x768]
##
## --shot-cap lists what to save (default: all), each as <shot>_<name>.png:
##   badges   the level badge at LEVELS and every size in use (LevelBadge and
##            LevelEmblem), then every bracket side by side
##   home     the home screen and top bar at each of STANDINGS
##   career   the Career page on the chapter with the next level, the first
##            chapter, the one with the longest name and the last, and at the
##            top level
##   card     the LEVEL CAP 100 card for a save carried over from cap 50 at
##            each of STANDINGS, and for one from before the first rise
##   dev      the developer menu's ACCOUNT tab (the level buttons)
## --shot-sizes repeats the list at each window size; the stills then carry
## the width (<shot>_1024_<name>.png).
##
## With --shot-scene=results it saves <shot>_results.png instead: the results
## screen's CAREER section once its bar has filled (a veteran.json copy
## levels up past 50 there).

## The levels the badge must be judged at: both ends of a bracket, both sides
## of 50, and the widest numbers.
const LEVELS := [1, 9, 10, 50, 51, 99, 100]
## Every size the menus draw a LevelBadge at.
const BADGE_SIZES := [40.0, 52.0, 60.0, 72.0, 132.0]
## Every height the run screens draw a LevelEmblem at.
const EMBLEM_SIZES := [64.0, 84.0, 104.0]
const BACKDROP := Color("1d1338")
## XP to stage the menus at: the old cap, part way up the new road, the top.
const STANDINGS := {50: 559000, 69: 1012000, 100: 5001500}
## The chapter with the longest name (it must fit beside the chapter tabs).
const LONG_CHAPTER := 8

var _shot: Node
var _layer: CanvasLayer
## Goes before every still's name: the window width with --shot-sizes.
var _tag := ""


func run(shot: Node, menu: Node) -> void:
	_shot = shot
	var wanted := String(shot.args.get("cap", "badges,home,career,card,dev")).split(",", false)
	var sizes := String(shot.args.get("sizes", "")).split(",", false)
	if sizes.is_empty():
		await _stills(menu, wanted)
	for item in sizes:
		var wh := item.split("x")
		shot.get_tree().root.size = Vector2i(int(wh[0]), int(wh[1]))
		_tag = wh[0] + "_"
		await _settle(600)
		await _stills(menu, wanted)


func _stills(menu: Node, wanted: PackedStringArray) -> void:
	if menu is RunDirector:
		await _results()
		return
	if wanted.has("badges"):
		await _badges()
		_layer.queue_free()
		_layer = null
	if wanted.has("home"):
		for level: int in STANDINGS:
			_stand(STANDINGS[level])
			menu._show("career", false)
			menu._show("title", false)
			await _save("home_%d" % level, 1200)
	if wanted.has("career"):
		_stand(STANDINGS[69])
		menu._show("career", false)
		var page := menu.page("career") as CareerPage
		await _road(page)
		await _save("career_next", 300)
		var chapters: KitTabs = page._chapters
		for still in [["career_first", 0], ["career_long", LONG_CHAPTER], ["career_last", LevelChapters.count() - 1]]:
			chapters.select(chapters.ids()[still[1]], true)
			await _road(page)
			await _save(still[0], 300)
		_stand(STANDINGS[100])
		menu._show("title", false)
		menu._show("career", false)
		await _road(page)
		await _save("career_top", 300)
		menu._show("title", false)
	if wanted.has("card"):
		for level: int in STANDINGS:
			await _card(menu, 50, STANDINGS[level], "card_%d" % level)
		await _card(menu, 0, Progression.xp_for_level(47), "card_from_40")
		await _card(menu, 50, Progression.xp_for_level(30), "card_30")
	if wanted.has("dev"):
		DevMenu.open(menu)
		await _settle(300)
		var dev := menu.get_tree().root.find_child("DevMenu", true, false)
		(dev.find_children("*", "KitTabs", true, false)[0] as KitTabs).select(&"account", true)
		await _save("dev_levels", 600)
		dev.get_parent().queue_free()
		await _settle(100)


## Saves <shot>_<tag><name>.png once `msec` have passed (animations run on
## the clock, and a frame can take long on a busy machine).
func _save(name: String, msec: int) -> void:
	await _settle(msec)
	await _shot._snap(_tag + name, 2)


func _settle(msec: int) -> void:
	var since := Time.get_ticks_msec()
	await _shot._wait(6)
	while Time.get_ticks_msec() - since < msec:
		await _shot.get_tree().process_frame


## Waits until the Career page has built everything it queued.
func _road(page: CareerPage) -> void:
	await _shot._wait(2)
	while not (page._build.is_idle() and page._road_build.is_idle()):
		await _shot.get_tree().process_frame


## The results screen glides down to its last section once the XP bar has
## filled: wait for that, then bring the CAREER section to the top of its tray.
func _results() -> void:
	await _settle(9000)
	for section: Control in _shot.get_tree().root.find_children("*", "ProgressionResultsSection", true, false):
		var at: Node = section.get_parent()
		while at and not at is ScrollContainer:
			at = at.get_parent()
		if at:
			var scroll := at as ScrollContainer
			scroll.scroll_vertical += int(section.global_position.y - scroll.global_position.y) - UiKit.GAP_S
	await _save("results", 300)


## A full-window backdrop above the menu to stage a sheet on.
func _stage() -> Control:
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.layer = 100
		_shot.get_tree().root.add_child(_layer)
	for old in _layer.get_children():
		old.queue_free()
	var bg := ColorRect.new()
	bg.color = BACKDROP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(bg)
	return bg


## Puts the profile at `xp` and tells the menus.
func _stand(xp: int) -> void:
	Profile.section("progression")["xp"] = xp
	Progression.xp_changed.emit(Progression.xp())


## The card for a save that last saw the cap `seen` (0: none) and holds `xp`.
func _card(menu: Node, seen: int, xp: int, name: String) -> void:
	var progress := Profile.section("progression")
	progress["xp"] = xp
	if seen > 0:
		progress["level_cap"] = seen
	else:
		progress.erase("level_cap")
	progress.erase(CapRaise.RECORD)
	CapRaise.apply()
	Progression.xp_changed.emit(Progression.xp())
	CapCard.offer(menu)
	await _save(name, 900)
	var card := menu.get_node_or_null("CapCard")
	if card:
		card.free()


func _caption(parent: Control, text: String, at: Vector2) -> void:
	var l := UiKit.label(text, UiKit.SIZE_SMALL, UiKit.CREAM)
	l.position = at
	parent.add_child(l)


func _badge(parent: Control, level: int, badge_size: float, center: Vector2) -> void:
	var b := UiKit.level_badge(badge_size)
	b.set_level(level)
	b.position = center - Vector2(badge_size, badge_size) * 0.5
	b.size = Vector2(badge_size, badge_size)
	parent.add_child(b)


func _emblem(parent: Control, level: int, height: float, center: Vector2) -> void:
	var e := LevelEmblem.new(level, height)
	e.position = center - e.custom_minimum_size * 0.5
	e.size = e.custom_minimum_size
	parent.add_child(e)


func _badges() -> void:
	var view := _shot.get_viewport().get_visible_rect().size
	# 1: the levels that matter, small to large.
	var bg := _stage()
	var col := (view.x - 120.0) / LEVELS.size()
	var y := 20.0
	for s: float in BADGE_SIZES + EMBLEM_SIZES:
		var emblem := EMBLEM_SIZES.has(s)
		var row := s * 1.3 + 14.0
		_caption(bg, ("emblem %d" if emblem else "badge %d") % int(s), Vector2(12, y + row * 0.5 - 14.0))
		for i in LEVELS.size():
			var center := Vector2(120.0 + col * (i + 0.5), y + row * 0.5 + s * 0.06)
			if emblem:
				_emblem(bg, LEVELS[i], s, center)
			else:
				_badge(bg, LEVELS[i], s, center)
		y += row
	await _save("badges", 300)
	# 2: every bracket, large and at the top bar's size.
	bg = _stage()
	var brackets: Array[int] = []
	for b in LevelBadge.COLORS.size():
		brackets.append(b * 10 + 5)
	brackets.append(Progression.MAX_LEVEL)
	col = view.x / brackets.size()
	for i in brackets.size():
		_badge(bg, brackets[i], 112.0, Vector2(col * (i + 0.5), 130.0))
		_badge(bg, brackets[i], 60.0, Vector2(col * (i + 0.5), 290.0))
		_emblem(bg, brackets[i], 64.0, Vector2(col * (i + 0.5), 400.0))
		_badge(bg, brackets[i], 40.0, Vector2(col * (i + 0.5), 490.0))
		var name := UiKit.label(str(brackets[i]), UiKit.SIZE_SMALL, LevelBadge.bracket_color(brackets[i]))
		name.position = Vector2(col * (i + 0.5) - 14.0, 540.0)
		bg.add_child(name)
	await _save("brackets", 300)
