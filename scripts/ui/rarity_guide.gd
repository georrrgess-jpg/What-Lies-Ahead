class_name RarityGuide
extends KitDialog
## The Rarity Guide of the Locker and the Shop: the six tiers of the Rarity
## Code (scripts/cosmetics/rarity_code.gd), each with its word, what it means,
## why it costs what it does and an example the player can look up. Opened by
## the rarity chip or the star button of the item signboard (CosmeticPanel).
##
##   RarityGuide.open(self, item)   # item: the tier to light up, or null

## One example per rarity (ids that have shipped; a missing one is skipped).
const EXAMPLES := [&"fin_bubblegum", &"finish_seafoam_chrome", &"fin_cotton_candy", &"fin_jackpot", &"mastery_gold", &"fin_celestial_midway"]


## Shows the guide over `host`; the row of `item`'s rarity is lit.
static func open(host: Node, item: CosmeticItem = null) -> RarityGuide:
	var d := RarityGuide.new()
	d._build("THE RARITY CODE", "", "", "GOT IT")
	d._fill(item)
	_attach(host, d)
	return d


func _fill(item: CosmeticItem) -> void:
	var col := _panel.get_child(0) as VBoxContainer
	col.custom_minimum_size.x = 1180
	var intro := UiKit.body("Every rarity means something you can see. The higher the rarity, the more the item does.", 1180, UiKit.SIZE_SMALL, UiKit.MUTED)
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(intro)
	col.move_child(intro, 1)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", UiKit.GAP_XS)
	col.add_child(rows)
	col.move_child(rows, 2)
	for r in [0, 1, 2, 3, 5, 4]:
		rows.add_child(_row(r, item != null and int(item.rarity) == r))


## One tier: its chip, what it means and costs, and an example.
func _row(r: int, lit: bool) -> Control:
	var tint := CosmeticItem.rarity_color(r)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.INK, 0.7 if lit else 0.45), tint if lit else Color(tint, 0.35), 14, 3 if lit else 2, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiKit.GAP_M)
	plate.add_child(row)
	var chip := UiKit.chip(RarityCode.chip_text(r), tint, 20)
	chip.custom_minimum_size.x = 290
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chip)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	text.add_child(UiKit.body(RarityCode.MEANINGS[r], 820, 22, UiKit.CREAM))
	var example := Cosmetics.item(EXAMPLES[r])
	var note: String = RarityCode.PRICE_NOTES[r]
	if example:
		note += "   e.g. %s: %s" % [example.display_name, RarityCode.does_line(example).split(": ", true, 1)[-1]]
	text.add_child(UiKit.body(note, 820, UiKit.SIZE_SMALL, tint.lerp(UiKit.CREAM, 0.35)))
	if r == CosmeticItem.Rarity.MYTHIC:
		MythicFx.dress(chip, example)
	return plate
