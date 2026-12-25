extends RefCounted
## Stills for the level cap of 100 (update 30), several in one run:
##
##   gdx --resolution 1600x900 -- --profile=<scratch copy> --shot=/tmp/cap.png \
##       --shot-scene=menu --shot-run=res://scripts/dev/cap_stills.gd [--shot-cap=badges,...]
##
## --shot-cap lists what to save (default: all), each as <shot>_<name>.png:
##   badges   the level badge at LEVELS and every size in use (LevelBadge and
##            LevelEmblem), then every bracket side by side

## The levels the badge must be judged at: both ends of a bracket, both sides
## of 50, and the widest numbers.
const LEVELS := [1, 9, 10, 50, 51, 99, 100]
## Every size the menus draw a LevelBadge at.
const BADGE_SIZES := [40.0, 52.0, 60.0, 72.0, 132.0]
## Every height the run screens draw a LevelEmblem at.
const EMBLEM_SIZES := [64.0, 84.0, 104.0]
const BACKDROP := Color("1d1338")

var _shot: Node
var _layer: CanvasLayer


func run(shot: Node, _menu: Node) -> void:
	_shot = shot
	var wanted := String(shot.args.get("cap", "badges")).split(",", false)
	if wanted.has("badges"):
		await _badges()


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


func _snap(name: String) -> void:
	await _shot._snap(name, 20)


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
	await _snap("badges")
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
	await _snap("brackets")
