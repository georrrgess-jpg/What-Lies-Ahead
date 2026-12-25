extends RefCounted
## Probe for the level cap of 100 (update 30) on a real save, start to menu:
##
##   gd -- --profile=<copy of a fixture> --shot=/tmp/cap.png --shot-scene=menu \
##       --shot-run=res://scripts/dev/cap_probe.gd --shot-fixture=<name> --shot-expect=<level>,<tokens>,<card>
##
## The game has loaded the copy by the time this runs, so the carry-over
## (CapRaise, MovedRewards, LegacyGrant in Cosmetics._ready) has happened for
## real. Checked against tools/fixtures/profiles/<name>.json and --shot-expect
## (the level it must load at, the Arcade Tokens the cap rise must pay, 1 if
## the LEVEL CAP 100 card is owed):
##   - the level, the payment and the balance after the first load;
##   - nothing more is paid on a second load, nor by asking again;
##   - the card: offered through the main menu's own hook, after the welcome
##     flow if that is up, once, never to a save that is not owed it; its
##     button opens Career;
##   - the Career road: opens on the chapter with the next level, every
##     chapter can be shown and holds a card per level, A / D step through.
## Prints "[cap] DONE <n> checks, <m> failed" (tools/dev/check.py reads it).

const FIXTURES := "res://tools/fixtures/profiles/%s.json"

var _checks := 0
var _failed := 0
var _tree: SceneTree


func run(shot: Node, menu: Node) -> void:
	_tree = shot.get_tree()
	var fixture := String(shot.args.get("fixture", "fresh"))
	var expect := String(shot.args.get("expect", "1,0,0")).split(",")
	var want_level := int(expect[0])
	var want_paid := int(expect[1])
	var want_card := int(expect[2]) == 1
	var before: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES % fixture))
	var old_sections: Dictionary = before.get("sections", {})
	var old_balance := int((old_sections.get("wallet", {}) as Dictionary).get("balance", 0))
	var pre_economy := int(before.get("version", 0)) < 3

	# --- the first load ---
	var legacy_pay := Onboarding.legacy_sparks() if pre_economy else 0
	var record := CapRaise.record()
	_check("%s loads at level %d" % [fixture, want_level], Progression.level() == want_level, "level %d" % Progression.level())
	_check("the cap rise paid %d Tokens" % want_paid, int(record.get("sparks", 0)) == want_paid, str(record.get("sparks", 0)))
	_check("the balance is the old one plus that%s" % (" and the pre-economy back pay" if pre_economy else ""),
		Wallet.balance() == old_balance + want_paid + legacy_pay, "%d = %d + %d + %d" % [Wallet.balance(), old_balance, want_paid, legacy_pay])
	_check("the save has seen the cap of %d" % Progression.MAX_LEVEL, CapRaise.last_cap() == Progression.MAX_LEVEL)
	_check("the card is %s" % ("owed" if want_card else "not owed"), CapRaise.wants_card() == want_card)

	# --- a second load, and asking again ---
	var balance := Wallet.balance()
	var lifetime := Wallet.lifetime_earned()
	Profile.save_profile()
	Profile.load_profile()
	CapRaise.apply_if_pending()
	MovedRewards.apply_if_pending()
	LegacyGrant.apply_if_pending()
	CapRaise.apply()
	LegacyGrant.apply()
	_check("a second load pays nothing more (%d Tokens, %d earned in all)" % [balance, lifetime],
		Wallet.balance() == balance and Wallet.lifetime_earned() == lifetime and Progression.level() == want_level,
		"%d, %d, level %d" % [Wallet.balance(), Wallet.lifetime_earned(), Progression.level()])

	# --- the card, through the menu's own hook ---
	menu._on_intro_finished()
	await _frames(4)
	var welcome := menu.get_node_or_null("WelcomeBackCard")
	if welcome == null:
		welcome = menu.get_node_or_null("FirstRunFlow")
	if want_card:
		if welcome:
			_check("the card waits for the welcome flow", menu.get_node_or_null("CapCard") == null and CapRaise.wants_card())
			welcome.free()
			await _frames(4)
		var card := menu.get_node_or_null("CapCard") as CapCard
		_check("the card is up", card != null)
		_check("and is marked shown", not CapRaise.wants_card())
		if card:
			var button := card.find_child("FirstFocus", true, false) as BaseButton
			button.pressed.emit()
			await _frames(30)
			_check("its button opens Career", menu.get_node_or_null("CapCard") == null and menu._current_page == "career", String(menu._current_page))
		menu._show("title", false)
		menu._on_intro_finished()
		await _frames(4)
		Profile.load_profile()
		_check("it is shown once", menu.get_node_or_null("CapCard") == null and not CapRaise.wants_card())
	else:
		_check("no card for a save that is not owed one", menu.get_node_or_null("CapCard") == null and not CapRaise.wants_card())
	for flow in ["WelcomeBackCard", "FirstRunFlow"]:
		if menu.has_node(flow):
			menu.get_node(flow).free()

	# --- the Career road ---
	menu._show("career", false)
	var page := menu.page("career") as CareerPage
	await _road(page)
	var next := mini(Progression.level() + 1, Progression.MAX_LEVEL)
	var home := LevelChapters.of_level(next)
	_check("Career opens on the chapter with level %d (%s)" % [next, LevelChapters.title(home)],
		page._chapter == home and page._chapters.current == StringName(str(home)), "chapter %d" % page._chapter)
	_check("with the next level's card to hand", is_instance_valid(page._next_card) and page.first_focus() == page._next_card)
	var short := PackedStringArray()
	for id in page._chapters.ids():
		page._chapters.select(id, true)
		await _road(page)
		var chapter := int(String(id))
		var levels := LevelChapters.last_level(chapter) - maxi(LevelChapters.first_level(chapter), 2) + 1
		var cards := 0
		for c in page._road.get_children():
			if c is ItemCard:
				cards += 1
		var title: Label = page._road_title
		var wide := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
		if cards < levels:
			short.append("%s: %d cards for %d levels" % [LevelChapters.range_text(chapter), cards, levels])
		elif title.text != LevelChapters.title(chapter).to_upper() or wide > title.size.x:
			short.append("%s: its name reads '%s' in %d px of %d" % [LevelChapters.range_text(chapter), title.text, int(title.size.x), int(wide)])
	_check("every chapter shows a card for each of its levels beside its whole name", short.is_empty(), ", ".join(short))
	page._chapters.select(page._chapters.ids()[0], true)
	await _road(page)
	_press("move_right")
	await _road(page)
	var stepped: int = page._chapter
	_press("move_left")
	_press("move_left")
	await _road(page)
	_check("D steps to the next chapter and A back, round to the last",
		stepped == 1 and page._chapter == LevelChapters.count() - 1, "%d then %d" % [stepped, page._chapter])
	var focus := page.get_viewport().gui_get_focus_owner()
	_check("the keyboard focus stays on the road", focus != null and page.is_ancestor_of(focus))
	menu._show("title", false)
	menu._show("career", false)
	await _road(page)
	_check("coming back to Career returns to the chapter with the next level", page._chapter == home, "chapter %d" % page._chapter)

	print("[cap] DONE %d checks, %d failed" % [_checks, _failed])
	_tree.quit(1 if _failed > 0 else 0)


func _check(what: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("[cap] %s: %s%s" % ["ok" if ok else "FAIL", what, "" if ok or detail == "" else "  (%s)" % detail])


func _frames(count: int) -> void:
	for i in count:
		await _tree.process_frame


## Waits until the Career page has built everything it queued.
func _road(page: CareerPage) -> void:
	await _frames(2)
	while not (page._build.is_idle() and page._road_build.is_idle()):
		await _tree.process_frame
	await _frames(3)


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
