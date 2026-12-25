class_name RarityFrame
extends Control
## The rarity art of a cosmetic card, drawn behind its picture so a Legendary
## reads as precious from across the room and a Common as plain: a backdrop
## gradient and soft glow in the rarity colour, the rarity's motif
## (art/shaders/ui_rarity_frame.gdshader), the card's edge in the rarity
## colour (stronger on hover and focus), an aura around Epic and above, and a
## rarity gem with tier pips over the bottom right of the picture (a Mastery
## item shows its rank instead of pips; its tooltip names the rarity and what
## it means).
##
##   var frame := RarityFrame.attach(card)      # once, on an ItemCard
##   frame.show_rarity(item)                     # null hides it
##   frame.art_rect = picture_rect              # where the picture sits, in the card
##
## Only Epic and above move, and nothing moves with Reduce motion on. One
## material per rarity is shared by every card, so a tray of 20+ cards costs
## one shader; what differs per card (hover, the picture's height) rides in
## the drawn rect's vertex colour.

const SHADER := "res://art/shaders/ui_rarity_frame.gdshader"
## How far the aura reaches outside the card (the shader's AURA).
const AURA := 14.0
## The frame sits this far inside the card's painted shape, so the card's own
## selected outline still shows around it.
const INSET := 3.0
## Pips per rarity (Common 1 to Legendary 4, Mythic 5; Mastery shows its rank).
const PIPS := [1, 2, 3, 4, 0, 5]

static var _materials := {}

var rarity := -1
## Hover / focus emphasis, 0-1 (tweened).
var hover := 0.0:
	set(v):
		hover = v
		queue_redraw()
		_aura.queue_redraw()
## The picture's rect in the card's coordinates: the glow centres on it and
## the gem sits in its bottom corner.
var art_rect := Rect2():
	set(v):
		if v == art_rect:
			return
		art_rect = v
		queue_redraw()
		_place_gem()
## The gem goes at the bottom left of the picture instead of the bottom right.
var gem_left := false:
	set(v):
		gem_left = v
		_place_gem()
var _item: CosmeticItem
var _aura: Control
var _gem: RarityGem
var _hover_tween: Tween
var _mouse_in := false


## Puts a frame on `card`: behind everything it holds, with the aura behind
## the card itself, and wires hover and focus.
static func attach(card: Control) -> RarityFrame:
	var frame := RarityFrame.new()
	card.add_child(frame)
	card.move_child(frame, 0)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(INSET))
	var aura := Control.new()
	aura.show_behind_parent = true
	aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aura.draw.connect(frame._draw_aura)
	card.add_child(aura)
	frame._aura = aura
	# The gem goes above the picture.
	card.add_child(frame._gem)
	card.mouse_entered.connect(frame._on_mouse.bind(card, true))
	card.mouse_exited.connect(frame._on_mouse.bind(card, false))
	card.focus_entered.connect(frame._set_hover.bind(card))
	card.focus_exited.connect(frame._set_hover.bind(card))
	return frame


## The shared material of rarity `r`.
static func material_for(r: int) -> ShaderMaterial:
	if not _materials.has(r):
		var m := ShaderMaterial.new()
		m.shader = load(SHADER)
		m.set_shader_parameter("rarity", r)
		m.set_shader_parameter("tint", CosmeticItem.rarity_color(r))
		_materials[r] = m
		sync_motion()
	return _materials[r]


## Stops or starts every frame's motion to follow the Reduce motion setting.
## Common and Rare never move.
static func sync_motion() -> void:
	var still := Settings.reduce_motion()
	for r: int in _materials:
		(_materials[r] as ShaderMaterial).set_shader_parameter("motion", 0.0 if still or r < CosmeticItem.Rarity.EPIC else 1.0)


## The short pips-and-gem caption of rarity `r` ("LEGENDARY", or with the
## rarity's meaning "LEGENDARY · REACTIVE").
static func caption(r: int) -> String:
	var word := CosmeticItem.rarity_word(r)
	var rname := CosmeticItem.rarity_name(r).to_upper()
	return rname if word == "" or word == rname else "%s · %s" % [rname, word]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gem = RarityGem.new()
	visibility_changed.connect(_on_visibility)


func _ready() -> void:
	sync_motion()


## Dresses the frame for `it`'s rarity (null hides it).
func show_rarity(it: CosmeticItem) -> void:
	_item = it
	visible = it != null
	_aura.visible = visible
	_gem.visible = visible
	if it == null:
		return
	rarity = int(it.rarity)
	material = material_for(rarity)
	_aura.material = material
	_gem.show_rarity(it)
	gem_left = it.slot == &"weapon_sight" and WeaponSights.optic_name(it) != ""
	_place_gem()
	queue_redraw()
	_aura.queue_redraw()


func _draw() -> void:
	var centre := 0.4
	if art_rect.size.y > 0.0 and size.y > 0.0:
		centre = clampf((art_rect.get_center().y - position.y) / size.y, 0.15, 0.6)
	draw_rect(Rect2(Vector2.ZERO, size), Color(hover, centre, 0.0, 1.0))


func _draw_aura() -> void:
	var r := Rect2(-Vector2.ONE * AURA, _aura.size + Vector2.ONE * 2.0 * AURA)
	_aura.draw_rect(r, Color(hover, 0.0, 1.0, 1.0))


func _place_gem() -> void:
	if art_rect.size == Vector2.ZERO:
		return
	# Bottom right (weapons point that way, leaving it clear), or bottom left
	# where a sight's lens inset sits.
	var x := 2.0 if gem_left else art_rect.size.x - _gem.size.x - 2.0
	_gem.position = art_rect.position + Vector2(x, art_rect.size.y - _gem.size.y - 2.0)


func _on_mouse(card: Control, inside: bool) -> void:
	_mouse_in = inside
	_set_hover(card)


func _set_hover(card: Control) -> void:
	var want := 1.0 if _mouse_in or card.has_focus() else 0.0
	if _hover_tween:
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.tween_property(self, "hover", want, 0.15)


func _on_visibility() -> void:
	if is_visible_in_tree():
		sync_motion()


## The rarity gem with its tier pips (a Mastery item: its rank, or the
## Ascension star it takes), over a bottom corner of a card's picture; its
## tooltip names the rarity.
class RarityGem:
	extends Control

	const GEM := 20.0
	## Pip spacing.
	const STEP := 9.0
	## Room the drawn Ascension star takes before its number.
	const STAR_LEAD := 20.0
	var _rarity := 0
	var _rank := 0
	var _star := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		size = Vector2(80, GEM + 2.0)

	func show_rarity(it: CosmeticItem) -> void:
		_rarity = int(it.rarity)
		_rank = 0
		_star = 0
		if it.rarity == CosmeticItem.Rarity.MASTERY and it.requirement and it.requirement.kind == Requirement.Kind.WEAPON_RANK:
			_rank = it.requirement.amount
		elif it.rarity == CosmeticItem.Rarity.MASTERY and it.requirement and it.requirement.kind == Requirement.Kind.WEAPON_ASCENSION:
			_star = it.requirement.amount
		tooltip_text = RarityFrame.caption(_rarity)
		var pips: int = PIPS[_rarity]
		var lead := pips * STEP
		if _rank > 0:
			lead = UiKit.display_font().get_string_size("R%d" % _rank, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 12.0
		elif _star > 0:
			lead = UiKit.display_font().get_string_size(str(_star), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + STAR_LEAD + 7.0
		size.x = GEM + 6.0 + lead
		queue_redraw()

	func _draw() -> void:
		var col := CosmeticItem.rarity_color(_rarity)
		# Pips (or the rank) first, the gem at the right end.
		var c := Vector2(size.x - GEM * 0.5 - 1.0, size.y * 0.5)
		var r := GEM * 0.5
		# A cut gem: dark outline, the body in two tones, a table and a glint.
		var outline := PackedVector2Array([c + Vector2(0, -r - 1.5), c + Vector2(r + 1.5, 0), c + Vector2(0, r + 1.5), c + Vector2(-r - 1.5, 0)])
		draw_colored_polygon(outline, UiKit.INK)
		var body := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		draw_colored_polygon(body, col.darkened(0.35))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c, c + Vector2(-r, 0)]), col)
		var table := PackedVector2Array([c + Vector2(0, -r * 0.45), c + Vector2(r * 0.45, 0), c + Vector2(0, r * 0.45), c + Vector2(-r * 0.45, 0)])
		draw_colored_polygon(table, col.lerp(Color.WHITE, 0.45))
		draw_line(c + Vector2(-r * 0.55, -r * 0.2), c + Vector2(-r * 0.15, -r * 0.6), Color(1, 1, 1, 0.9), 1.5)
		if _rarity >= CosmeticItem.Rarity.LEGENDARY:
			var s := 3.5
			var at := c + Vector2(r * 0.55, -r * 0.65)
			draw_line(at - Vector2(s, 0), at + Vector2(s, 0), Color(1, 1, 1, 0.95), 1.2)
			draw_line(at - Vector2(0, s), at + Vector2(0, s), Color(1, 1, 1, 0.95), 1.2)
		var pips: int = PIPS[_rarity]
		var x := 1.0
		for i in pips:
			var pc := Vector2(x + 4.0 + i * STEP, c.y)
			draw_colored_polygon(_diamond(pc, 4.6), UiKit.INK)
			draw_colored_polygon(_diamond(pc, 3.2), col.lerp(Color.WHITE, 0.3))
		if _rank > 0:
			var font := UiKit.display_font()
			var text := "R%d" % _rank
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			var plate := Rect2(x - 1.0, c.y - 9.0, w + 10.0, 18.0)
			draw_rect(plate, UiKit.INK)
			draw_rect(plate.grow(-1.5), col.darkened(0.55))
			draw_string(font, Vector2(plate.position.x + 5.0, c.y + 6.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, col.lerp(Color.WHITE, 0.3))
		elif _star > 0:
			# The Ascension star it takes: a drawn star and its number.
			var font := UiKit.display_font()
			var text := str(_star)
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			var plate := Rect2(x - 1.0, c.y - 9.0, w + STAR_LEAD + 5.0, 18.0)
			draw_rect(plate, UiKit.INK)
			draw_rect(plate.grow(-1.5), StarRow.gold().darkened(0.62))
			StarRow.draw_star(self, Vector2(plate.position.x + 10.0, c.y), 7.5)
			draw_string(font, Vector2(plate.position.x + STAR_LEAD, c.y + 6.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, StarRow.gold().lerp(Color.WHITE, 0.3))

	static func _diamond(c: Vector2, r: float) -> PackedVector2Array:
		return PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
