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
## thumbnails are saved in <shot>_thumbs/.

const SLOTS := [
	[&"weapon_finish", &"avatar", &"weapon_charm", &"title"],
	[&"banner", &"gloves", &"weapon_sight", &"weapon_decal"],
	[&"kill_effect", &"tracer", &"weapon_cell", &"weapon_finish"],
]


func run(shot: Node, _menu: Node) -> void:
	var tree := shot.get_tree()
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
