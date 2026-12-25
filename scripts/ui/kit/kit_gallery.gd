class_name KitGallery
extends Control
## The kit's gallery: every component in every state, one page per family.
## It is the living companion of docs/UI_STYLE.md, the quickest way to check
## a change to the kit, and a screen the layout probe walks at every window
## size (scripts/dev/ui_layout_probe.gd).
##
##   godot --path . -- --shot=out.png --shot-kit=cards              # one page
##   godot --path . -- --shot=out.png --shot-kit=feedback:toasts    # a page with one of its stages run
##   godot --path . -- --shot=/tmp/kit/x.png --shot-scene=menu \
##       --shot-run=res://scripts/dev/kit_gallery_shots.gd           # every page and stage, two sizes
##
## A page shows its components at rest; a stage is something that happens
## (toasts arriving, a tip showing, a dialog open), run on demand so the
## resting page stays still for the probe.
##
## To add a page: a script in scripts/ui/kit/gallery/ that extends
## KitGalleryPage (build(), and stages() / stage() if it has any), and one
## line in PAGES. Nothing else knows the list.

## id: [tab text, script]. The tabs follow this order.
const PAGES := {
	&"basics": ["BASICS", "res://scripts/ui/kit/gallery/gallery_basics.gd"],
	&"cards": ["CARDS", "res://scripts/ui/kit/gallery/gallery_cards.gd"],
	&"meters": ["METERS", "res://scripts/ui/kit/gallery/gallery_meters.gd"],
	&"feedback": ["FEEDBACK", "res://scripts/ui/kit/gallery/gallery_feedback.gd"],
	&"spend": ["LOCKS & BUYING", "res://scripts/ui/kit/gallery/gallery_spend.gd"],
}
## Over the menu, under toasts (80), dialogs (90) and tips (95).
const LAYER := 20
const BACKGROUND := Color("241743")
## Height of the header row (title and page tabs) over the page.
const HEADER := 92.0

var _tabs: KitTabs
var _body: Control
var _page: KitGalleryPage
var _first: StringName = &"basics"


## Opens the gallery over `host` on a layer of its own, showing `page`
## ("cards", or "feedback:toasts" to also run that stage). Returns it.
static func open(host: Node, page := "") -> KitGallery:
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	var gallery := KitGallery.new()
	var id := StringName(page.get_slice(":", 0))
	if PAGES.has(id):
		gallery._first = id
	layer.add_child(gallery)
	host.add_child(layer)
	if page.contains(":"):
		gallery.run_stage.call_deferred(page.get_slice(":", 1))
	return gallery


## The page ids, in tab order.
static func page_ids() -> Array:
	return PAGES.keys()


## Closes the gallery (with the layer open() gave it) and whatever it left
## floating.
func close() -> void:
	KitToast.clear()
	KitTip.hide_all()
	var layer := get_parent() as CanvasLayer
	if layer and layer.layer == LAYER and layer.get_child_count() == 1:
		layer.queue_free()
	else:
		queue_free()


func _ready() -> void:
	UiKit.apply(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = BACKGROUND
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var head := HBoxContainer.new()
	head.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, UiKit.PAGE_MARGIN)
	head.offset_top = UiKit.GAP_L
	head.offset_bottom = UiKit.GAP_L + 64.0
	head.add_theme_constant_override("separation", UiKit.GAP_L)
	add_child(head)
	var title := UiKit.sign_label("UI KIT", UiKit.SIZE_HEADING, UiKit.AMBER)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	_tabs = KitTabs.make(24, true)
	_tabs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for id: StringName in PAGES:
		_tabs.add_tab(id, PAGES[id][0])
	_tabs.tab_changed.connect(show_page)
	head.add_child(_tabs)
	_body = Control.new()
	_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, UiKit.PAGE_MARGIN)
	_body.offset_top = UiKit.GAP_L + HEADER
	_body.offset_bottom = -UiKit.GAP_XL
	add_child(_body)
	show_page(_first)


## A pad or the keyboard drives the gallery, not the screen under it: with
## nothing of the gallery focused (as it opens, so that a still shows the
## page at rest), the first navigation press lands on the selected tab.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse or KitDialog.open_count > 0 or not _is_navigation(event):
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus and is_ancestor_of(focus):
		return
	var tab := _tabs.button(_tabs.current)
	if tab:
		get_viewport().set_input_as_handled()
		tab.grab_focus()


func _is_navigation(event: InputEvent) -> bool:
	for action in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept", &"ui_focus_next", &"ui_focus_prev"]:
		if event.is_action_pressed(action):
			return true
	return false


## Shows the page `id` (see PAGES) and returns it.
func show_page(id: StringName) -> KitGalleryPage:
	if _page:
		_body.remove_child(_page)
		_page.queue_free()
		_page = null
	KitToast.clear()
	KitTip.hide_all()
	if not PAGES.has(id):
		return null
	_tabs.select(id)
	_page = (load(PAGES[id][1]) as GDScript).new()
	_page.name = String(id)
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_body.add_child(_page)
	_page.build()
	return _page


## The page shown now.
func page() -> KitGalleryPage:
	return _page


## Runs the stage `stage_name` of the page shown (see KitGalleryPage.stages).
func run_stage(stage_name: String) -> void:
	if _page:
		await _page.stage(stage_name)
