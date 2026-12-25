extends KitGalleryPage
## Gallery page: feedback. The empty state, tips (plain, rich and custom,
## on hover and on keyboard / pad focus) and the five kinds of toast.

## Height of the clear area the toasts of the stages land on.
const STAGE_HEIGHT := 372.0

var _plain: SignButton
var _rich: ItemCard
var _custom: SignButton


func build() -> void:
	# Toasts arrive at the top middle of the window: their column is the
	# middle one, with a clear stage where they land.
	var cols := columns([0, 700, 0])
	_empties(cols[0])
	_toasts(cols[1])
	_tips(cols[2])


func stages() -> PackedStringArray:
	return ["toasts", "queue", "tip", "tip_rich", "tip_custom"]


## "toasts": three kinds up at once. "queue": five sent, three shown, a
## repeat merged. "tip", "tip_rich", "tip_custom": that tip, showing.
func stage(stage_name: String) -> void:
	match stage_name:
		"toasts":
			UiKit.notify("LOADOUT SAVED", "", KitToast.Kind.SUCCESS, null, 600.0)
			UiKit.notify("LEVEL 60", "New weapon: Comet Hand Cannon", KitToast.Kind.REWARD, _thumb(), 600.0)
			UiKit.notify("NOT ENOUGH TOKENS", "1,200 more Arcade Tokens needed.", KitToast.Kind.ERROR, null, 600.0)
		"queue":
			UiKit.notify("CONTRACT DONE", "Pop 50 runners", KitToast.Kind.SUCCESS, null, 600.0)
			UiKit.notify("CONTRACT DONE", "Pop 50 runners", KitToast.Kind.SUCCESS, null, 600.0)
			UiKit.notify("CLOUD SAVE IS OFF", "Progress is kept on this machine.", KitToast.Kind.WARN, null, 600.0)
			UiKit.toast("450 Tokens banked", Wallet.COLOR, &"icon_spark", 600.0)
			UiKit.notify("PHOTO SAVED", "", KitToast.Kind.INFO, null, 600.0)
			UiKit.notify("FIFTH IN LINE", "Waits until one leaves.", KitToast.Kind.INFO, null, 600.0)
		"tip":
			KitTip.show_now(_plain)
		"tip_rich":
			KitTip.show_now(_rich)
		"tip_custom":
			KitTip.show_now(_custom)
	await get_tree().create_timer(0.45).timeout


func _empties(v: VBoxContainer) -> void:
	v.add_child(UiKit.section("EMPTY STATE", "UiKit.empty_state(icon, title, text)"))
	var tray := UiKit.metal_frame()
	tray.custom_minimum_size.y = 380
	tray.add_child(UiKit.empty_state(&"icon_box", "NO PRINTS YET", "Open a capsule to pull your first Prize Print.", "OPEN CAPSULES"))
	v.add_child(tray)
	var board := UiKit.signboard()
	board.custom_minimum_size.y = 300
	board.add_child(UiKit.empty_state(&"icon_search", "NOTHING MATCHES", "Try another filter or clear the search."))
	v.add_child(board)
	v.add_child(note("No list, grid or panel is ever a blank rectangle. The optional action (action text, callback) is teal: it never competes with the page's pink button."))


func _tips(v: VBoxContainer) -> void:
	v.add_child(UiKit.section("TIPS", "on hover and on pad focus"))
	_plain = UiKit.sign_button("PHOTO MODE", SignButton.Kind.SECONDARY, 30)
	UiKit.tooltip(_plain, "Freeze the run and frame a shot.")
	sample(v, "UiKit.tooltip(button, text)", _plain)
	_rich = UiKit.item_card("ION CARBINE", Vector2(200, 220))
	_rich.set_preview(picture(1))
	_rich.set_status("Carbine")
	_rich.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiKit.tip(_rich, "ION CARBINE", "Sustained fire. Steady at any range.", [["DAMAGE", "24", 3.0], ["FIRE RATE", "540", -60.0], ["RANGE", "36 m"], ["MAG", "32", 4.0]])
	sample(v, "UiKit.tip(card, title, body, rows)", _rich)
	_custom = UiKit.sign_button("WEEKLY PRIZE", SignButton.Kind.NEUTRAL, 30)
	KitTip.attach_custom(_custom, _prize_tip)
	sample(v, "KitTip.attach_custom(control, build)", _custom)
	var icons := row_in(v, UiKit.GAP_S)
	for entry in [[&"icon_gear", "Settings"], [&"icon_film", "Watch the trailer"], [&"icon_tutorial", "Replay the tutorial"]]:
		icons.add_child(UiKit.icon_button(entry[0], entry[1]))
	v.add_child(note("A tip is one line, a title with rows (a row may carry a change), or any content. Icon buttons always carry one. It sits beside its control, stays inside the window and never takes the pointer."))


func _toasts(v: VBoxContainer) -> void:
	v.add_child(UiKit.section("TOASTS", "UiKit.notify(title, text, kind, art)"))
	var landing := PanelContainer.new()
	landing.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.INK, 0.5), Color(UiKit.MUTED, 0.22), 16, 2, 12))
	landing.custom_minimum_size.y = STAGE_HEIGHT
	var hint := UiKit.label("toasts land here: stages toasts, queue", UiKit.SIZE_SMALL, Color(UiKit.MUTED, 0.7))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.size_flags_vertical = Control.SIZE_SHRINK_END
	landing.add_child(hint)
	v.add_child(landing)
	for entry in [
		["INFO", "Something happened.", UiKit.CYAN, &"icon_info"],
		["SUCCESS", "Saved, equipped, done.", UiKit.GREEN, &"icon_check"],
		["WARN", "Heads up: nothing was refused.", UiKit.AMBER, &"icon_warn"],
		["ERROR", "It did not work.", UiKit.RED, &"icon_close"],
		["REWARD", "A level, an unlock, tokens.", Wallet.COLOR, &"icon_gift"],
	]:
		var row := row_in(v)
		row.add_child(UiKit.icon(entry[3], 34.0, entry[2]))
		var name_label := UiKit.label(entry[0], UiKit.SIZE_LABEL, entry[2], true)
		name_label.custom_minimum_size.x = 130
		row.add_child(name_label)
		row.add_child(UiKit.label(entry[1], 22, UiKit.CREAM))
	v.add_child(note("Toasts arrive under the header row, three at most: the rest wait. The same message again within a second counts up (x2) instead of stacking."))


func _thumb() -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box(UiKit.INK, UiKit.AMBER, 10, 2, 2))
	frame.custom_minimum_size = Vector2(64, 64)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.add_child(picture(3))
	return frame


## The content of the custom tip: a picture over a line and a small meter.
func _prize_tip() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiKit.GAP_S)
	col.custom_minimum_size.x = 300
	var art := picture(6)
	art.custom_minimum_size.y = 120
	col.add_child(art)
	col.add_child(UiKit.label("GOLDEN CAPSULE", UiKit.SIZE_BODY, UiKit.AMBER, true))
	var meter := UiKit.meter(12.0, UiKit.AMBER)
	meter.set_text("", "9 / 12 goals")
	meter.set_value(0.75, false)
	col.add_child(meter)
	return col
