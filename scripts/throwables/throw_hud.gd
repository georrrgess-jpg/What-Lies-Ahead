extends Control
## In-run HUD of the throwable slot (registered by data/ui/hud_throwables.tres):
## a small card over the level badge (above the health bar) with the equipped
## throwable's colour badge and name, one pip per charge (lit while it is
## carried) and the key that throws it. A throw pulses the card; an empty slot
## dims it; at the open station (under its board) it steps aside, and comes
## back with the refilled pips as the player walks off.

const CARD_SIZE := Vector2(260, 58)
## Above the level badge of the progression HUD (its row spans -192 to -128,
## over the health bar at -118 to -48), so neither covers the other.
const BOTTOM := -204.0
const LEFT := 50.0

var _ctrl: ThrowController
var _card: PanelContainer
var _badge: Control
var _name: Label
var _key: Label
var _pips: HBoxContainer
var _pulse := 0.0
var _shown := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card = PanelContainer.new()
	_card.name = "ThrowCard"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.set_meta(&"hud_block", true)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.05, 0.16, 0.72)
	box.border_color = Color(1, 1, 1, 0.16)
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	box.content_margin_left = 10
	box.content_margin_right = 14
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	_card.add_theme_stylebox_override("panel", box)
	add_child(_card)
	_card.anchor_left = 0.0
	_card.anchor_right = 0.0
	_card.anchor_top = 1.0
	_card.anchor_bottom = 1.0
	_card.offset_left = LEFT
	_card.offset_bottom = BOTTOM
	_card.offset_top = BOTTOM - CARD_SIZE.y
	_card.offset_right = LEFT + CARD_SIZE.x
	_card.pivot_offset = CARD_SIZE * 0.5
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(row)
	_badge = Control.new()
	_badge.custom_minimum_size = Vector2(40, 40)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.draw.connect(_draw_badge)
	row.add_child(_badge)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_name = UiKit.label("", 19, Color.WHITE, true)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_name)
	_pips = HBoxContainer.new()
	_pips.add_theme_constant_override("separation", 6)
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_pips)
	_key = UiKit.label("", 16, UiKit.CYAN, true)
	_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_key)
	visible = false


func bind(_director: RunDirector, player: Player) -> void:
	_ctrl = player.get_node_or_null("ThrowController") as ThrowController
	if _ctrl == null or _ctrl.data == null:
		return
	visible = true
	_ctrl.charges_changed.connect(_on_charges)
	_ctrl.thrown.connect(func(_t: ThrowableData): _pulse = 1.0)
	_key.text = "[%s]" % _key_name()
	_on_charges(_ctrl.charges, _ctrl.max_charges())


func _key_name() -> String:
	if GamepadInput.in_use:
		return "LB"
	return Loadout.key_hint(ThrowController.ACTION)


func _on_charges(charges: int, maximum: int) -> void:
	_name.text = _ctrl.data.display_name.to_upper()
	if _pips.get_child_count() != maximum:
		for c in _pips.get_children():
			c.queue_free()
		for i in maximum:
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(30, 10)
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_pips.add_child(pip)
	var accent := _ctrl.data.tracer_color
	for i in maximum:
		var pip := _pips.get_child(i) as ColorRect
		pip.color = accent if i < charges else Color(1, 1, 1, 0.16)
	if _shown >= 0 and charges > _shown:
		_pulse = 1.0
	_shown = charges
	_card.modulate = Color.WHITE if charges > 0 else Color(1, 1, 1, 0.55)
	_badge.queue_redraw()


func _process(delta: float) -> void:
	# The station's board covers this corner in a break, and nothing is thrown
	# there: the card steps aside until the player walks off (the refill
	# shows as a notice).
	var away := _ctrl != null and _ctrl.at_station()
	modulate.a = move_toward(modulate.a, 0.0 if away else 1.0, delta * 6.0)
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta * 4.0)
		_card.scale = Vector2.ONE * (1.0 + 0.08 * _pulse)


## The badge: a disc in the throwable's colour with its initial, like a token.
func _draw_badge() -> void:
	if _ctrl == null or _ctrl.data == null:
		return
	var c := _badge.size * 0.5
	var r := minf(c.x, c.y)
	var accent := _ctrl.data.tracer_color
	_badge.draw_circle(c, r, accent.darkened(0.45))
	_badge.draw_circle(c, r - 3.0, accent)
	_badge.draw_arc(c, r - 7.0, 0.0, TAU, 32, Color(1, 1, 1, 0.5), 2.0)
	var font := UiKit.display_font()
	var letter := _ctrl.data.display_name.substr(0, 1)
	var fs := 22
	var w := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	_badge.draw_string(font, c - Vector2(w.x * 0.5, -fs * 0.35), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.08, 0.05, 0.16))
