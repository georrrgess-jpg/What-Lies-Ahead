extends KitGalleryPage
## Gallery page: the kit's foundations. Buttons of every kind and state,
## tabs, prompts, the panels, the signboard with stats, chips and the player
## widgets.


func build() -> void:
	var cols := columns([500, 580, 0])
	_signs(cols[0])
	_board(cols[1])
	_panels(cols[2])


## Every button kind and state, and tabs.
func _signs(v: VBoxContainer) -> void:
	v.add_child(UiKit.section("BUTTONS", "primary, secondary, gold, neutral"))
	for entry in [["DEPLOY", SignButton.Kind.PRIMARY], ["OPEN ARSENAL", SignButton.Kind.SECONDARY], ["CLAIM", SignButton.Kind.GOLD], ["DETAILS", SignButton.Kind.NEUTRAL]]:
		v.add_child(UiKit.sign_button(entry[0], entry[1]))
	var states := row_in(v)
	var lifted := UiKit.sign_button("HOVER", SignButton.Kind.SECONDARY, 30)
	lifted.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	states.add_child(lifted)
	KitHover.force.call_deferred(lifted, true)
	var off := UiKit.sign_button("DISABLED", SignButton.Kind.PRIMARY, 30)
	off.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	off.disabled = true
	states.add_child(off)
	var icons := row_in(v, UiKit.GAP_S)
	icons.add_child(UiKit.back_button())
	for icon_name in [&"icon_gear", &"icon_power", &"icon_home", &"icon_film", &"icon_tutorial"]:
		icons.add_child(UiKit.icon_button(icon_name, String(icon_name).trim_prefix("icon_").capitalize()))
	v.add_child(UiKit.section("TABS", "count badges at 20 px"))
	var tabs := UiKit.tabs()
	tabs.add_tab(&"a", "MASTERY")
	tabs.add_tab(&"b", "GOALS", 3)
	tabs.add_tab(&"c", "STATS", 12)
	v.add_child(tabs)
	var quiet := KitTabs.make(24, true)
	quiet.add_tab(&"a", "ALL")
	quiet.add_tab(&"b", "OWNED", 7)
	quiet.add_tab(&"c", "LOCKED")
	quiet.add_tab(&"d", "SALE", 128)
	v.add_child(quiet)


## Slot plates, a signboard with a title, chip, stats and bars, the player
## widgets, prompts and the search box.
func _board(v: VBoxContainer) -> void:
	var plates := row_in(v)
	plates.add_child(UiKit.slot_plate("PRIMARY [1]", "ION CARBINE"))
	var second := UiKit.slot_plate("SECONDARY [2]", "PULSE PISTOL")
	second.active = false
	plates.add_child(second)
	var board := UiKit.signboard()
	v.add_child(board)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiKit.GAP_S)
	board.add_child(col)
	var title := UiKit.sign_label("ION CARBINE", UiKit.SIZE_TITLE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	col.add_child(UiKit.chip("AUTO · RANK 3"))
	var role := UiKit.label("Sustained fire", UiKit.SIZE_LABEL, UiKit.CREAM)
	role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(role)
	col.add_child(UiKit.section("STATS"))
	col.add_child(UiKit.stat_row("DPS", "131"))
	var reach := UiKit.stat_row("RANGE", "", true)
	reach.set_value("36 m", 0.6)
	col.add_child(reach)
	col.add_child(UiKit.progress(0.45, 18.0, UiKit.AMBER))
	col.add_child(UiKit.sign_button("SWAP SLOTS", SignButton.Kind.SECONDARY))
	var player := row_in(v)
	player.add_child(UiKit.level_badge())
	player.add_child(UiKit.sparks_chip())
	player.add_child(UiKit.price_tag(450))
	player.add_child(UiKit.price_tag(9000, UiKit.SIZE_LABEL, false))
	var chips := row_in(v, UiKit.GAP_S)
	chips.add_child(UiKit.chip("NEW", UiKit.PINK, 20, false))
	chips.add_child(UiKit.chip("EQUIPPED", UiKit.CYAN, 20, false))
	chips.add_child(UiKit.chip("LEGENDARY", UiKit.AMBER))
	chips.add_child(UiKit.chip("LOCKED", UiKit.NAVY))
	v.add_child(UiKit.section("PROMPTS AND SEARCH"))
	var prompts := row_in(v, UiKit.GAP_L)
	for entry in [["ESC", "Back"], ["E", "Equip"], ["LMB", "Select"]]:
		prompts.add_child(UiKit.key_prompt(entry[0], entry[1]))
	v.add_child(UiKit.search_box("Search weapons"))


## The marquee and every panel.
func _panels(v: VBoxContainer) -> void:
	var sign_row := row_in(v)
	sign_row.add_child(UiKit.marquee("KIT", 64))
	v.add_child(UiKit.section("PANELS", "metal frame, neon, plate, card"))
	var tray := UiKit.metal_frame()
	v.add_child(tray)
	var list := VBoxContainer.new()
	tray.add_child(list)
	list.add_child(UiKit.label("METAL FRAME", UiKit.SIZE_LABEL, UiKit.CREAM, true))
	list.add_child(UiKit.body("Trays, lists and grids sit in the dark recess.", 0.0, 22, UiKit.MUTED))
	var neon := UiKit.neon_panel(UiKit.CYAN)
	neon.add_child(UiKit.body("Neon panel: a callout in an accent colour.", 0.0, 22))
	v.add_child(neon)
	var pair := row_in(v)
	var plate := UiKit.metal_plate()
	plate.add_child(UiKit.label("METAL PLATE", UiKit.SIZE_LABEL, UiKit.CREAM, true))
	pair.add_child(plate)
	var card := UiKit.card_panel()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(UiKit.label("Card panel: a tile inside a panel", 22, UiKit.CREAM))
	pair.add_child(card)
	v.add_child(UiKit.section("SCROLL AREA"))
	var scroll := UiKit.scroll(Vector2(0, 150))
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in 8:
		rows.add_child(UiKit.label("Scroll area row %d" % (i + 1), UiKit.SIZE_BODY, UiKit.CREAM))
	scroll.add_child(rows)
	v.add_child(scroll)
