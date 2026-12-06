extends SceneTree
## Contact sheet of the drawn cosmetic icons (CosmeticIcon) and the sight lens
## insets (SightPreview), at Locker card size, on the card colour:
##
##   gdx --resolution 1600x1000 --script res://tools/icon_gallery.gd -- --slot=kill_effect --out=/tmp/x.png
##
## Options:
##   --slot=kill_effect|tracer|weapon_cell|weapon_sight   which icons (default kill_effect)
##   --ids=a,b        only these items
##   --size=WxH       tile size (default 164x140, the Locker card's picture)
##   --cols=n         tiles per row (default 8)
##   --t=seconds      the animation clock every icon is frozen at (default 1.3)
##   --page=n         the n-th (from 0) screenful when the tiles do not fit
##   --reduce=1       draw with Reduce motion on
##   --bench=1        let the icons run for 240 frames and print the mean frame time
## Sights draw their lens view (SightPreview), as the Locker's reticle inset shows it.
## Script mode compiles this file before the autoloads exist, so game
## singletons are reached through root.get_node().

const CARD := Color("2a2452")
const LABEL_H := 30

var opts := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.trim_prefix("--").split("=", true, 1)
			opts[kv[0]] = kv[1]
	create_timer(300.0).timeout.connect(func(): quit(2))
	_run.call_deferred()


func _opt(key: String, default_value: String) -> String:
	return String(opts.get(key, default_value))


func _run() -> void:
	for f in 3:
		await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	if _opt("reduce", "0") == "1":
		root.get_node("Settings").set_value("reduce_motion", true)
	var slot := StringName(_opt("slot", "kill_effect"))
	var ids := _opt("ids", "")
	var items := []
	for it in root.get_node("Cosmetics").items_for(slot):
		if ids == "" or String(it.id) in ids.split(","):
			items.append(it)
	items.sort_custom(func(a, b): return a.rarity < b.rarity or a.rarity == b.rarity and a.sort_order < b.sort_order)
	var wh := _opt("size", "164x140").split("x")
	var tile := Vector2(float(wh[0]), float(wh[1]))
	var cols := int(_opt("cols", "8"))
	var per_page := cols * maxi(1, int((root.size.y - 8) / (tile.y + LABEL_H + 8)))
	var page := int(_opt("page", "0"))
	items = items.slice(page * per_page, (page + 1) * per_page)
	var bg := ColorRect.new()
	bg.color = Color("140f2c")
	bg.size = Vector2(root.size)
	root.add_child(bg)
	var grid := GridContainer.new()
	grid.columns = cols
	grid.position = Vector2(8, 8)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	bg.add_child(grid)
	var t := float(_opt("t", "1.3"))
	var icons := []
	for it in items:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		var card := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = CARD
		sb.set_corner_radius_all(10)
		card.add_theme_stylebox_override("panel", sb)
		card.custom_minimum_size = tile
		card.clip_contents = true
		box.add_child(card)
		var icon: Control
		if slot == &"weapon_sight":
			icon = load("res://scripts/weapons/sights/sight_preview.gd").new(it)
		else:
			icon = load("res://scripts/cosmetics/cosmetic_icon.gd").new(it)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.add_child(icon)
		icons.append(icon)
		var label := Label.new()
		label.text = "%s [%s]" % [it.display_name, ["C", "R", "E", "L", "M", "MY"][it.rarity]]
		label.add_theme_font_size_override("font_size", 13)
		label.custom_minimum_size = Vector2(tile.x, LABEL_H)
		label.clip_text = true
		box.add_child(label)
		grid.add_child(box)
	for f in 4:
		await process_frame
	if _opt("bench", "0") == "1":
		var start := Time.get_ticks_usec()
		for f in 240:
			await process_frame
		print("[icon_gallery] bench: %.2f ms per frame over 240 frames, %d moving icons" % [(Time.get_ticks_usec() - start) / 240000.0, icons.filter(func(i): return i.is_processing()).size()])
	for icon in icons:
		var moving: bool = icon.is_processing()
		icon.set_process(false)
		icon.set("_time", t)
		icon.queue_redraw()
		if moving and "_glass" in icon:
			icon._process(0.0)
	for f in 4:
		await process_frame
	var out := _opt("out", "/tmp/icons/gallery.png")
	root.get_viewport().get_texture().get_image().save_png(out)
	print("[icon_gallery] saved ", out, " (", items.size(), " icons)")
	quit(0)
