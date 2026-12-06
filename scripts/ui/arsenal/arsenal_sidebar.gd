class_name ArsenalSidebar
extends KitPanel
## The Arsenal's left sidebar: the PRIMARY, SECONDARY, MELEE and THROWABLES
## category tabs (their tooltips say how many of each are unlocked and their
## key; four tabs and four slots leave no room for a count line under each),
## the four loadout slots in a two-by-two grid (what is equipped in each,
## with its picture; a click shows it; the last is the throwable,
## ThrowableCatalog) and, at the bottom, the BACK sign. The slots share the spare
## height, so on a short window they stay compact rather than crowd the tabs.

signal category_pressed(slot: int)
signal slot_pressed(slot: int)
signal back_pressed

const TAB_NAMES := ["PRIMARY", "SECONDARY", "MELEE", "THROWABLES"]
## The tab and slot after the weapons' (Loadout.SLOT_COUNT): the throwable.
const THROWABLES := 3
const SLOT_NAMES := ["Primary", "Secondary", "Melee", "Throwable"]
## A slot's least height (its card frame's own).
const SLOT_HEIGHT := 88.0

var _tabs: Array[SignButton] = []
var _slots: Array[Button] = []
var _slot_names: Array[Label] = []
var _slot_pictures: Array[TextureRect] = []
var _col: VBoxContainer
var _grid: GridContainer


func _init() -> void:
	kind = Kind.SIGNBOARD
	_style()
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", UiKit.GAP_S)
	add_child(_col)
	var group := ButtonGroup.new()
	for slot in TAB_NAMES.size():
		_add_tab(slot, group)
	_col.add_child(UiKit.spacer(UiKit.GAP_XS))
	_col.add_child(UiKit.section("LOADOUT"))
	_grid = GridContainer.new()
	_grid.name = "Slots"
	_grid.columns = 2
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.add_child(_grid)
	for slot in TAB_NAMES.size():
		_grid.add_child(_slot_button(slot))
	var back := UiKit.back_button()
	back.name = "BackButton"
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_col.add_child(UiKit.spacer(UiKit.GAP_XS))
	back.pressed.connect(func(): back_pressed.emit())
	var back_row := HBoxContainer.new()
	back_row.add_theme_constant_override("separation", UiKit.GAP_S)
	back_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_row.add_child(back)
	var hint := NavHint.make(NavHint.BACK)
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back_row.add_child(hint)
	_col.add_child(back_row)


func _add_tab(slot: int, group: ButtonGroup) -> void:
	var tab := SignButton.make_tab(TAB_NAMES[slot], group, 26)
	tab.name = "Category%s" % String(SLOT_NAMES[slot])
	tab.pressed.connect(func(): category_pressed.emit(slot))
	_col.add_child(tab)
	_tabs.append(tab)


## A loadout slot: caption, picture and name of the equipped weapon.
func _slot_button(slot: int) -> Button:
	var b := Button.new()
	b.name = "Slot%s" % String(SLOT_NAMES[slot])
	b.custom_minimum_size.y = SLOT_HEIGHT
	# The slots share the sidebar's spare height (bigger pictures on tall screens).
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	b.clip_contents = true
	b.add_theme_stylebox_override("normal", KitTex.box(&"card"))
	b.add_theme_stylebox_override("hover", KitTex.box(&"card_hover"))
	b.add_theme_stylebox_override("pressed", KitTex.box(&"card_hover"))
	b.add_theme_stylebox_override("focus", KitTex.box(&"focus_ring"))
	b.pressed.connect(func():
		UiSound.click()
		slot_pressed.emit(slot))
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var caption := UiKit.label(String(SLOT_NAMES[slot]).to_upper(), 15, UiKit.CYAN, true)
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.clip_text = true
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(caption)
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(picture)
	var label := UiKit.sign_label("", 18)
	label.name = "SlotName"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(label)
	_slots.append(b)
	_slot_pictures.append(picture)
	_slot_names.append(label)
	return b


## Lights the tab of the shown category.
func set_category(slot: int) -> void:
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(i == slot)


## Re-reads the unlocked counts and the loadout; `picture` maps a weapon to its thumbnail.
func refresh(picture: Callable) -> void:
	var held := Loadout.slots()
	for slot in TAB_NAMES.size():
		var throwables := slot == THROWABLES
		_tabs[slot].tooltip_text = "[%d]   %d / %d unlocked" % [slot + 1,
			ThrowableCatalog.available().size() if throwables else Loadout.available(slot).size(),
			ThrowableCatalog.all().size() if throwables else Loadout.weapons_for(slot).size()]
		var w: WeaponData = ThrowableCatalog.equipped() if throwables else GameData.weapon(held[slot])
		var text := w.display_name.to_upper() if w else "EMPTY"
		if _slot_names[slot].text != text and is_visible_in_tree():
			UiFx.pulse(_slot_pictures[slot], 1.08)
		_slot_names[slot].text = text
		_slots[slot].tooltip_text = "%s slot  [%d]: %s" % [SLOT_NAMES[slot], slot + 1, w.display_name if w else "empty"]
		_slot_pictures[slot].texture = picture.call(w) if w else null


func tabs() -> Array[SignButton]:
	return _tabs


func slots() -> Array[Button]:
	return _slots


func set_spacing(gap: int) -> void:
	_col.add_theme_constant_override("separation", gap)
	_grid.add_theme_constant_override("h_separation", gap)
	_grid.add_theme_constant_override("v_separation", gap)
