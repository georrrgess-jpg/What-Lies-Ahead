class_name DevMenu
extends Control
## The developer menu: cheats for the run in progress, account tools and live
## numbers, over whatever is on screen (the main menu, or the paused game).
## Opened from Settings after the access code (DevPinPad). The cheats live in
## DevTools and last for the session; the account buttons change the save.

const LAYER := 95
const TABS := [[&"player", "PLAYER"], [&"run", "RUN"], [&"weapons", "WEAPONS"], [&"account", "ACCOUNT"], [&"info", "INFO"]]
const SPEED_STEPS := [["1x", 1.0], ["1.5x", 1.5], ["2x", 2.0], ["3x", 3.0]]
const DAMAGE_STEPS := [["1x", 1.0], ["5x", 5.0], ["25x", 25.0], ["ONE HIT", 9999.0]]
const TIME_STEPS := [["0.25x", 0.25], ["0.5x", 0.5], ["1x", 1.0], ["2x", 2.0], ["3x", 3.0]]
## Player levels the ECONOMY tab can set; 0 stands for Progression.MAX_LEVEL.
const LEVEL_STEPS := [["1", 1], ["10", 10], ["25", 25], ["50", 50], ["75", 75], ["MAX", 0]]
const SPARK_STEPS := [1000, 10000, 100000]
const TICKET_STEPS := [100, 1000, 10000]
const INFO_REFRESH := 0.2

var _tabs: KitTabs
var _pages := {}
var _status: Label
var _info: Label
var _info_time := 0.0
## Buttons that need a run in progress.
var _run_buttons: Array[Button] = []
## Called when DevTools changes, to show the state of each control.
var _syncs: Array[Callable] = []


## Opens the menu over `host`'s screen (once).
static func open(host: Node) -> void:
	var root := host.get_tree().root
	if is_instance_valid(root.find_child("DevMenu", true, false)):
		return
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var menu := DevMenu.new()
	menu.name = "DevMenu"
	layer.add_child(menu)
	root.add_child(layer)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiKit.apply(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(UiKit.INK, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiKit.signboard()
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiKit.GAP_M)
	col.custom_minimum_size = Vector2(1120, 0)
	panel.add_child(col)
	col.add_child(_header())
	_tabs = UiKit.tabs(UiKit.SIZE_LABEL)
	for t in TABS:
		_tabs.add_tab(t[0], t[1])
	_tabs.tab_changed.connect(_show_tab)
	col.add_child(_tabs)
	var scroll := UiKit.scroll(Vector2(0, 520))
	col.add_child(scroll)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(stack)
	_build_player(_page(stack, &"player"))
	_build_run(_page(stack, &"run"))
	_build_weapons(_page(stack, &"weapons"))
	_build_account(_page(stack, &"account"))
	_build_info(_page(stack, &"info"))
	col.add_child(_footer())
	DevTools.changed.connect(_sync)
	_tabs.select(&"player", true)
	_sync()
	UiSound.open()
	UiFx.fade_in(dim, 0.15)
	UiFx.pop_in.call_deferred(panel)


func _exit_tree() -> void:
	if DevTools.changed.is_connected(_sync):
		DevTools.changed.disconnect(_sync)


func _process(delta: float) -> void:
	_info_time += delta
	if _info_time < INFO_REFRESH:
		return
	_info_time = 0.0
	var in_run := DevTools.in_run()
	for b in _run_buttons:
		b.disabled = not in_run
	if _info.is_visible_in_tree():
		_info.text = _info_text()


func _input(event: InputEvent) -> void:
	if KitDialog.open_count > 0:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiKit.GAP_L)
	row.add_child(UiKit.sign_label("DEVELOPER MENU", UiKit.SIZE_HEADING, UiKit.AMBER))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	row.add_child(UiKit.chip("CHEATS LAST THIS SESSION", UiKit.CYAN, 20))
	return row


func _footer() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiKit.GAP_L)
	_status = UiKit.label(" ", UiKit.SIZE_BODY, UiKit.GREEN, true)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_status)
	var reset := UiKit.soft_button("TURN ALL OFF", UiKit.SIZE_LABEL)
	reset.pressed.connect(func():
		DevTools.reset_all()
		_say("All cheats off."))
	row.add_child(reset)
	var close := UiKit.sign_button("CLOSE", SignButton.Kind.PRIMARY, UiKit.SIZE_LABEL)
	close.pressed.connect(_close)
	row.add_child(close)
	return row


func _close() -> void:
	set_process_input(false)
	UiSound.back()
	get_parent().queue_free()


func _say(text: String) -> void:
	_status.text = text


# --- pages ---------------------------------------------------------------------------

func _page(stack: VBoxContainer, id: StringName) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", UiKit.GAP_M)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.visible = false
	stack.add_child(page)
	_pages[id] = page
	return page


func _show_tab(id: StringName) -> void:
	for k in _pages:
		_pages[k].visible = k == id
	_sync()


func _build_player(page: VBoxContainer) -> void:
	page.add_child(UiKit.section("SURVIVE", "Make the run safe.", UiKit.CYAN))
	_toggle(page, "God mode", "Nothing hurts you.", &"god_mode")
	_toggle(page, "Infinite ammo", "Magazine and reserve stay full. No reloading needed.", &"infinite_ammo")
	page.add_child(UiKit.section("DESTROY", "Make the zombies a joke.", UiKit.PINK))
	_choice(page, "Damage", "Multiplies every hit on a zombie.", &"damage_scale", DAMAGE_STEPS)
	_toggle(page, "Freeze zombies", "They stand still and still take hits.", &"freeze_zombies")
	page.add_child(UiKit.section("MOVE", "Go where you like.", UiKit.AMBER))
	_choice(page, "Move speed", "Walking and sprinting.", &"speed_scale", SPEED_STEPS)
	_toggle(page, "Moon jump", "Low gravity.", &"moon_jump")
	_choice(page, "Game speed", "Slow motion or fast forward.", &"time_scale", TIME_STEPS)


func _build_run(page: VBoxContainer) -> void:
	page.add_child(UiKit.label("These work while a run is on. Open the menu from the pause menu's Settings.", UiKit.SIZE_BODY, UiKit.MUTED))
	page.add_child(UiKit.section("NOW", "", UiKit.CYAN))
	_action_row(page, "Heal", "Full health and shield.", [["HEAL", func(): DevTools.heal_full(); _say("Healed.")]], true)
	_action_row(page, "Ammo", "Fill both weapons.", [["REFILL", func(): DevTools.refill_ammo(); _say("Ammo full.")]], true)
	_action_row(page, "Zombies", "Kill every one standing.", [["KILL ALL", func(): _say("%d zombies down." % DevTools.kill_all())]], true)
	_action_row(page, "Next wave", "Skips the break between waves.", [["START", func(): _say("Wave on." if DevTools.next_wave() else "Only between waves.")]], true)
	var tickets := []
	for n: int in TICKET_STEPS:
		tickets.append(["+%s" % _num(n), func(): DevTools.add_tickets(n); _say("+%s tickets." % _num(n))])
	_action_row(page, "Tickets", "The run's currency, for the Prize Counter.", tickets, true)


func _build_weapons(page: VBoxContainer) -> void:
	page.add_child(UiKit.label("Unlock a weapon for good, as if you had bought it. MASTER fills its ten ranks; STARS sets its Ascension stars.", UiKit.SIZE_BODY, UiKit.MUTED))
	var all := UiKit.soft_button("UNLOCK ALL WEAPONS", UiKit.SIZE_LABEL)
	all.pressed.connect(func(): _say("%d weapons unlocked." % DevTools.grant_all_weapons()))
	page.add_child(all)
	var search := UiKit.search_box("Search weapons")
	page.add_child(search)
	var rows := []
	for slot in [["primary", "PRIMARY", UiKit.CYAN], ["secondary", "SECONDARY", UiKit.AMBER], ["melee", "MELEE", UiKit.PINK]]:
		page.add_child(UiKit.section(slot[1], "", slot[2]))
		for w: WeaponData in GameData.weapons():
			if w.slot_class != slot[0]:
				continue
			var b := UiKit.soft_button("GRANT", UiKit.SIZE_BODY)
			b.custom_minimum_size.x = 170
			b.pressed.connect(func(): _say("%s unlocked." % w.display_name if DevTools.grant_weapon(w) else "%s is already yours." % w.display_name))
			var row := _row(page, w.display_name, w.category)
			_ascension_buttons(row, w)
			row.add_child(b)
			rows.append([row, w.display_name.to_lower()])
			_syncs.append(func():
				var owned := GameData.is_weapon_unlocked(w)
				b.text = "OWNED" if owned else "GRANT"
				b.disabled = owned)
	search.text_changed.connect(func(text: String):
		for r in rows:
			r[0].visible = text.strip_edges() == "" or String(r[1]).contains(text.strip_edges().to_lower()))


## Ascension: "Master weapon" fills the weapon's lap (ready to ascend) and
## "Set stars" steps its stars 0 to 5 and round again.
func _ascension_buttons(row: HBoxContainer, w: WeaponData) -> void:
	var master := UiKit.soft_button("MASTER", UiKit.SIZE_BODY)
	master.tooltip_text = "Master weapon: fills its ten ranks, ready to ascend."
	master.custom_minimum_size.x = 150
	master.pressed.connect(func():
		var added := DevTools.master_weapon(w)
		_say("%s mastered (+%d XP)." % [w.display_name, added] if added > 0 else "%s is already at the top of its lap." % w.display_name))
	row.add_child(master)
	var stars := UiKit.soft_button("STARS 0", UiKit.SIZE_BODY)
	stars.tooltip_text = "Set stars: steps its Ascension stars from 0 to %d." % Mastery.max_stars()
	stars.custom_minimum_size.x = 150
	stars.pressed.connect(func():
		var next := (Mastery.stars(w.id) + 1) % (Mastery.max_stars() + 1)
		DevTools.set_stars(w, next)
		_say("%s: %d star%s (%s)." % [w.display_name, next, "" if next == 1 else "s", Mastery.standing(w.id)]))
	row.add_child(stars)
	_syncs.append(func():
		stars.text = "STARS %d" % Mastery.stars(w.id)
		master.disabled = Mastery.lap_rank(w.id) >= Mastery.max_rank())


func _build_account(page: VBoxContainer) -> void:
	page.add_child(UiKit.label("These change your save for good.", UiKit.SIZE_BODY, UiKit.MUTED))
	page.add_child(UiKit.section("CURRENCY AND LEVEL", "", UiKit.AMBER))
	var sparks := []
	for n: int in SPARK_STEPS:
		sparks.append(["+%s" % _num(n), func(): DevTools.add_sparks(n); _say("+%s Sparks." % _num(n))])
	_action_row(page, "Sparks", "", sparks, false)
	var levels := []
	for s in LEVEL_STEPS:
		var n: int = s[1] if s[1] > 0 else Progression.MAX_LEVEL
		levels.append([s[0], func(): DevTools.set_level(n); _say("Level %d." % n)])
	_action_row(page, "Player level", "Sets the level (down as well as up).", levels, false)
	page.add_child(UiKit.section("UNLOCKS", "", UiKit.PINK))
	_toggle(page, "Unlock everything", "Worlds, weapons and cosmetics count as unlocked until you quit.", &"unlock_all")
	_action_row(page, "Clear all worlds", "Marks every world cleared.", [["CLEAR", func(): _say("%d worlds cleared." % DevTools.clear_all_worlds())]], false)
	_action_row(page, "All cosmetics", "Adds every skin, charm and print to your Locker.", [["GRANT", _ask_cosmetics]], false)


func _build_info(page: VBoxContainer) -> void:
	page.add_child(UiKit.section("LIVE", "", UiKit.CYAN))
	_info = UiKit.label("", UiKit.SIZE_LABEL, UiKit.CREAM)
	page.add_child(_info)
	_toggle(page, "FPS counter", "Shows the frame rate at the top of the screen.", &"show_fps")


func _ask_cosmetics() -> void:
	UiKit.confirm(self, "GRANT EVERYTHING?", "Every cosmetic goes into your Locker. This changes your save.", "GRANT",
		func(): _say("%d cosmetics added." % DevTools.grant_all_cosmetics()))


# --- rows ----------------------------------------------------------------------------

func _row(parent: Control, title: String, note: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiKit.GAP_L)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(UiKit.label(title, UiKit.SIZE_LABEL, UiKit.CREAM, true))
	if note != "":
		text.add_child(UiKit.label(note, UiKit.SIZE_SMALL, UiKit.MUTED))
	row.add_child(text)
	parent.add_child(row)
	return row


func _toggle(parent: Control, title: String, note: String, key: StringName) -> void:
	var b := UiKit.toggle_button("OFF", null, UiKit.SIZE_LABEL)
	b.custom_minimum_size.x = 150
	b.toggled.connect(func(on: bool): DevTools.set_flag(key, on))
	_row(parent, title, note).add_child(b)
	_syncs.append(func():
		var on := bool(DevTools.get(key))
		b.set_pressed_no_signal(on)
		b.text = "ON" if on else "OFF")


func _choice(parent: Control, title: String, note: String, key: StringName, steps: Array) -> void:
	var group := ButtonGroup.new()
	var holder := HBoxContainer.new()
	holder.add_theme_constant_override("separation", UiKit.GAP_S)
	var buttons := []
	for s in steps:
		var b := UiKit.toggle_button(s[0], group, UiKit.SIZE_BODY)
		b.pressed.connect(func(): DevTools.set_flag(key, s[1]))
		holder.add_child(b)
		buttons.append([b, float(s[1])])
	_row(parent, title, note).add_child(holder)
	_syncs.append(func():
		var now: float = Engine.time_scale if key == &"time_scale" else float(DevTools.get(key))
		for p in buttons:
			p[0].set_pressed_no_signal(is_equal_approx(p[1], now)))


## A row of buttons: `actions` is [[text, callable], ...].
func _action_row(parent: Control, title: String, note: String, actions: Array, needs_run: bool) -> void:
	var holder := HBoxContainer.new()
	holder.add_theme_constant_override("separation", UiKit.GAP_S)
	for a in actions:
		var b := UiKit.soft_button(a[0], UiKit.SIZE_BODY)
		b.pressed.connect(a[1])
		holder.add_child(b)
		if needs_run:
			_run_buttons.append(b)
			b.disabled = not DevTools.in_run()
	_row(parent, title, note).add_child(holder)


func _sync() -> void:
	for s in _syncs:
		s.call()


# --- numbers -------------------------------------------------------------------------

func _info_text() -> String:
	var lines := PackedStringArray()
	lines.append("FPS  %d    frame  %.1f ms" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
	lines.append("Level  %d    difficulty  %s" % [Progression.level(), Difficulty.current()])
	var p := DevTools.player()
	var d := DevTools.director()
	if p and d:
		lines.append("World  %s    wave  %d    tickets  %d" % [Game.level.id if Game.level else &"?", d.wave_number, d.tickets])
		lines.append("Zombies alive  %d" % DevTools.zombies_alive())
		lines.append("Health  %d / %d" % [int(p.health), int(p.max_health)])
		lines.append("Position  %.1f  %.1f  %.1f" % [p.global_position.x, p.global_position.y, p.global_position.z])
	else:
		lines.append("No run in progress.")
	var on := DevTools.active_list()
	lines.append("Cheats  " + ("  ".join(on) if not on.is_empty() else "none"))
	return "\n".join(lines)


static func _num(n: int) -> String:
	return "%dk" % (n / 1000) if n >= 1000 and n % 1000 == 0 else str(n)
