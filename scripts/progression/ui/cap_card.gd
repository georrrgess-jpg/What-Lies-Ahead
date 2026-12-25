class_name CapCard
extends Control
## One-time card for a save from before the level cap rose to 100 (see
## CapRaise): the level the save stands at now, the Arcade Tokens its new
## levels paid, the weapons they unlocked, the rewards waiting in the Locker,
## the new chapters of the level road and the way to Career. The main menu
## offers it once the intro has finished; a new profile never sees it.
##
##   CapCard.offer(menu)     # shows it if this save is owed it

## Width of the text beside the badges.
const TEXT_WIDTH := 620.0
## At most this many weapon names are spelled out.
const NAMED_WEAPONS := 3

## What the carry-over did (CapRaise.record()).
var record := {}


## Shows the card on `menu` (the MainMenu) if this save has not seen it,
## after the welcome flow if that is up.
static func offer(menu: Node) -> void:
	if not CapRaise.wants_card() or menu.has_node("CapCard"):
		return
	var card := CapCard.new()
	card.name = "CapCard"
	card.record = CapRaise.record()
	var first := menu.get_node_or_null("WelcomeBackCard")
	if first == null:
		first = menu.get_node_or_null("FirstRunFlow")
	if first == null:
		menu.add_child(card)
	else:
		first.tree_exited.connect(_follow.bind(menu, card), CONNECT_ONE_SHOT)


## The welcome flow closed: the card takes its place, unless the menu went with it.
static func _follow(menu: Node, card: CapCard) -> void:
	if is_instance_valid(menu) and menu.is_inside_tree():
		menu.add_child.call_deferred(card)
	else:
		card.free()


func _ready() -> void:
	CapRaise.mark_card_shown()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 40
	var dim := ColorRect.new()
	dim.color = Color(UiKit.INK, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var board := UiKit.signboard()
	board.set_padding(44, 30)
	center.add_child(board)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiKit.GAP_M)
	board.add_child(col)
	col.add_child(UiKit.marquee("LEVEL CAP %d" % Progression.MAX_LEVEL, 56))
	col.add_child(_standing())
	var first := LevelChapters.of_level(int(CapRaise.STEPS[-2]["cap"]) + 1)
	col.add_child(UiKit.section("NEW ON THE LEVEL ROAD", "%d chapters, a badge for each" % (LevelChapters.count() - first), UiKit.AMBER))
	col.add_child(_chapters(first))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", UiKit.GAP_L)
	col.add_child(buttons)
	var career := UiKit.sign_button("SEE THE LEVEL ROAD", SignButton.Kind.GOLD, 34)
	career.name = "FirstFocus"
	career.pressed.connect(_close.bind(true))
	buttons.add_child(career)
	var later := UiKit.sign_button("LATER", SignButton.Kind.SECONDARY, 30)
	later.pressed.connect(_close.bind(false))
	buttons.add_child(later)
	UiFx.pop_in(board)
	UiSound.sparks()
	career.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close(false)


## Where the save stands: its badge (and the one it had, if it moved up)
## beside the level, the Tokens paid and what the new levels brought.
func _standing() -> Control:
	var level := int(record.get("level", Progression.level()))
	var before := int(record.get("level_before", level))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UiKit.GAP_L)
	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", UiKit.GAP_S)
	badges.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badges)
	if level > before:
		badges.add_child(_badge(before, 84.0))
		var arrow := UiKit.icon(&"icon_arrow_right", 34.0, UiKit.AMBER)
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badges.add_child(arrow)
	badges.add_child(_badge(level, 132.0))
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.custom_minimum_size.x = TEXT_WIDTH
	text.add_theme_constant_override("separation", UiKit.GAP_XS)
	row.add_child(text)
	text.add_child(UiKit.sign_label(("YOU ARE NOW LEVEL %d" if level > before else "YOU ARE LEVEL %d") % level, 46))
	text.add_child(UiKit.body(_story(level, before), TEXT_WIDTH, UiKit.SIZE_BODY, UiKit.CREAM))
	var sparks := int(record.get("sparks", 0))
	if sparks > 0:
		var pay := HBoxContainer.new()
		pay.add_theme_constant_override("separation", UiKit.GAP_M)
		var levels := level - int(record.get("from", before))
		pay.add_child(UiKit.label("LEVEL PAY  ·  %d %s" % [levels, "LEVEL" if levels == 1 else "LEVELS"], UiKit.SIZE_LABEL, UiKit.AMBER, true))
		pay.add_child(UiKit.price_tag(sparks, 38))
		text.add_child(pay)
	for line in _gains():
		text.add_child(_gain_row(line))
	return row


## What the new cap means for this save, in two short lines at most.
func _story(level: int, before: int) -> String:
	if level > before:
		return "The XP you earned at the old top level counted in full.\nYou moved up %d %s." % [level - before, "level" if level - before == 1 else "levels"]
	if level >= int(record.get("from", Progression.MAX_LEVEL)):
		return "You were at the top. The level road now runs on to level %d." % Progression.MAX_LEVEL
	return "The level road now runs on to level %d,\nwith a reward at every level." % Progression.MAX_LEVEL


## Lines for what the levels gained brought: weapons by name, rewards by count.
func _gains() -> PackedStringArray:
	var lines := PackedStringArray()
	var names := PackedStringArray()
	for id in record.get("weapons", []):
		var weapon := GameData.weapon(StringName(id))
		if weapon:
			names.append(weapon.display_name)
	if not names.is_empty():
		var more := names.size() - NAMED_WEAPONS
		var shown := ", ".join(names.slice(0, NAMED_WEAPONS)) + (" and %d more" % more if more > 0 else "")
		lines.append("%s unlocked: %s" % ["Weapon" if names.size() == 1 else "Weapons", shown])
	var items := (record.get("items", []) as Array).size()
	if items > 0:
		lines.append("%d %s waiting in your Locker" % [items, "reward is" if items == 1 else "rewards are"])
	return lines


func _gain_row(line: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiKit.GAP_S)
	var star := UiKit.icon(&"icon_star", 24.0, UiKit.AMBER)
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(star)
	row.add_child(UiKit.body(line, TEXT_WIDTH - 36.0, UiKit.SIZE_BODY, UiKit.CREAM))
	return row


## The chapters from `first` on (those past the old cap), each under the
## badge its levels wear, and the top level's badge at the end.
func _chapters(first: int) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UiKit.GAP_S)
	for chapter in range(first, LevelChapters.count()):
		row.add_child(_chapter_tile(LevelChapters.first_level(chapter), LevelChapters.title(chapter), "Levels " + LevelChapters.range_text(chapter)))
	row.add_child(_chapter_tile(Progression.MAX_LEVEL, "Top level", "The crown"))
	return row


func _chapter_tile(level: int, title: String, note: String) -> Control:
	var tile := VBoxContainer.new()
	tile.custom_minimum_size.x = 168
	tile.add_theme_constant_override("separation", 0)
	var badge := _badge(level, 72.0)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# Room for the trim that stands above the shield.
	tile.add_child(UiKit.spacer(72.0 * LevelBadge.ART_OVERHANG))
	tile.add_child(badge)
	tile.add_child(UiKit.spacer(UiKit.GAP_XS))
	var name_label := UiKit.label(title.to_upper(), UiKit.SIZE_SMALL, LevelBadge.bracket_color(level), true)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.add_child(name_label)
	var note_label := UiKit.label(note, UiKit.SIZE_SMALL, UiKit.MUTED)
	note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.add_child(note_label)
	return tile


func _badge(level: int, badge_size: float) -> LevelBadge:
	var badge := UiKit.level_badge(badge_size)
	badge.set_level(level)
	return badge


func _close(to_career: bool) -> void:
	var menu := get_parent()
	queue_free()
	if to_career and menu.has_method("page") and menu.page("career") != null:
		menu.call("_open_from_here", "career")
