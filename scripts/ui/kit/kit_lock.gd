class_name KitLock
extends PanelContainer
## The one way to draw a lock: the amber padlock and what opens it, always
## together, never a bare grey card. Two sizes of the same thing:
##
##   plate   a panel: padlock medallion, the requirement in sign lettering, an
##           optional line of detail and an optional progress meter
##           ("1,500 / 15,000"). For a details panel, a locked world, a tier.
##   chip    a pill: small padlock and the requirement at the text floor. For
##           a card's corner, a row of a list, a tab.
##
##   col.add_child(UiKit.lock_plate("CLEAR NEON SKYLINE", "Finish world 2 to open this one."))
##   var plate := UiKit.lock_plate("15,000 KILLS", "With the Ringmaster.", 0.1, "1,500 / 15,000")
##   plate.set_progress(0.2, "3,000 / 15,000")
##   card_corner.add_child(UiKit.lock_chip("LV 34"))
##
## A locked button is SignButton.set_locked(); a locked card is
## ItemCard.set_locked(). All of them share the amber padlock (icon_lock) and
## amber lettering, so a lock reads the same everywhere.

const PLATE_ICON := 44.0
const CHIP_ICON := 22.0
## Lettering of the requirement on a plate and on a chip.
const PLATE_FONT := 28
const CHIP_FONT := UiKit.SIZE_SMALL
## Faint diagonal hatch on the plate's face: spacing and slant, px.
const HATCH_STEP := 16.0
const HATCH_INSET := 8.0
## A plate is at least this wide (its lettering wraps inside it).
const PLATE_MIN_WIDTH := 320.0

var _compact := false
var _requirement: Label
var _detail: Label
var _meter: KitMeter
var _col: VBoxContainer


## The lock panel. `detail` is one line of plain text under the requirement;
## `fraction` (0-1) adds a progress meter with `progress_text` on its right.
static func plate(requirement: String, detail := "", fraction := -1.0, progress_text := "") -> KitLock:
	var lock := KitLock.new()
	lock._build_plate(requirement, detail)
	if fraction >= 0.0:
		lock.set_progress(fraction, progress_text)
	return lock


## The lock pill, for corners, rows and tabs.
static func chip(requirement: String, font_size := CHIP_FONT) -> KitLock:
	var lock := KitLock.new()
	lock._build_chip(requirement, font_size)
	return lock


func _build_plate(requirement: String, detail: String) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = PLATE_MIN_WIDTH
	add_theme_stylebox_override("panel", KitTex.box(&"lock_plate"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiKit.GAP_M)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.add_child(UiKit.icon(&"icon_lock", PLATE_ICON))
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 0)
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_col)
	_requirement = UiKit.label(requirement, PLATE_FONT, UiKit.AMBER, true)
	_requirement.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_requirement.add_theme_constant_override("line_spacing", -6)
	_requirement.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(_requirement)
	_detail = UiKit.body(detail, 0.0, UiKit.SIZE_SMALL, UiKit.CREAM)
	_detail.add_theme_constant_override("line_spacing", -6)
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.visible = detail != ""
	_col.add_child(_detail)


func _build_chip(requirement: String, font_size: int) -> void:
	_compact = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box := UiKit.box(Color(UiKit.INK, 0.94), UiKit.AMBER, 64, 2, 0)
	box.content_margin_left = font_size * 0.4
	box.content_margin_right = font_size * 0.6
	box.content_margin_top = 1
	box.content_margin_bottom = 1
	add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiKit.GAP_XS)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.add_child(UiKit.icon(&"icon_lock", maxf(CHIP_ICON, font_size * 1.1)))
	_requirement = UiKit.label(requirement, font_size, UiKit.AMBER, true)
	_requirement.add_theme_constant_override("shadow_offset_y", 0)
	_requirement.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_requirement)


## What opens the lock ("LEVEL 20", "CLEAR NEON SKYLINE").
func set_requirement(text: String) -> void:
	_requirement.text = text


## The line of detail under a plate's requirement ("" hides it).
func set_detail(text: String) -> void:
	if _detail:
		_detail.text = text
		_detail.visible = text != ""


## How far the player is towards opening a plate's lock: a meter (0-1) with
## `text` on its right ("1,500 / 15,000"). A negative fraction removes it.
func set_progress(fraction: float, text := "") -> void:
	if _compact:
		return
	if fraction < 0.0:
		if _meter:
			_meter.visible = false
		return
	if _meter == null:
		_meter = KitMeter.make(12.0, UiKit.AMBER)
		_col.add_child(UiKit.spacer(UiKit.GAP_XS))
		_col.add_child(_meter)
	_meter.visible = true
	_meter.set_text("", text)
	_meter.set_value(fraction, is_visible_in_tree())


func _draw() -> void:
	if _compact:
		return
	# A faint hatch across the face: the "closed" pattern of the locked world cards.
	var face := Rect2(Vector2.ZERO, size).grow(-HATCH_INSET)
	var color := Color(UiKit.AMBER, 0.055)
	var x := face.position.x - face.size.y
	while x < face.end.x:
		var from := Vector2(x, face.end.y)
		var to := Vector2(x + face.size.y, face.position.y)
		if from.x < face.position.x:
			from = Vector2(face.position.x, face.end.y - (face.position.x - x))
		if to.x > face.end.x:
			to = Vector2(face.end.x, face.position.y + (to.x - face.end.x))
		draw_line(from, to, color, 5.0, true)
		x += HATCH_STEP
