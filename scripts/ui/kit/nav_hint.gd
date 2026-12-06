class_name NavHint
extends CenterContainer
## A keycap that says which key does a menu move, in the device in use:
## ESC / B for back, Q / LB and E / RB for the sections of the top bar,
## ESC / START to resume from pause. It swaps between the keyboard's and
## the pad's glyph as the player switches (the shell calls device_changed()
## when GamepadInput.in_use flips).
##
##   head.add_child(NavHint.make(NavHint.BACK))

enum Move { BACK, PREV, NEXT, PAUSE }

const BACK := Move.BACK
const PREV := Move.PREV
const NEXT := Move.NEXT
const PAUSE := Move.PAUSE
## [keyboard, pad] glyph text per move.
const GLYPHS := {Move.BACK: ["ESC", "B"], Move.PREV: ["Q", "LB"], Move.NEXT: ["E", "RB"], Move.PAUSE: ["ESC", "START"]}
const GROUP := &"nav_hints"

var move := Move.BACK
var glyph_size := 40.0


static func make(which: Move, px := 40.0) -> NavHint:
	var h := NavHint.new()
	h.move = which
	h.glyph_size = px
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_to_group(GROUP)
	h.refresh()
	return h


## Every hint in the tree shows the glyph of the device now in use.
static func device_changed() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		tree.call_group(GROUP, &"refresh")


## Shows the glyph of the device in use.
func refresh() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var text: String = GLYPHS[move][1 if GamepadInput.in_use else 0]
	var cap := UiKit.key_glyph(text, glyph_size)
	cap.modulate = Color(1, 1, 1, 0.9)
	add_child(cap)
