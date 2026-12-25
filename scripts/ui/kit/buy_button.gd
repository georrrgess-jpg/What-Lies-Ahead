class_name BuyButton
extends SignButton
## The one button that spends Arcade Tokens: a gold sign with the word
## ("BUY") and the price on a dark plate beside the token. It follows the
## Wallet: while the player is short the price is red in a red-rimmed plate
## and a press is refused with a shake, so a button never promises a
## purchase the player cannot make.
##
##   var buy := UiKit.buy_button(4500)
##   buy.buy_requested.connect(_ask)                  # the player can pay: open the purchase dialog
##   buy.short_pressed.connect(_explain)              # optional: (missing) when they cannot
##   buy.set_price(3600, 4500)                        # a sale: the old price struck through
##
## Connect buy_requested, not pressed (pressed also fires when the press is
## refused). UiKit.purchase() is the dialog that goes with it.

## The player pressed the button and can pay the price.
signal buy_requested
## The player pressed the button `missing` tokens short (the press was refused).
signal short_pressed(missing: int)

## Lettering on the gold face.
const WORD_COLOR := Color("3a1a08")
## The dimmed old price of a sale.
const WAS_COLOR := Color("b9add9")

## The price, in Arcade Tokens.
var price := 0

var _was := 0
## A fixed balance to judge the price against; -1 follows the Wallet.
var _balance := -1
var _font_size := UiKit.SIZE_BUTTON
var _row: HBoxContainer
var _word: Label
var _plate: PanelContainer
var _plate_box: StyleBoxFlat
var _amount: Label
var _was_label: Label
## Air between a sale's old price and the new one.
var _was_gap: Control
var _pad: MarginContainer


static func make_buy(price_value: int, word := "BUY", font_size := UiKit.SIZE_BUTTON) -> BuyButton:
	var b := BuyButton.new()
	b.kind = Kind.GOLD
	b._font_size = font_size
	b.add_theme_font_size_override("font_size", font_size)
	b._style()
	b._build(word)
	b.set_price(price_value)
	return b


func _build(word: String) -> void:
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", roundi(_font_size * 0.4))
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_row)
	_word = UiKit.label(word, _font_size, WORD_COLOR, true)
	_word.add_theme_constant_override("shadow_offset_y", 0)
	_word.add_theme_color_override("font_outline_color", Color(1.0, 0.95, 0.75, 0.5))
	_word.add_theme_constant_override("outline_size", 4)
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(_word)
	_plate = PanelContainer.new()
	_plate_box = UiKit.box(Color(UiKit.INK, 0.94), Color.TRANSPARENT, 64, 2, 0)
	_plate_box.content_margin_top = 1
	_plate_box.content_margin_bottom = 1
	_plate.add_theme_stylebox_override("panel", _plate_box)
	_plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(_plate)
	_pad = MarginContainer.new()
	_pad.add_theme_constant_override("margin_left", roundi(_font_size * 0.28))
	_pad.add_theme_constant_override("margin_right", roundi(_font_size * 0.4))
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(_pad)
	var inner := HBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.add_child(inner)
	inner.add_child(UiKit.spark_icon(_font_size * 0.95))
	_was_label = UiKit.label("", maxi(UiKit.SIZE_SMALL, roundi(_font_size * 0.6)), WAS_COLOR, true)
	_was_label.add_theme_constant_override("shadow_offset_y", 0)
	_was_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_was_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_was_label.visible = false
	_was_label.draw.connect(_strike)
	inner.add_child(_was_label)
	_was_gap = Control.new()
	_was_gap.custom_minimum_size.x = roundf(_font_size * 0.1)
	_was_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_was_gap.visible = false
	inner.add_child(_was_gap)
	_amount = UiKit.label("0", roundi(_font_size * 0.86), Wallet.COLOR, true)
	_amount.add_theme_constant_override("shadow_offset_y", 0)
	_amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(_amount)
	_row.minimum_size_changed.connect(_fit)
	button_down.connect(_seat.bind(true))
	button_up.connect(_seat.bind(false))
	Wallet.balance_changed.connect(_refresh.unbind(1))
	_seat(false)


## Sets the price. `was_price` above it shows a sale: the old price struck
## through before the new one.
func set_price(new_price: int, was_price := 0) -> void:
	price = new_price
	_was = was_price if was_price > new_price else 0
	_amount.text = UiKit.num(price)
	_was_label.text = UiKit.num(_was)
	_was_label.visible = _was > 0
	_was_gap.visible = _was > 0
	_was_label.queue_redraw()
	_refresh()


## The word on the face ("BUY", "UNLOCK", "BUY PASS").
func set_word(word: String) -> void:
	_word.text = word
	_fit()


## Judges the price against `balance` instead of the Wallet (a preview, a
## currency the Wallet does not hold). -1 follows the Wallet again.
func set_balance(balance: int) -> void:
	_balance = balance
	_refresh()


## Tokens the player still needs (0 when they can pay).
func missing() -> int:
	return maxi(0, price - (_balance if _balance >= 0 else Wallet.balance()))


## The price turns red in a red rim while the player is short, and the
## button's tip says by how much.
func _refresh() -> void:
	var short := missing()
	_amount.add_theme_color_override("font_color", UiKit.RED if short > 0 else Wallet.COLOR)
	_plate_box.border_color = UiKit.RED if short > 0 else Color.TRANSPARENT
	tooltip_text = "%s more %s needed." % [UiKit.num(short), Wallet.CURRENCY] if short > 0 else ""
	_fit()


## The button is as wide and as tall as its face needs.
func _fit() -> void:
	var box := get_theme_stylebox(&"normal")
	var need := _row.get_combined_minimum_size()
	custom_minimum_size = Vector2(
		maxf(custom_minimum_size.x, need.x + box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT)),
		need.y + box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM))


## Keeps the face inside the sign's padding, and drops it with the sign
## while the button is held down.
func _seat(down: bool) -> void:
	var box := get_theme_stylebox(&"pressed" if down else &"normal")
	_row.offset_left = box.get_margin(SIDE_LEFT)
	_row.offset_right = -box.get_margin(SIDE_RIGHT)
	_row.offset_top = box.get_margin(SIDE_TOP)
	_row.offset_bottom = -box.get_margin(SIDE_BOTTOM)


## The line through a sale's old price.
func _strike() -> void:
	var y := _was_label.size.y * 0.52
	_was_label.draw_line(Vector2(-2.0, y), Vector2(_was_label.size.x + 2.0, y), UiKit.RED, 3.0, true)


## A press buys only when the player can pay; otherwise it is refused.
func _on_pressed() -> void:
	var short := missing()
	if short > 0:
		UiFx.deny(self)
		short_pressed.emit(short)
		return
	UiSound.click()
	buy_requested.emit()
