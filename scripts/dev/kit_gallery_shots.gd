extends RefCounted
## Stills of the UI kit gallery (KitGallery) in one run: every page at rest
## and each of its stages, at each window size. Run it with a renderer,
## through the screenshot launcher:
##
##   godot --path . --resolution 1600x900 -- --profile=<copy> --shot=/tmp/kit/kit.png \
##       --shot-scene=menu --shot-run=res://scripts/dev/kit_gallery_shots.gd
##
## Saves <shot>_<page>[_<stage>]_<width>.png. Options:
##   --shot-kit-pages=a,b      only these pages (default: all of KitGallery.PAGES)
##   --shot-kit-sizes=WxH,...  window sizes (default 1600x900,960x540)
##   --shot-kit-stages=0       pages at rest only
## For Reduce motion, pass a profile whose settings.reduce_motion is true.

## Seconds a page gets to finish its entrances before a still.
const SETTLE := 0.7


func run(shot: Node, menu: Node) -> void:
	var tree := shot.get_tree()
	# The menu's live world is hidden behind the gallery: no need to render it.
	var backdrop: Variant = menu.get("_backdrop")
	if backdrop is Node3D:
		(backdrop as Node3D).visible = false
	var pages: Array = KitGallery.page_ids()
	if shot.args.has("kit-pages"):
		pages = Array(String(shot.args["kit-pages"]).split(",", false)).map(func(id: String) -> StringName: return StringName(id))
	var with_stages := String(shot.args.get("kit-stages", "1")) != "0"
	var gallery := KitGallery.open(menu)
	var base: String = shot.path.get_basename()
	for entry in String(shot.args.get("kit-sizes", "1600x900,960x540")).split(",", false):
		var window := Vector2i(int(entry.get_slice("x", 0)), int(entry.get_slice("x", 1)))
		tree.root.size = window
		await tree.create_timer(0.3).timeout
		for id: StringName in pages:
			var page := gallery.show_page(id)
			if page == null:
				print("[kit] no page %s" % id)
				continue
			await tree.create_timer(SETTLE).timeout
			await _save(tree, "%s_%s_%d.png" % [base, id, window.x])
			if not with_stages:
				continue
			for stage_name in page.stages():
				page = gallery.show_page(id)
				await tree.create_timer(0.2).timeout
				# A stage returns at the moment worth a still (mid-roll, tip up).
				await page.stage(stage_name)
				await _save(tree, "%s_%s_%s_%d.png" % [base, id, stage_name, window.x])
	print("[kit] DONE")


func _save(tree: SceneTree, file: String) -> void:
	await RenderingServer.frame_post_draw
	var err := tree.root.get_texture().get_image().save_png(file)
	print("[kit] saved %s error=%d" % [file, err])
