extends RefCounted
## Screenshots every menu page in one run, saved as <shot>_<page>.png, with
## every tab of the pages that have tab rows as <shot>_<page>-<tab>.png.
## Run it through the screenshot launcher with a renderer:
##
##   gdx --resolution 1600x900 -- --profile=<copy> --shot=/tmp/tour.png \
##       --shot-scene=menu --shot-run=res://scripts/dev/menu_tour.gd
##
## --shot-tour-pages=a,b limits it to those page ids; --shot-tour-tabs=0 skips
## the tabs; --shot-tour-size=WxH resizes the window first; --shot-tour-pad=1
## shows the pad's key glyphs (as if a pad were in use).

## Seconds a page gets to slide in, stagger and count up before its capture.
const SETTLE := 1.2


func run(shot: Node, menu: Node) -> void:
	var tree: SceneTree = shot.get_tree()
	var size_arg := String(shot.args.get("tour-size", ""))
	if size_arg != "":
		var wh := size_arg.split("x")
		tree.root.size = Vector2i(int(wh[0]), int(wh[1]))
		await tree.create_timer(0.3, true, false, true).timeout
	if String(shot.args.get("tour-pad", "0")) == "1":
		GamepadInput.in_use = true
		NavHint.device_changed()
	var ids: Array = ["title"] + menu._home.known_pages.filter(func(id): return id != "title")
	var only := String(shot.args.get("tour-pages", ""))
	if only != "":
		ids = Array(only.split(",", false))
	for id in ids:
		menu._show(id, false)
		await _settle(tree)
		await _save(shot, tree, id)
		if String(shot.args.get("tour-tabs", "1")) == "1":
			var page: Node = menu.page(id)
			var tabs := _tab_row(page.get_parent() if page else null)
			if tabs:
				var first: StringName = tabs.ids()[0]
				for tab_id in tabs.ids().slice(1):
					tabs.select(tab_id, true)
					await _settle(tree)
					await _save(shot, tree, "%s-%s" % [id, tab_id])
				tabs.select(first, true)


## The page's first visible tab row with more than one tab, or null.
static func _tab_row(page: Node) -> KitTabs:
	if page == null:
		return null
	for node in page.find_children("*", "KitTabs", true, false):
		var tabs := node as KitTabs
		if tabs.is_visible_in_tree() and tabs.ids().size() > 1:
			return tabs
	return null


static func _settle(tree: SceneTree) -> void:
	await tree.create_timer(SETTLE, true, false, true).timeout


static func _save(shot: Node, tree: SceneTree, name: String) -> void:
	await RenderingServer.frame_post_draw
	var file := "%s_%s.png" % [String(shot.path).get_basename(), name]
	tree.root.get_texture().get_image().save_png(file)
	print("[tour] saved ", file)
