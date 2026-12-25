extends KitGalleryPage
## Gallery page: the item card (ItemCard) in every state. Its one hover, the
## tag row at the text floor, the rarity glow, marks, the placeholder, and
## how tags behave on narrow cards.

const CARD := Vector2(176, 206)
const RARE := Color("4aa3ff")
const EPIC := Color("b06bff")
const LEGENDARY := Color("ffb23e")

var _index := 0
var _group := ButtonGroup.new()
var _hovered: Array[ItemCard] = []
var _first: ItemCard


func build() -> void:
	var cols := columns([1328, 0], UiKit.GAP_L)
	cols[0].add_theme_constant_override("separation", UiKit.GAP_S)
	_states(cols[0])
	_tag_row(cols[0])
	_dressing(cols[0])
	_sizes(cols[1])
	for card in _hovered:
		KitHover.force.call_deferred(card, true)


func stages() -> PackedStringArray:
	return ["focus"]


## Keyboard focus on a card: the focus ring and the lift, as a pad player sees it.
func stage(stage_name: String) -> void:
	if stage_name == "focus":
		_first.grab_focus()


func _card(title: String, card_size := CARD) -> ItemCard:
	var card := UiKit.item_card(title, card_size)
	card.set_preview(picture(_index))
	card.button_group = _group
	_index += 1
	return card


func _states(v: VBoxContainer) -> void:
	v.add_child(UiKit.section("STATES", "one hover: the pointer and pad focus lift a card the same way; set_locked(), set_price()"))
	var row := row_in(v)
	_first = sample(row, "at rest", _card("PULSE PISTOL")) as ItemCard
	_first.set_status("Sidearm")
	var lifted := sample(row, "hover / focus", _card("ION CARBINE")) as ItemCard
	lifted.set_status("Carbine")
	_hovered.append(lifted)
	var chosen := sample(row, "selected", _card("RAIL LANCER")) as ItemCard
	chosen.set_status("Lance")
	chosen.selected = true
	var locked := sample(row, "locked", _card("COMET CANNON")) as ItemCard
	locked.set_locked("LV 34")
	var offer := sample(row, "priced", _card("COMET TRAIL")) as ItemCard
	offer.set_price(450)
	var dear := sample(row, "cannot pay", _card("STAR SHOWER")) as ItemCard
	dear.set_price(98000, false)
	var off := sample(row, "disabled", _card("SOLD OUT")) as ItemCard
	off.set_status("Sold today")
	off.disabled = true


func _tag_row(v: VBoxContainer) -> void:
	v.add_child(UiKit.section("TAG ROW", "set_tag(text, colour), set_new(true): 20 px, in a row of their own, never over the picture"))
	var row := row_in(v)
	var tagged := sample(row, "a tag", _card("NEON KOI")) as ItemCard
	tagged.set_tag("EQUIPPED")
	var fresh := sample(row, "NEW", _card("GLITTER BOMB")) as ItemCard
	fresh.set_new(true)
	var sale := sample(row, "both", _card("TIGER STRIPE")) as ItemCard
	sale.set_tag("-20%", UiKit.PINK)
	sale.set_new(true)
	sale.set_price(3600)
	var owned := sample(row, "any colour", _card("BUBBLEGUM")) as ItemCard
	owned.set_tag("OWNED", UiKit.GREEN)
	var both := sample(row, "tight: a dot", _card("MIDWAY GOLD")) as ItemCard
	both.set_tag("EQUIPPED")
	both.set_new(true)
	var long_tag := sample(row, "long: closes up", _card("LEVEL REWARD")) as ItemCard
	long_tag.set_tag("NEXT  ·  LV 100", UiKit.PINK)
	var cut := sample(row, "longer: cut", _card("PRIZE PRINT")) as ItemCard
	cut.set_tag("LIMITED EDITION RUN", UiKit.AMBER)


func _dressing(v: VBoxContainer) -> void:
	v.add_child(UiKit.section("GLOW · MARKS · PLACEHOLDER", "set_glow(colour), set_marks(n, of), set_skeleton(true)"))
	var row := row_in(v)
	var rare := sample(row, "glow, at rest", _card("ARCTIC CAMO")) as ItemCard
	rare.set_rarity(RARE)
	rare.set_glow(RARE)
	var epic := sample(row, "glow, hover", _card("VIOLET HAZE")) as ItemCard
	epic.set_rarity(EPIC)
	epic.set_glow(EPIC)
	_hovered.append(epic)
	var legend := sample(row, "glow, hover", _card("SUNBURST")) as ItemCard
	legend.set_rarity(LEGENDARY)
	legend.set_glow(LEGENDARY)
	_hovered.append(legend)
	var some := sample(row, "2 of 5 marks", _card("TIN SERGEANT")) as ItemCard
	some.set_marks(2)
	some.set_status("Rifle")
	var all := sample(row, "all marks", _card("RINGMASTER")) as ItemCard
	all.set_marks(5)
	all.set_status("Rifle")
	all.set_glow(UiKit.AMBER)
	_hovered.append(all)
	var loading := sample(row, "placeholder", UiKit.item_card("", CARD)) as ItemCard
	loading.set_skeleton(true)
	var loading_too := sample(row, "", UiKit.item_card("", CARD)) as ItemCard
	loading_too.set_skeleton(true)


## Other sizes: the narrow cards of a tight grid and a large offer.
func _sizes(v: VBoxContainer) -> void:
	v.add_child(UiKit.section("SIZES"))
	var row := row_in(v, UiKit.GAP_S)
	for entry in [["RIPSAW", "1ST"], ["SARSAPARILLA SIX", ""], ["KALEIDOSCOPE", "2ND"]]:
		var small := _card(entry[0], Vector2(116, 156))
		small.set_tag(entry[1])
		small.set_new(entry[1] == "")
		row.add_child(small)
	v.add_child(note("Narrow cards trim their inset; a name shrinks to keep whole words."))
	var big := _card("GRAND PRIZE", Vector2(300, 300))
	big.set_tag("LEGENDARY", LEGENDARY)
	big.set_new(true)
	big.set_rarity(LEGENDARY)
	big.set_glow(LEGENDARY)
	big.set_marks(3)
	big.set_price(12500)
	big.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(big)
	v.add_child(note("A large offer with everything on: tag, NEW, rarity line, glow, marks and a price."))
	v.add_child(UiKit.section("LOCKED CARD"))
	var locked := _card("LAST RIDE", Vector2(220, 190))
	locked.set_locked("CLEAR WORLD 14")
	locked.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(locked)
