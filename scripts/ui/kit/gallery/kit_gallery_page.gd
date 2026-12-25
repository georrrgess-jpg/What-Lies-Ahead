class_name KitGalleryPage
extends Control
## One page of the kit gallery (KitGallery). A page fills its rectangle
## (1824 x 924 on the 1920 x 1080 canvas) in build(), with every component it
## covers at rest and in each of its states; things that happen (a toast, a
## tip, a dialog) are stages, listed by stages() and run by stage(), so the
## resting page is still when the layout probe measures it.
##
##   extends KitGalleryPage
##   func build() -> void:
##       var cols := columns([560, 560, 0])           # 0: takes the room left
##       cols[0].add_child(UiKit.section("BUTTONS"))
##       sample(cols[0], "primary", UiKit.sign_button("DEPLOY"))
##   func stages() -> PackedStringArray:
##       return ["toasts"]
##   func stage(stage_name: String) -> void:
##       UiKit.notify("SAVED")
##
## Register the page with one line in KitGallery.PAGES.

## Key art used as stand-in pictures (art/keyart/<name>.jpg).
const PICTURES := ["neon_skyline", "prize_pier", "candy_works", "lava_lagoon", "ghost_train", "sky_harbor", "royal_faire", "midnight_mall"]


## Fills the page. Called once, when the page is in the tree.
func build() -> void:
	pass


## The names of the page's stages (demonstrations run on demand).
func stages() -> PackedStringArray:
	return PackedStringArray()


## Runs one stage. May await; the batch stills wait for it, then capture.
func stage(_stage_name: String) -> void:
	pass


## Lays the page out in columns `widths` wide (0: the column takes the room
## that is left) and returns them.
func columns(widths: Array, gap := UiKit.GAP_XL) -> Array[VBoxContainer]:
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", gap)
	add_child(row)
	var out: Array[VBoxContainer] = []
	for entry in widths:
		var width := float(entry)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", UiKit.GAP_M)
		if width > 0.0:
			col.custom_minimum_size.x = width
		else:
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		out.append(col)
	return out


## A horizontal row in `parent` for samples side by side; returns it.
func row_in(parent: Control, gap := UiKit.GAP_M) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row


## Adds `control` to `parent` under a small caption that names the state or
## the call it shows. The control keeps its own width unless `fill` is true.
## Returns the control.
func sample(parent: Control, caption: String, control: Control, fill := false) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", UiKit.GAP_XS)
	var label := UiKit.label(caption, UiKit.SIZE_SMALL, UiKit.MUTED)
	label.clip_text = true
	box.add_child(label)
	if not fill:
		control.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(control)
	parent.add_child(box)
	return control


## A note: small, muted, plain, wrapping inside its column.
func note(text: String) -> Label:
	var l := UiKit.body(text, 0.0, UiKit.SIZE_SMALL, UiKit.MUTED)
	l.add_theme_constant_override("line_spacing", -6)
	return l


## A stand-in picture (key art `index` of PICTURES) that fills its rectangle.
func picture(index: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://art/keyart/%s.jpg" % PICTURES[index % PICTURES.size()])
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
