class_name KitEmpty
extends VBoxContainer
## The empty state: what a list, a grid or a panel shows when it has nothing
## to show, so no page is ever a blank rectangle. A glyph in a dashed ring,
## what is missing in sign lettering, a line that says how to change that,
## and optionally the button that does it.
##
##   grid_area.add_child(UiKit.empty_state(&"icon_search", "NOTHING MATCHES", "Try another filter or clear the search."))
##   list.add_child(UiKit.empty_state(&"icon_box", "NO PRINTS YET", "Open a capsule to pull your first Print.", "OPEN CAPSULES", _go_capsules))
##
## It centres itself in the room it is given (it expands both ways) and its
## texts wrap inside it, so it fits a narrow side panel as well as a wide
## grid. The button is teal: an empty state never competes with the page's
## pink action.

const RING := 112.0
const TITLE_FONT := 34
## The widest the line under the title gets (a comfortable line to read).
const TEXT_WIDTH := 520.0
## Dashes of the ring, and how much of each step is drawn.
const DASHES := 22
const DASH_FILL := 0.56

## The action button (null when the state has none).
var action: SignButton

var _icon: StringName
var _title: Label
var _text: Label
## Holds the line: a plain Control, so the line's width never forces the
## container wider.
var _text_box: Control


static func make(icon_name: StringName, title: String, text := "", action_text := "", on_action := Callable()) -> KitEmpty:
	var e := KitEmpty.new()
	e._build(icon_name, title, text, action_text, on_action)
	return e


func _build(icon_name: StringName, title: String, text: String, action_text: String, on_action: Callable) -> void:
	_icon = icon_name
	alignment = BoxContainer.ALIGNMENT_CENTER
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", UiKit.GAP_S)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring := Control.new()
	ring.custom_minimum_size = Vector2(RING, RING)
	ring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(_draw_ring.bind(ring))
	add_child(ring)
	add_child(UiKit.spacer(UiKit.GAP_XS))
	_title = UiKit.sign_label(title, TITLE_FONT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_text_box = Control.new()
	_text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_box.visible = text != ""
	_text_box.resized.connect(_fit_text)
	add_child(_text_box)
	_text = UiKit.body(text, 0.0, 22, UiKit.MUTED)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.add_theme_constant_override("line_spacing", -6)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_box.add_child(_text)
	if action_text != "":
		add_child(UiKit.spacer(UiKit.GAP_S))
		action = UiKit.sign_button(action_text, SignButton.Kind.SECONDARY, 28)
		action.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if on_action.is_valid():
			action.pressed.connect(on_action)
		add_child(action)


## Changes what the state says (a filter changed, a search has no match).
func set_text(title: String, text := "") -> void:
	_title.text = title
	_text.text = text
	_text_box.visible = text != ""
	_fit_text()


## Wraps the line inside the room there is (TEXT_WIDTH at most), centres it
## and gives its holder the height it then takes.
func _fit_text() -> void:
	var width := minf(TEXT_WIDTH, _text_box.size.x)
	if width <= 0.0:
		return
	_text.position = Vector2(roundf((_text_box.size.x - width) * 0.5), 0.0)
	_text.size = Vector2(width, 0.0)
	_text_box.custom_minimum_size.y = _text.get_minimum_size().y


func _draw_ring(ring: Control) -> void:
	var centre := ring.size * 0.5
	var r := RING * 0.5 - 3.0
	ring.draw_circle(centre, r - 7.0, Color(UiKit.INK, 0.55))
	for i in DASHES:
		var from := TAU * i / DASHES
		ring.draw_arc(centre, r, from, from + TAU / DASHES * DASH_FILL, 6, Color("6b5ab0"), 4.0, true)
	var glyph := KitTex.tex(_icon)
	if glyph:
		var side := RING * 0.46
		ring.draw_texture_rect(glyph, Rect2(centre - Vector2(side, side) * 0.5, Vector2(side, side)), false, Color("b9add9"))
