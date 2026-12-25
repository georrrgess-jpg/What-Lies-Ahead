class_name AscensionConfirm
extends Control
## The question before an Ascension (docs/ASCENSION.md): a modal on a
## signboard that shows the star about to be earned and says, side by side,
## what the player keeps (everything) and what the star brings. Built like
## KitDialog: its own layer above the page, focus kept on its two buttons and
## starting on the safe one, Esc (or the pad's B) cancels, and it counts as an
## open dialog so the page's own shortcuts wait.
##
##   AscensionConfirm.open(host, weapon, func(): ...)   # runs on ASCEND

signal confirmed
signal cancelled

const WIDTH := 860.0
const STAR_SIZE := 64.0

var _weapon: WeaponData
var _on_yes := Callable()
var _panel: KitPanel
var _dim: ColorRect
var _safe: SignButton
var _yes: SignButton
var _closing := false
## Counted in KitDialog.open_count (until it closes, not until its fade-out ends).
var _counted := false


## Asks about ascending `weapon`; `on_yes` runs when the player confirms.
static func open(host: Node, weapon: WeaponData, on_yes: Callable) -> AscensionConfirm:
	var d := AscensionConfirm.new()
	d._weapon = weapon
	d._on_yes = on_yes
	d._build()
	var layer := CanvasLayer.new()
	layer.layer = KitDialog.LAYER
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(d)
	host.add_child(layer)
	return d


## The ASCEND button (for the probe).
func yes_button() -> SignButton:
	return _yes


## Builds the dialog: the title, the star row, what is kept and gained,
## and the two buttons.
func _build() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiKit.apply(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim = ColorRect.new()
	_dim.color = Color(UiKit.INK, 0.78)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = UiKit.signboard()
	_panel.name = "AscensionConfirm"
	center.add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiKit.GAP_M)
	col.custom_minimum_size.x = WIDTH
	_panel.add_child(col)
	var id := _weapon.id
	var star := Mastery.stars(id) + 1
	var head := UiKit.sign_label("ASCEND THE %s?" % _weapon.display_name.to_upper(), 48, UiKit.AMBER)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(head)
	var stars := StarRow.make(STAR_SIZE)
	stars.set_stars(star - 1, false, true)
	stars.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(stars)
	var billing := UiKit.sign_label("STAR %s  ·  %s" % [Mastery.star_number(star), Mastery.billing(star).to_upper()], UiKit.SIZE_LABEL, StarRow.gold())
	billing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(billing)
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", UiKit.GAP_M)
	col.add_child(sides)
	sides.add_child(_side("YOU KEEP", UiKit.GREEN, _kept(id)))
	sides.add_child(_side("YOU GET", StarRow.gold(), _gained(id, star)))
	var carried := Mastery.lap_xp(id) - Mastery.lap_length()
	var restart := "Only the rank shown on screen starts again, ready to climb to the next star."
	if carried > 0:
		restart = "Only the rank shown starts again: at rank %d, from the %s XP banked past the top." % [
			Mastery.curve.rank_for_xp(carried), ProgStyle.num(carried)]
	var info := UiKit.body(restart, WIDTH - 40.0, UiKit.SIZE_SMALL, UiKit.CREAM)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(info)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UiKit.GAP_L)
	col.add_child(row)
	_safe = UiKit.sign_button("NOT NOW", SignButton.Kind.SECONDARY)
	_safe.name = "NotNow"
	_safe.custom_minimum_size.x = 260
	_safe.pressed.connect(_close.bind(false))
	row.add_child(_safe)
	_yes = UiKit.sign_button("ASCEND", SignButton.Kind.GOLD)
	_yes.name = "Ascend"
	_yes.custom_minimum_size.x = 260
	_yes.pressed.connect(_close.bind(true))
	row.add_child(_yes)
	_trap(_safe, _yes)
	_trap(_yes, _safe)


## What stays exactly as it is.
func _kept(id: StringName) -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append("Rank %d, for good" % Mastery.max_rank())
	var rewards := Mastery.rank_track(id).size()
	lines.append("All %d rank rewards" % rewards if rewards > 0 else "Every rank reward")
	lines.append("%s XP and %s kills" % [ProgStyle.num(Mastery.xp(id)), ProgStyle.num(Mastery.kills(id))])
	lines.append("Everything you own and wear")
	return lines


## What the star adds.
func _gained(id: StringName, star: int) -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append("+%s %s" % [Wallet.format(Wallet.rules.star_sparks_for(star)), Wallet.CURRENCY])
	var power := Mastery.star_power_percent(star)
	if power > 0:
		lines.append("Star Power: +%d%% damage" % power)
	for it in Mastery.star_rewards(id, star):
		lines.append("%s: %s" % [it.slot_label(), it.display_name])
	lines.append("Ten ranks to climb again")
	return lines


## One of the two lists: a caption and its lines on a dark card.
func _side(caption: String, color: Color, lines: PackedStringArray) -> Control:
	var card := UiKit.card_panel()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiKit.GAP_XS)
	card.add_child(col)
	col.add_child(UiKit.label(caption, UiKit.SIZE_LABEL, color, true))
	for line in lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UiKit.GAP_S)
		col.add_child(row)
		var dot := ProgToasts.check_icon(22.0, color)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(dot)
		var text := UiKit.label(line, UiKit.SIZE_BODY, UiKit.CREAM)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.clip_text = true
		text.tooltip_text = line
		row.add_child(text)
	return card


## Focus cannot leave the two buttons.
func _trap(b: Control, other: Control) -> void:
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		b.set_focus_neighbor(side, b.get_path_to(other))
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		b.set_focus_neighbor(side, b.get_path_to(b))
	b.focus_next = b.get_path_to(other)
	b.focus_previous = b.get_path_to(other)


func _ready() -> void:
	KitDialog.open_count += 1
	_counted = true
	UiSound.open()
	UiFx.fade_in(_dim, 0.15)
	UiFx.pop_in.call_deferred(_panel)
	_safe.grab_focus.call_deferred()


func _exit_tree() -> void:
	_release()


## The screen behind gets its input back (the fade-out no longer blocks it).
func _release() -> void:
	if _counted:
		_counted = false
		KitDialog.open_count -= 1
	set_process_input(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	var pad := event as InputEventJoypadButton
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause") \
			or (pad and pad.pressed and pad.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		_close(false)
	elif pad and pad.pressed and pad.button_index == JOY_BUTTON_A:
		# The engine's ui_accept has no pad button: A presses the focused button.
		var focused := get_viewport().gui_get_focus_owner() as BaseButton
		if focused and is_ancestor_of(focused):
			get_viewport().set_input_as_handled()
			focused.pressed.emit()


## Closes the dialog and reports the answer.
func _close(yes: bool) -> void:
	if _closing:
		return
	_closing = true
	_release()
	if yes:
		UiSound.confirm()
		confirmed.emit()
		if _on_yes.is_valid():
			_on_yes.call()
	else:
		UiSound.back()
		cancelled.emit()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	tw.tween_callback(get_parent().queue_free)
