extends RefCounted
## Stills of the Rarity Code in the menus (developer tool): the item signboard
## of a Legendary with a kill tally (Locker and Shop) and the Rarity Guide.
##
##   xvfb-run -a godot --path . --resolution 1920x1080 -- --profile=/tmp/r/p.json \
##       --shot=/tmp/r/ui.png --shot-scene=locker --shot-run=res://tools/rarity_shots.gd
##
## Saves <shot>_locker.png, <shot>_guide.png, <shot>_shop.png and <shot>_title.png
## (a Legendary title's gold foil lettering on the player card).
## --shot-item=<id> picks the item (default fin_jackpot, given a tally of 1,284).
## --shot-only=fit checks descriptions instead (see _fit).

func run(shot: Node, menu: Node) -> void:
	if _arg("only", "") == "fit":
		await _fit(shot, menu)
		return
	if _arg("only", "") == "guide":
		await _guide(shot, menu)
		return
	var id := StringName(_arg("item", "fin_jackpot"))
	var it := Cosmetics.item(id)
	Cosmetics.grant(it)
	Profile.section(KillTally.SECTION)[String(id)] = 1284
	var page: Node = menu.page("locker")
	page.select_item(id)
	await shot._snap("locker", 40)
	var guide: KitDialog = RarityGuide.open(menu, it)
	await shot._snap("guide", 40)
	guide._close(true)
	menu._show("shop")
	menu.page("shop").select_item(&"fin_celestial_midway")
	await shot._snap("shop", 40)
	menu.page("shop").select_item(&"title_final_boss")
	await shot._snap("title", 40)


## --shot-only=fit --shot-items=a,b,...: each item on the Locker signboard,
## saved as <shot>_fit_<id>.png, with a line saying whether its whole
## description shows and at what size.
func _fit(shot: Node, menu: Node) -> void:
	var page: Node = menu.page("locker")
	for id in _arg("items", "fin_jackpot").split(","):
		var it := Cosmetics.item(StringName(id))
		Cosmetics.grant(it)
		page.select_item(StringName(id))
		await shot._snap("fit_" + id, 30)
		var panel: CosmeticPanel = page._panel
		print("[fit] %s fits=%s size=%d lines=%d room=%.0f panel=%.0f" % [id, panel.description_fits(), panel._description.get_theme_font_size("font_size"), panel._description.get_line_count(), panel._room_for_description(), panel.size.y])


## --shot-only=guide: the Rarity Guide at this window size (<shot>_guide.png),
## then whether its button has the focus and closes it from a keyboard (Enter,
## Esc) and a pad (A, B): prints "[guide] <check> ok|FAIL".
func _guide(shot: Node, menu: Node) -> void:
	var it := Cosmetics.item(&"fin_jackpot")
	var d := RarityGuide.open(menu, it)
	await shot._snap("guide", 40)
	_report("focus on GOT IT", d.get_viewport().gui_get_focus_owner() == d._safe)
	var presses := {
		"keyboard Esc": _key(KEY_ESCAPE), "keyboard Enter": _key(KEY_ENTER),
		"pad B": _pad(JOY_BUTTON_B), "pad A": _pad(JOY_BUTTON_A),
	}
	for what in presses:
		d = RarityGuide.open(menu, it)
		for i in 20:
			await shot.get_tree().process_frame
		for pressed in [true, false]:
			var e: InputEvent = presses[what].duplicate()
			e.set("pressed", pressed)
			Input.parse_input_event(e)
			await shot.get_tree().process_frame
		for i in 30:
			await shot.get_tree().process_frame
		_report(what + " closes it", not is_instance_valid(d) or d._closing)


func _key(code: Key) -> InputEvent:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	return e


func _pad(button: JoyButton) -> InputEvent:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


func _report(what: String, ok: bool) -> void:
	print("[guide] %s %s" % [what, "ok" if ok else "FAIL"])


func _arg(key: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-%s=" % key):
			return a.get_slice("=", 1)
	return fallback
