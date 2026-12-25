class_name KitDialog
extends Control
## Modal dialog: dims the screen and asks a question on a signboard. Focus is
## kept inside it and starts on the safe answer; Esc (or the pause key)
## cancels. Works while the tree is paused.
##
##   UiKit.confirm(self, "LEAVE THE RUN?", "You go back to the main menu.", "LEAVE", _leave)
##   KitDialog.notice(self, "SAVED", "Your settings were saved.")
##   UiKit.purchase(self, {"title": "COMET TRAIL", "kicker": "EPIC TRACER", "texture": thumb,
##       "accent": rarity_colour, "price": 4500, "on_yes": _buy})
##
## The purchase dialog shows what is bought (picture, name, kind), the price,
## what the player has and what is left, and answers with the gold BuyButton:
## spending always looks the same and is never a pink button.

signal confirmed
signal cancelled

## How many dialogs are open (a screen can ignore its own shortcuts meanwhile).
static var open_count := 0
## Above the pause menu (30), results (40) and toasts (80); below the loading screen (100).
const LAYER := 90
## Side of the picture in a purchase dialog.
const PURCHASE_ART := 232.0

var _on_yes := Callable()
var _panel: KitPanel
var _dim: ColorRect
var _safe: Button
var _closing := false
## Counted in open_count (until it closes, not until its fade-out ends).
var _counted := false


## A yes/no question; `on_yes` runs when the player confirms. See UiKit.confirm.
static func ask(host: Node, title: String, text: String, yes_text: String, on_yes: Callable, no_text := "CANCEL") -> KitDialog:
	var d := KitDialog.new()
	d._on_yes = on_yes
	d._build(title, text, yes_text, no_text)
	_attach(host, d)
	return d


## A message with a single button.
static func notice(host: Node, title: String, text: String, ok_text := "OK") -> KitDialog:
	var d := KitDialog.new()
	d._build(title, text, "", ok_text)
	_attach(host, d)
	return d


## Asks before a purchase. `spec` keys (all but title and price optional):
##   title      the item's name
##   kicker     what it is, on a chip ("EPIC TRACER")
##   texture    its picture (Texture2D), or
##   art        any Control to show as its picture
##   accent     its colour (a rarity colour): the chip and the picture's glow
##   price      in Arcade Tokens
##   was_price  the price before a sale (shown struck through)
##   balance    what the player has (default: the Wallet's balance)
##   note       one line under the name ("It goes to your Locker.")
##   yes_text   the word on the gold button (default "BUY")
##   on_yes     runs when the player confirms
## Focus starts on CANCEL. Short of tokens, the dialog says by how much and
## the gold button refuses. See UiKit.purchase.
static func purchase(host: Node, spec: Dictionary) -> KitDialog:
	var d := KitDialog.new()
	d._on_yes = spec.get("on_yes", Callable())
	d._build_purchase(spec)
	_attach(host, d)
	return d


## Shows `d` on its own layer above everything (pause menu, results, the
## Prizes overlays), covering the whole window. The layer lives under `host`,
## so the dialog goes when its screen does; added straight to `host`, a
## container would lay the dialog out as one more row or column, off screen.
static func _attach(host: Node, d: KitDialog) -> void:
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(d)
	host.add_child(layer)


func _build(title: String, text: String, yes_text: String, no_text: String) -> void:
	var col := _shell(620.0)
	var head := UiKit.sign_label(title, 52, UiKit.AMBER)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	if text != "":
		var info := UiKit.body(text, 600, UiKit.SIZE_LABEL)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(info)
	col.add_child(UiKit.spacer(UiKit.GAP_S))
	var yes: SignButton = null
	if yes_text != "":
		yes = UiKit.sign_button(yes_text, SignButton.Kind.PRIMARY)
		yes.pressed.connect(_close.bind(true))
	_answers(col, no_text, yes)


## The dim, the centred signboard and the column the dialog's content goes in.
func _shell(width: float) -> VBoxContainer:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiKit.apply(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim = ColorRect.new()
	_dim.color = Color(UiKit.INK, 0.74)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = UiKit.signboard()
	center.add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiKit.GAP_M)
	col.custom_minimum_size.x = width
	_panel.add_child(col)
	return col


## The row of answers: the safe one (teal, where focus starts) and, when
## there is one, the confirming button `yes`.
func _answers(col: VBoxContainer, no_text: String, yes: SignButton) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UiKit.GAP_L)
	col.add_child(row)
	var no := UiKit.sign_button(no_text, SignButton.Kind.SECONDARY)
	no.custom_minimum_size.x = 250
	no.pressed.connect(_close.bind(false))
	row.add_child(no)
	_safe = no
	if yes:
		yes.custom_minimum_size.x = maxf(250.0, yes.custom_minimum_size.x)
		row.add_child(yes)
		_trap(no, yes)
		_trap(yes, no)
	else:
		_trap(no, no)


func _build_purchase(spec: Dictionary) -> void:
	var accent: Color = spec.get("accent", UiKit.AMBER)
	var price := int(spec.get("price", 0))
	var balance := int(spec.get("balance", Wallet.balance()))
	var col := _shell(780.0)
	var head := UiKit.sign_label("CONFIRM PURCHASE", 40, UiKit.AMBER)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", UiKit.GAP_L)
	col.add_child(body)
	body.add_child(_purchase_art(spec, accent))
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.add_theme_constant_override("separation", UiKit.GAP_XS)
	body.add_child(side)
	var kicker := String(spec.get("kicker", ""))
	if kicker != "":
		var chip := UiKit.chip(kicker, accent, UiKit.SIZE_SMALL)
		chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		side.add_child(chip)
	var name_label := UiKit.sign_label(String(spec.get("title", "")), UiKit.SIZE_HEADING)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_constant_override("line_spacing", -10)
	side.add_child(name_label)
	var note := String(spec.get("note", ""))
	if note != "":
		var note_label := UiKit.body(note, 0.0, 22, UiKit.MUTED)
		note_label.add_theme_constant_override("line_spacing", -6)
		side.add_child(note_label)
	side.add_child(UiKit.spacer(UiKit.GAP_S))
	side.add_child(_money_row("PRICE", price, Wallet.COLOR, int(spec.get("was_price", 0))))
	side.add_child(_money_row("YOU HAVE", balance, UiKit.CREAM))
	var rule := ColorRect.new()
	rule.color = Color(UiKit.CREAM, 0.22)
	rule.custom_minimum_size.y = 2
	side.add_child(rule)
	if balance >= price:
		side.add_child(_money_row("AFTER", balance - price, UiKit.CREAM))
	else:
		side.add_child(_money_row("YOU NEED", price - balance, UiKit.RED))
	col.add_child(UiKit.spacer(UiKit.GAP_XS))
	var buy := UiKit.buy_button(price, String(spec.get("yes_text", "BUY")))
	buy.set_balance(balance)
	buy.buy_requested.connect(_close.bind(true))
	_answers(col, "CANCEL", buy)


## The item's picture on a dark card with a glow in its colour.
func _purchase_art(spec: Dictionary, accent: Color) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(PURCHASE_ART, PURCHASE_ART)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", KitTex.box_copy(&"card", Color.WHITE, Vector2(14, 14)))
	var glow := UiKit.box(Color.TRANSPARENT, Color(accent, 0.9), 14, 3, 0)
	glow.draw_center = false
	glow.shadow_color = Color(accent, 0.4)
	glow.shadow_size = 16
	frame.draw.connect(func() -> void: frame.draw_style_box(glow, Rect2(Vector2.ZERO, frame.size)))
	var art: Control = spec.get("art")
	if art == null:
		var picture := TextureRect.new()
		picture.texture = spec.get("texture")
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art = picture
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(art)
	return frame


## One line of the sum: a caption on the left, an amount with the token on the right.
func _money_row(caption: String, amount: int, color: Color, was := 0) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiKit.GAP_S)
	var name_label := UiKit.label(caption, 22, UiKit.MUTED, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	if was > amount:
		var old := UiKit.label(UiKit.num(was), 22, UiKit.MUTED, true)
		old.draw.connect(func() -> void: old.draw_line(Vector2(-2.0, old.size.y * 0.52), Vector2(old.size.x + 2.0, old.size.y * 0.52), UiKit.RED, 3.0, true))
		row.add_child(old)
	row.add_child(UiKit.spark_icon(30.0))
	var value := UiKit.label(UiKit.num(amount), 30, color, true)
	value.custom_minimum_size.x = 96
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	return row


## Focus cannot leave the dialog's buttons.
func _trap(b: Control, other: Control) -> void:
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		b.set_focus_neighbor(side, b.get_path_to(other))
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		b.set_focus_neighbor(side, b.get_path_to(b))
	b.focus_next = b.get_path_to(other)
	b.focus_previous = b.get_path_to(other)


func _ready() -> void:
	open_count += 1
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
		open_count -= 1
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
	tw.tween_callback((get_parent() if get_parent() is CanvasLayer else self).queue_free)
