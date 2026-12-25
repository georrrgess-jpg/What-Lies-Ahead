class_name CareerPage
extends MenuPage
## Career: where the player stands and what comes next, on one screen.
##   - The level road, beside the level and its XP bar: one chapter of ten
##     levels at a time (LevelChapters), every level's reward as a card on a
##     road that scrolls sideways (claimed, NEXT, upcoming). The row of
##     chapter tabs over it, A / D or the pad's triggers change chapter; the
##     page opens on the chapter that holds the next level.
##   - Goals: the three active contracts and the long-term milestones.
##   - Weapon mastery: a card per weapon with tier, rank and the next reward.
##   - Lifetime numbers in the header row.
## Whatever has the keyboard focus (or the pointer) is explained in the line
## under its section. Enter on a road reward or a weapon opens it in the
## Locker. Registered by data/ui/career.tres.

## Claimed levels kept in view to the left of the next one.
const ROAD_LEAD := 2
const MASTERY_COLUMNS := 4
## Road levels built per frame.
const ROAD_CHUNK := 4

var _header: HBoxContainer
var _level_slot: MarginContainer
var _road_title: Label
var _road_note: Label
var _chapters: KitTabs
var _road_scroll: ScrollContainer
var _road: HBoxContainer
var _road_detail: Label
## The chapter on the road (-1 before the first one is built).
var _chapter := -1
## Builds the road's cards; separate from _build so changing chapter never
## drops the rest of the page.
var _road_build: BuildQueue
## The pad trigger held down (-1 left, 1 right), so one pull is one step.
var _trigger_held := 0
var _contracts: MarginContainer
var _milestones: HBoxContainer
var _goal_detail: Label
var _goal_note: Label
var _milestone_note: Label
var _mastery: GridContainer
var _mastery_detail: Label
var _thumbs: CosmeticThumbs
var _next_card: Control
## Hash of what the cards were last built from.
var _state := 0
var _build: BuildQueue


func uses_shell_header() -> bool:
	return true


func header_extra() -> Control:
	return _header


func _ready() -> void:
	_thumbs = CosmeticThumbs.new()
	add_child(_thumbs)
	_build = BuildQueue.new()
	add_child(_build)
	_road_build = BuildQueue.new()
	add_child(_road_build)
	_header = HBoxContainer.new()
	_header.alignment = BoxContainer.ALIGNMENT_END
	_header.add_theme_constant_override("separation", UiKit.GAP_S)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", UiKit.GAP_M)
	add_child(col)
	col.add_child(_build_road())
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UiKit.GAP_L)
	col.add_child(row)
	row.add_child(_build_goals())
	row.add_child(_build_mastery())


func refresh() -> void:
	if _road == null:
		return
	# Rebuilding every card costs several frames: only when what the page
	# shows changed (progress, mastery, level records, the day's contracts).
	var state := _content_state()
	var home := LevelChapters.of_level(_next_level())
	if state == _state:
		UiFx.stagger_in(_mastery.get_children())
		if _chapter == home:
			_show_next_level.call_deferred()
		else:
			_show_chapter(home)
		return
	_state = state
	# Built a few cards per frame while the page slides in.
	_build.clear()
	_build.add(_fill_header)
	_build.add(func():
		_clear(_level_slot)
		_level_slot.add_child(CareerCards.level_block()))
	_build.add(_fill_goals)
	_build.add(func():
		_fill_mastery()
		UiFx.stagger_in(_mastery.get_children()))
	_build.add(_show_chapter.bind(home))


## Builds the cards ahead of the first visit (refresh() queues them).
func prewarm(queue: BuildQueue) -> void:
	queue.add(refresh)


## A hash of everything the cards are built from.
func _content_state() -> int:
	return hash([Profile.section("progression"), Profile.data.get("mastery"), Profile.data.get("levels"),
		Profile.data["sections"].get(Mastery.SECTION), Wallet.lifetime_earned(), Time.get_date_string_from_system()])


func first_focus() -> Control:
	return _next_card


## A / D and the pad's triggers step through the chapters of the road.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or KitDialog.open_count > 0:
		return
	var step := 0
	if event.is_action_pressed("move_left"):
		step = -1
	elif event.is_action_pressed("move_right"):
		step = 1
	elif event is InputEventJoypadMotion:
		step = _trigger_step(event as InputEventJoypadMotion)
	if step != 0:
		_chapters.step(step)
		get_viewport().set_input_as_handled()


## -1 / 1 once per pull of the left / right trigger.
func _trigger_step(event: InputEventJoypadMotion) -> int:
	var side := 0
	if event.axis == JOY_AXIS_TRIGGER_LEFT:
		side = -1
	elif event.axis == JOY_AXIS_TRIGGER_RIGHT:
		side = 1
	if side == 0:
		return 0
	if event.axis_value < 0.3 and _trigger_held == side:
		_trigger_held = 0
	elif event.axis_value > 0.6 and _trigger_held != side:
		_trigger_held = side
		return side
	return 0


# --- layout ---------------------------------------------------------------------

## The level block and the road of level rewards on one signboard.
func _build_road() -> Control:
	var board := UiKit.signboard()
	board.set_padding(30, 24)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiKit.GAP_L)
	board.add_child(row)
	_level_slot = MarginContainer.new()
	_level_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_level_slot)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", UiKit.GAP_XS)
	row.add_child(col)
	# The chapter tabs head the road, with the chapter's name at their end.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UiKit.GAP_M)
	col.add_child(head)
	_chapters = KitTabs.make(UiKit.SIZE_SMALL, true)
	_chapters.add_theme_constant_override("separation", UiKit.GAP_XS)
	for chapter in LevelChapters.count():
		var tab := _chapters.add_tab(StringName(str(chapter)), LevelChapters.range_text(chapter))
		tab.tooltip_text = LevelChapters.title(chapter)
	_chapters.tab_changed.connect(func(id: StringName) -> void: _show_chapter(int(String(id))))
	head.add_child(_chapters)
	_road_title = UiKit.label("", UiKit.SIZE_LABEL, UiKit.CYAN, true)
	_road_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_road_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_road_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_road_title.clip_text = true
	head.add_child(_road_title)
	_road_scroll = ScrollContainer.new()
	_road_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_road_scroll.follow_focus = true
	_road_scroll.custom_minimum_size.y = CareerCards.ROAD_CARD.y + 44
	col.add_child(_road_scroll)
	var pad := MarginContainer.new()
	for side in ["left", "top", "right"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	pad.add_theme_constant_override("margin_bottom", 10)
	_road_scroll.add_child(pad)
	_road = HBoxContainer.new()
	_road.add_theme_constant_override("separation", 0)
	pad.add_child(_road)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", UiKit.GAP_M)
	col.add_child(foot)
	_road_detail = _detail_line()
	_road_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_road_detail)
	_road_note = UiKit.label("", UiKit.SIZE_SMALL, UiKit.MUTED)
	foot.add_child(_road_note)
	return board


## Contracts and milestones.
func _build_goals() -> Control:
	var board := UiKit.signboard()
	board.custom_minimum_size.x = 760
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiKit.GAP_S)
	board.add_child(col)
	var contracts_head := UiKit.section("CONTRACTS", " ")
	_goal_note = contracts_head.get_child(2) as Label
	col.add_child(contracts_head)
	_contracts = MarginContainer.new()
	col.add_child(_contracts)
	var milestones_head := UiKit.section("MILESTONES", " ", UiKit.AMBER)
	_milestone_note = milestones_head.get_child(2) as Label
	col.add_child(milestones_head)
	_milestones = HBoxContainer.new()
	_milestones.add_theme_constant_override("separation", UiKit.GAP_S)
	col.add_child(_milestones)
	col.add_child(UiKit.filler())
	_goal_detail = _detail_line()
	_goal_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal_detail.max_lines_visible = 2
	_goal_detail.clip_text = false
	_goal_detail.custom_minimum_size.y = 64
	col.add_child(_goal_detail)
	return board


func _build_mastery() -> Control:
	var tray := UiKit.metal_frame(34)
	tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiKit.GAP_S)
	tray.add_child(col)
	col.add_child(UiKit.section("WEAPON MASTERY", "Ten ranks per weapon, a reward at each, then five stars"))
	# More weapons than rows fit: the tiles scroll inside the tray.
	var scroll := UiKit.scroll()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_mastery = GridContainer.new()
	_mastery.columns = MASTERY_COLUMNS
	_mastery.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mastery.add_theme_constant_override("h_separation", UiKit.GAP_S)
	_mastery.add_theme_constant_override("v_separation", UiKit.GAP_S)
	scroll.add_child(_mastery)
	_mastery_detail = _detail_line()
	col.add_child(_mastery_detail)
	return tray


## The line under a section that explains the focused tile.
func _detail_line() -> Label:
	var l := UiKit.label("", UiKit.SIZE_SMALL, UiKit.CREAM)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	return l


# --- content --------------------------------------------------------------------

## Lifetime numbers, right of the marquee.
func _fill_header() -> void:
	_clear(_header)
	var clears := 0
	for key in Profile.data["levels"]:
		clears += int(Profile.data["levels"][key].get("clears", 0))
	_header.add_child(CareerCards.stat_tile("ZOMBIES POPPED", Wallet.format(Mastery.total_kills())))
	_header.add_child(CareerCards.stat_tile("MELEE KILLS", Wallet.format(Progression.melee_kills())))
	_header.add_child(CareerCards.stat_tile("LEVEL CLEARS", Wallet.format(clears)))
	_header.add_child(CareerCards.stat_tile("RUNS", Wallet.format(int(Profile.section("progression").get("runs_played", 0)))))
	_header.add_child(CareerCards.stat_tile("CONTRACTS", Wallet.format(ContractBoard.completed_count())))
	_header.add_child(CareerCards.stat_tile("TOKENS EARNED", Wallet.format(Wallet.lifetime_earned()), Wallet.COLOR))
	if Mastery.total_stars() > 0:
		_header.add_child(CareerCards.stat_tile("STARS", str(Mastery.total_stars()), StarRow.gold()))


## The level the road leads to next (the top level once it is reached).
func _next_level() -> int:
	return mini(Progression.level() + 1, Progression.MAX_LEVEL)


## Puts `chapter` on the road: its header, its tab and its cards, a few per frame.
func _show_chapter(chapter: int) -> void:
	_chapter = chapter
	_chapters.select(StringName(str(chapter)))
	var first := LevelChapters.first_level(chapter)
	var last := LevelChapters.last_level(chapter)
	var reached := clampi(Progression.level() - first + 1, 0, last - first + 1)
	_road_title.text = LevelChapters.title(chapter).to_upper()
	_road_title.add_theme_color_override("font_color", LevelBadge.bracket_color(first))
	_road_note.text = "Level road  ·  levels %d-%d  ·  %d of %d reached" % [first, last, reached, last - first + 1]
	_road_build.clear()
	_clear(_road)
	_next_card = null
	# Level 1 is where everyone starts: the road's first card is level 2.
	for lvl in range(maxi(first, 2), last + 1, ROAD_CHUNK):
		_road_build.add(_add_road.bind(lvl, mini(lvl + ROAD_CHUNK - 1, last)))
	_road_build.add(_road_done)


## Road cards for levels `from`..`to` (and the links before them).
func _add_road(from: int, to: int) -> void:
	var current := Progression.level()
	for lvl in range(from, to + 1):
		if _road.get_child_count() > 0:
			_road.add_child(CareerCards.road_link(lvl <= current + 1))
		var cards := CareerCards.road_cards(lvl, current, _thumbs)
		for i in cards.size():
			var card := cards[i]
			if i > 0:
				_road.add_child(CareerCards.road_plus())
			card.focus_entered.connect(_show_road_detail.bind(card))
			card.mouse_entered.connect(_show_road_detail.bind(card))
			card.pressed.connect(_open_reward.bind(card))
			_road.add_child(card)
		if lvl == _next_level():
			_next_card = cards[0]


## The chapter is complete: show the next level if it is here (the chapter's
## first card if not) and give it the focus if the page is open and nothing
## in it has the focus (a chapter change frees the card that had it).
func _road_done() -> void:
	var lead := _next_card if _next_card else _road.get_child(0) as Control
	if lead == null:
		return
	_show_road_detail(lead)
	_show_next_level.call_deferred()
	var focus := get_viewport().gui_get_focus_owner()
	if is_visible_in_tree() and (focus == null or not is_ancestor_of(focus)):
		lead.grab_focus()


func _fill_goals() -> void:
	_clear(_contracts)
	var row := CareerCards.contracts_row()
	_contracts.add_child(row)
	for tile: CareerTile in row.get_children():
		tile.highlighted.connect(_show_goal_detail)
	_goal_note.text = "Three at a time  ·  %d completed" % ContractBoard.completed_count()
	_clear(_milestones)
	var reached := 0
	var milestones := ChallengeBook.of_scope(Challenge.Scope.ACCOUNT)
	for ch in milestones:
		var tile := CareerCards.milestone_tile(ch)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.highlighted.connect(_show_goal_detail)
		_milestones.add_child(tile)
		if ChallengeBook.is_complete(ch):
			reached += 1
	_milestone_note.text = "%d of %d reached" % [reached, milestones.size()]
	if row.get_child_count() > 0:
		_show_goal_detail(row.get_child(0) as CareerTile)


func _fill_mastery() -> void:
	_clear(_mastery)
	for w in GameData.weapons():
		var tile := CareerCards.mastery_card(w)
		tile.highlighted.connect(_show_mastery_detail)
		tile.pressed.connect(_open_weapon.bind(w.id))
		_mastery.add_child(tile)
	if _mastery.get_child_count() > 0:
		_show_mastery_detail(_mastery.get_child(0) as CareerTile)


## Scrolls the road so the next level sits near its left end (to the start
## of a chapter that does not hold it).
func _show_next_level() -> void:
	# The last chunk of the road is laid out a frame later; without the wait
	# the scroll stops short of it and the chapter's last card stays hidden.
	await get_tree().process_frame
	if not is_instance_valid(_next_card):
		_road_scroll.scroll_horizontal = 0
		return
	var step := CareerCards.ROAD_CARD.x + 20.0
	_road_scroll.scroll_horizontal = int(maxf(0.0, _next_card.position.x - step * ROAD_LEAD))


# --- behaviour ------------------------------------------------------------------

func _show_road_detail(card: Control) -> void:
	_road_detail.text = String(card.get_meta(&"detail", ""))


func _show_goal_detail(tile: CareerTile) -> void:
	_goal_detail.text = tile.detail


func _show_mastery_detail(tile: CareerTile) -> void:
	_mastery_detail.text = tile.detail


## Enter on a cosmetic reward of the road shows it in the Locker.
func _open_reward(card: Control) -> void:
	var locker_card := card as LockerCard
	if locker_card == null or locker_card.item == null:
		return
	open_page.emit(&"locker")
	var locker := _locker()
	if locker:
		locker.select_item(locker_card.item.id)


## Enter on a weapon shows its skins in the Locker.
func _open_weapon(weapon_id: StringName) -> void:
	open_page.emit(&"locker")
	var locker := _locker()
	if locker:
		locker.select_weapon(weapon_id)
		locker.show_category(&"weapon_finish")


func _locker() -> LockerPage:
	var menu := get_tree().current_scene
	return menu.page("locker") as LockerPage if menu.has_method("page") else null


static func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
