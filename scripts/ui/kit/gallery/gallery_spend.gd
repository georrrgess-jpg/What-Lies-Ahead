extends KitGalleryPage
## Gallery page: locks and buying. The lock plate and chip, the locked
## button, the gold BuyButton (affordable, short, on sale) and the purchase
## dialog.

var _locked: SignButton


func build() -> void:
	var cols := columns([620, 0, 520])
	_locks(cols[0])
	_buttons(cols[1])
	_buying(cols[2])


func stages() -> PackedStringArray:
	return ["dialog", "dialog_short", "locked_focus"]


## "dialog": the purchase dialog. "dialog_short": the same, tokens short.
## "locked_focus": keyboard focus on a locked button and its tip.
func stage(stage_name: String) -> void:
	match stage_name:
		"dialog":
			UiKit.purchase(self, _offer(12340))
		"dialog_short":
			UiKit.purchase(self, _offer(3300))
		"locked_focus":
			_locked.grab_focus()
			KitTip.show_now(_locked)
	await get_tree().create_timer(0.5).timeout


func _offer(balance: int) -> Dictionary:
	return {"title": "COMET TRAIL", "kicker": "EPIC TRACER", "art": picture(4), "accent": Color("b06bff"),
		"price": 3600, "was_price": 4500, "balance": balance, "note": "It goes to your Locker."}


func _locks(v: VBoxContainer) -> void:
	v.add_child(UiKit.section("LOCK PLATE", "UiKit.lock_plate(requirement, detail, fraction, text)"))
	v.add_child(UiKit.lock_plate("CLEAR NEON SKYLINE", "Finish world 2 to open this one."))
	v.add_child(UiKit.lock_plate("15,000 KILLS", "With the Ringmaster.", 0.1, "1,500 / 15,000"))
	v.add_child(UiKit.lock_plate("REACH LEVEL 40"))
	v.add_child(UiKit.section("LOCK CHIP", "UiKit.lock_chip(requirement)"))
	var chips := row_in(v, UiKit.GAP_S)
	for text in ["LV 34", "WAVE 20", "CLEAR WORLD 5"]:
		chips.add_child(UiKit.lock_chip(text))
	v.add_child(note("One padlock, amber lettering, always with what opens it: the same on a plate, a chip, a card and a button."))


func _buttons(v: VBoxContainer) -> void:
	v.add_child(UiKit.section("LOCKED BUTTON", "button.set_locked(requirement, hint)"))
	_locked = UiKit.sign_button("DEPLOY")
	_locked.set_locked("CLEAR NEON SKYLINE", "Finish world 2 to open Candy Works.")
	sample(v, "at rest", _locked)
	var small := UiKit.sign_button("EQUIP", SignButton.Kind.SECONDARY, 30)
	small.set_locked("LEVEL 20")
	sample(v, "a smaller button", small)
	var row := row_in(v, UiKit.GAP_S)
	var icon := UiKit.icon_button(&"icon_film")
	icon.set_locked("FINISH THE TUTORIAL")
	row.add_child(icon)
	var tab := UiKit.toggle_button("ENDLESS")
	tab.set_locked("WORLD 3")
	row.add_child(tab)
	var open := UiKit.sign_button("OPEN AGAIN", SignButton.Kind.SECONDARY, 30)
	open.set_locked("LEVEL 5")
	open.set_locked("")
	row.add_child(open)
	v.add_child(note("A locked button is not a grey one: it keeps focus, says what opens it, and answers a press with a rattle and a shake (pressed does not fire; locked_pressed does). Disabled stays for actions that make no sense right now:"))
	var off := UiKit.sign_button("DISABLED", SignButton.Kind.PRIMARY, 30)
	off.disabled = true
	off.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(off)


func _buying(v: VBoxContainer) -> void:
	v.add_child(UiKit.section("BUY BUTTON", "UiKit.buy_button(price)"))
	var can := UiKit.buy_button(4500)
	can.set_balance(12340)
	sample(v, "the player can pay", can)
	var short := UiKit.buy_button(98000)
	short.set_balance(12340)
	sample(v, "short: red price, refuses with a shake", short)
	var sale := UiKit.buy_button(3600)
	sale.set_price(3600, 4500)
	sale.set_balance(12340)
	sample(v, "set_price(3600, 4500): a sale", sale)
	var row := row_in(v)
	var small := UiKit.buy_button(450, "BUY", 26)
	small.set_balance(12340)
	row.add_child(small)
	var word := UiKit.buy_button(20000, "UNLOCK", 26)
	word.set_balance(12340)
	row.add_child(word)
	v.add_child(note("Gold is the colour of spending. Connect buy_requested; UiKit.purchase(host, spec) is the dialog that asks (stages: dialog, dialog_short)."))
