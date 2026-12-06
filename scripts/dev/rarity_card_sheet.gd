extends RefCounted
## Contact sheets of cosmetic cards, one row per slot and one column per
## rarity (Common to Mythic), to judge the rarity card art (RarityFrame,
## thumbnails, title plaques) side by side at full size. Run it with:
##
##   gdx --resolution 1600x900 -- --profile=<scratch copy> --shot=/tmp/cards.png \
##       --shot-scene=locker --shot-run=res://scripts/dev/rarity_card_sheet.gd
##
## Saves <shot>_1.png, <shot>_2.png and <shot>_3.png (four slots each); the
## first card of each sheet has keyboard focus (the hover look). The baked
## thumbnails are saved in <shot>_thumbs/. With --shot-cards=pages it instead
## saves the pages that show cosmetic cards outside the Locker and Shop:
## <shot>_prizes_collection.png, <shot>_prizes_counter.png, <shot>_career.png.

const SLOTS := [
	[&"weapon_finish", &"avatar", &"weapon_charm", &"title"],
	[&"banner", &"gloves", &"weapon_sight", &"weapon_decal"],
	[&"kill_effect", &"tracer", &"weapon_cell", &"weapon_finish"],
]


func run(shot: Node, menu: Node) -> void:
	var tree := shot.get_tree()
	if String(shot.args.get("cards", "")) == "pages":
		await _pages(shot, menu)
		return
	var layer := CanvasLayer.new()
	layer.layer = 100
	tree.root.add_child(layer)
	var thumbs := CosmeticThumbs.new()
	layer.add_child(thumbs)
	var base := String(shot.path).get_basename()
	for page in SLOTS.size():
		var bg := ColorRect.new()
		bg.color = Color("1d1338")
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.add_child(bg)
		var grid := GridContainer.new()
		grid.columns = CosmeticItem.Rarity.size()
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 14)
		grid.position = Vector2(24, 24)
		bg.add_child(grid)
		var first: LockerCard
		for slot: StringName in SLOTS[page]:
			for r in CosmeticItem.Rarity.size():
				var it := _pick(slot, r, page)
				if it == null:
					grid.add_child(Control.new())
					grid.get_child(-1).custom_minimum_size = LockerCard.CARD_SIZE
					continue
				var card := LockerCard.create()
				grid.add_child(card)
				var weapon := GameData.weapon(it.weapon_id) if it.weapon_id != &"" else GameData.weapon(&"scatter_blaster")
				card.show_item(it, weapon, thumbs)
				if first == null:
					first = card
		for i in 30:
			await tree.process_frame
		if first:
			first.grab_focus()
		while not (thumbs._queue.is_empty() and thumbs._job.is_empty()):
			await tree.process_frame
		for i in 40:
			await tree.process_frame
		var img := shot.get_viewport().get_texture().get_image()
		img.save_png("%s_%d.png" % [base, page + 1])
		print("[cards] saved %s_%d.png" % [base, page + 1])
		bg.queue_free()
		await tree.process_frame
	# The thumbnails themselves, at full size.
	DirAccess.make_dir_recursive_absolute(base + "_thumbs")
	for k: String in CosmeticThumbs._cache:
		(CosmeticThumbs._cache[k] as Texture2D).get_image().save_png("%s_thumbs/%s.png" % [base, k.replace(":", "_").replace("@", "_")])


## The first item of `slot` and rarity `r` (the third sheet's second skin row
## takes the last one instead, for variety).
func _pick(slot: StringName, r: int, page: int) -> CosmeticItem:
	var found: Array[CosmeticItem] = []
	for it: CosmeticItem in GameData.cosmetics():
		if it.slot == slot and int(it.rarity) == r:
			found.append(it)
	if found.is_empty():
		return null
	return found[-1] if page == 2 and slot == &"weapon_finish" else found[0]


## The Prizes collection and counter, and the Career page, one still each.
func _pages(shot: Node, menu: Node) -> void:
	var tree := shot.get_tree()
	var base := String(shot.path).get_basename()
	# A handful of prints for the collection to show.
	PrizePrints.add_capsules(12)
	for i in 12:
		PrizePrints.open_capsule()
	for view: StringName in [&"collection", &"counter"]:
		menu._show("prizes", false)
		menu.page("prizes").show_view(view)
		await _still(shot, "%s_prizes_%s.png" % [base, view])
	menu._show("career", false)
	await _still(shot, "%s_career.png" % base)
	await tree.process_frame


func _still(shot: Node, path: String) -> void:
	var tree := shot.get_tree()
	for i in 150:
		await tree.process_frame
	shot.get_viewport().get_texture().get_image().save_png(path)
	print("[cards] saved " + path)
