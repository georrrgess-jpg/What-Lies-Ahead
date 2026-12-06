class_name HeaderBand
extends Control
## The dark band behind a page's header row: ink fading out to the right so
## the BACK sign and the title read over any backdrop, with a hairline in the
## section's accent along its foot. Drawn once; it takes no input.

var accent := UiKit.CYAN


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var ink := Color(UiKit.INK, 0.72)
	var clear := Color(UiKit.INK, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w * 0.7, 0), Vector2(w * 0.7, h), Vector2(0, h)]),
		PackedColorArray([ink, clear, clear, ink]))
	var a := Color(accent, 0.7)
	var none := Color(accent, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, h - 2.0), Vector2(w * 0.6, h - 2.0), Vector2(w * 0.6, h), Vector2(0, h)]),
		PackedColorArray([a, none, none, a]))
