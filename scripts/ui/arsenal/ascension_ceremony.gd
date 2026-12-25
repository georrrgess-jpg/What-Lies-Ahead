class_name AscensionCeremony
extends Control
## The Ascension ceremony (docs/ASCENSION.md), played in the Arsenal over the
## weapon on its pedestal, about seven seconds:
##   - the house lights go down and two spotlights swing onto the weapon,
##     under a drum roll;
##   - the weapon's ten mastery pips are counted up a scale;
##   - they rush together and are forged into a star, which bursts into rays
##     and confetti while the weapon turns on its pedestal;
##   - the star takes its place in the weapon's star row;
##   - a marquee lights up with the star's billing, and cards deal out what
##     the star brought (Tokens, Star Power, whatever the star unlocks) and
##     that everything was kept.
## Any key, button or click during the show skips to the last frame; DONE
## (or WEAR IT, which also puts the star's reward on) closes it. Under
## Reduce motion there is no show: the last frame fades in with one chord.
##
##   var c := AscensionCeremony.play(host, weapon, star, preview, Mastery.last_rewards)
##   await c.settled      # the last frame is up and its buttons work
##   await c.finished     # closed
##
## It only draws: Mastery.ascend() has already added and saved the star.

## The last frame is up and its buttons work.
signal settled
## The ceremony has closed.
signal finished

## Above the page and its toasts, under dialogs.
const LAYER := 85
## How dark the house goes around the pool of light.
const DIM := 0.965
## The pool of light on the weapon: its clear radius and where it is fully
## dark, as shares of the showroom's shorter side, and how much wider than tall.
const POOL_CLEAR := 0.34
const POOL_DARK := 0.62
const POOL_STRETCH := 1.3
## The two spotlights: how bright a beam is at its lamp, and how many cones
## are drawn inside one another to soften its edges.
const BEAM_LIGHT := 0.3
const BEAM_LAYERS := 5
## The light when the star is struck: the turning rays behind it (0-1) and
## the white flash over everything.
const RAYS := 0.42
const FLASH := 0.4
const METER_WIDTH := 720.0
const METER_HEIGHT := 30.0
const ROW_STAR := 72.0
## The forged star, tip to tip, before it rises into the row, and how far
## under the pips it is struck (clear of the weapon's name above them).
const BIG_STAR := 160.0
const FORGE_DROP := 48.0
const CARD_SIZE := Vector2(206, 150)
## The show's cues, in seconds from the start.
const T_COUNT := 0.55
const COUNT_STEP := 0.13
const T_FORGE := 2.0
const FORGE_TIME := 0.75
const T_STAR := 2.75
const T_LAND := 4.2
const LAND_TIME := 0.5
const T_MARQUEE := 4.95
const T_CARDS := 5.5
const CARD_STEP := 0.14
## Height of the art on a reward card.
const ART_SIZE := 52.0
## Seconds before a key or click can skip the show.
const SKIP_AFTER := 0.3

var _weapon: WeaponData
var _star := 1
var _preview: ArsenalPreview
var _rewards: Array[CosmeticItem] = []
var _seq: Tween
var _settled := false
var _closing := false
var _counted := false
var _time := 0.0
## 0-1 values the show animates; the drawing reads them.
var _dim_in := 0.0
var _beam := 0.0
var _fly := 0.0
var _star_grow := 0.0
var _star_land := 0.0
var _flash := 0.0
## Pips counted so far, and the flash (0-1) on the newest one.
var _counted_pips := 0
var _pip_flash := 0.0
var _shade: Control
var _fx: RevealFx
## The glow behind the new star: a child of the star row, so it sits where
## the layout puts the star.
var _halo: Control
var _stage: Control
var _top: VBoxContainer
var _caption: Label
var _name: Label
var _slot: Control
var _meter: TierMeter
var _row: StarRow
var _bottom: VBoxContainer
var _marquee: MarqueeSign
var _cards: HBoxContainer
var _buttons: HBoxContainer
var _done: SignButton
var _wear: SignButton
var _hint: Label
var _spot_tex: GradientTexture2D


## Plays the ceremony for star `star` of `weapon` over `preview` (the
## Arsenal's showroom, or null), with `rewards` on its cards.
static func play(host: Node, weapon: WeaponData, star: int, preview: ArsenalPreview, rewards: Array[CosmeticItem]) -> AscensionCeremony:
	var c := AscensionCeremony.new()
	c._weapon = weapon
	c._star = star
	c._preview = preview
	c._rewards = rewards.duplicate()
	c._build()
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	layer.add_child(c)
	host.add_child(layer)
	return c


## True once the last frame is up.
func is_settled() -> bool:
	return _settled


## The button that closes the last frame (for the probes).
func done_button() -> SignButton:
	return _done


# --- building -----------------------------------------------------------------------

## Builds the layers, back to front: the house lights, the confetti, the
## text and cards, then the stage the pips and the star are drawn on.
func _build() -> void:
	UiKit.apply(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_shade = _layer_control()
	_shade.draw.connect(_draw_shade)
	_fx = RevealFx.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.color = StarRow.gold()
	_fx.golden = 1.0
	add_child(_fx)
	_build_top()
	_build_bottom()
	_stage = _layer_control()
	_stage.draw.connect(_draw_stage)
	resized.connect(_place)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([Color(UiKit.INK, 0.0), Color(UiKit.INK, 0.0), Color(UiKit.INK, 1.0)])
	_spot_tex = GradientTexture2D.new()
	_spot_tex.gradient = grad
	_spot_tex.fill = GradientTexture2D.FILL_RADIAL
	_spot_tex.fill_from = Vector2(0.5, 0.5)
	_spot_tex.fill_to = Vector2(1.0, 0.5)
	_spot_tex.width = 256
	_spot_tex.height = 256


## A full-screen control that only draws.
func _layer_control() -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


## Top of the screen: what is happening, the weapon's name, and the place
## where the ten pips become the star row.
func _build_top() -> void:
	_top = VBoxContainer.new()
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top.offset_top = 34.0
	_top.add_theme_constant_override("separation", 0)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top)
	_caption = UiKit.sign_label("ASCENSION  ·  STAR %s" % Mastery.star_number(_star), UiKit.SIZE_LABEL, StarRow.gold())
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top.add_child(_caption)
	_name = UiKit.sign_label(_weapon.display_name.to_upper(), 64, UiKit.CREAM)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top.add_child(_name)
	_slot = Control.new()
	_slot.custom_minimum_size = Vector2(METER_WIDTH, ROW_STAR + 24.0)
	_slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(_slot)
	_meter = TierMeter.make(Mastery.max_rank(), METER_HEIGHT)
	_meter.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	_meter.offset_top = -METER_HEIGHT * 0.5
	_meter.offset_bottom = METER_HEIGHT * 0.5
	_meter.set_ascension(_star - 1)
	_meter.set_ranks(0, Mastery.max_rank(), 0.0)
	_slot.add_child(_meter)
	_row = StarRow.make(ROW_STAR)
	_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_row.set_stars(_star - 1)
	_row.modulate.a = 0.0
	_slot.add_child(_row)
	_halo = Control.new()
	_halo.show_behind_parent = true
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo.draw.connect(_draw_halo)
	_row.add_child(_halo)


## Bottom of the screen: the billing, what the star brought, the buttons.
func _build_bottom() -> void:
	_bottom = VBoxContainer.new()
	_bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom.offset_bottom = -30.0
	_bottom.add_theme_constant_override("separation", UiKit.GAP_M)
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bottom)
	_marquee = UiKit.marquee(Mastery.billing(_star).to_upper(), 50)
	_marquee.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_marquee.modulate.a = 0.0
	_bottom.add_child(_marquee)
	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", UiKit.GAP_M)
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_child(_cards)
	_cards.add_child(_card(UiKit.spark_icon(ART_SIZE), "+%s" % Wallet.format(Wallet.rules.star_sparks_for(_star)), Wallet.CURRENCY_SHORT.to_upper(), Wallet.COLOR))
	var power := Mastery.star_power_percent(_star)
	if power > 0:
		var one := StarRow.make(ART_SIZE, 1)
		one.set_stars(1)
		_cards.add_child(_card(one, "+%d%%" % power, "STAR POWER", StarRow.gold()))
	for it in _rewards:
		_cards.add_child(_card(RewardArt.new(it, false, Vector2(ART_SIZE * 2.0, ART_SIZE)), it.display_name.to_upper(), it.slot_label().to_upper(), CosmeticItem.rarity_color(it.rarity)))
	_cards.add_child(_card(ProgToasts.check_icon(ART_SIZE - 4.0, UiKit.GREEN), "ALL KEPT", "NOTHING LOST", UiKit.GREEN))
	for card: Control in _cards.get_children():
		card.modulate.a = 0.0
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", UiKit.GAP_L)
	_buttons.modulate.a = 0.0
	_bottom.add_child(_buttons)
	var wearable := _wearable()
	if wearable:
		_wear = UiKit.sign_button("WEAR IT", SignButton.Kind.SECONDARY)
		_wear.name = "WearIt"
		_wear.custom_minimum_size.x = 260
		_wear.tooltip_text = "Put on %s and close" % wearable.display_name
		_wear.pressed.connect(_wear_and_close.bind(wearable))
		_buttons.add_child(_wear)
	_done = UiKit.sign_button("DONE", SignButton.Kind.GOLD)
	_done.name = "Done"
	_done.custom_minimum_size.x = 260
	_done.pressed.connect(close)
	_buttons.add_child(_done)
	_hint = UiKit.label("Press any key to skip", UiKit.SIZE_SMALL, UiKit.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_bottom = -34.0
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)


## A reward card: art, a big line and a caption under it.
func _card(art: Control, title: String, caption: String, color: Color) -> Control:
	var card := UiKit.neon_panel(color)
	card.custom_minimum_size = CARD_SIZE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", UiKit.GAP_XS)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(col)
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(art)
	var head := UiKit.sign_label(title, 30, Color.WHITE)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.custom_minimum_size.x = CARD_SIZE.x - 44.0
	head.clip_text = true
	head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_fit(head, title, CARD_SIZE.x - 44.0)
	col.add_child(head)
	var foot := UiKit.label(caption, 20, color, true)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.custom_minimum_size.x = CARD_SIZE.x - 44.0
	foot.clip_text = true
	foot.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(foot)
	return card


## Shrinks `label`'s font (never under 20) until `text` fits `room`.
static func _fit(label: Label, text: String, room: float) -> void:
	var font := UiKit.display_font()
	var font_size := label.get_theme_font_size(&"font_size")
	while font_size > 20 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 2
	label.add_theme_font_size_override(&"font_size", font_size)


## The first of the star's rewards that can be put on from here.
func _wearable() -> CosmeticItem:
	for it in _rewards:
		if not it.is_weapon_slot() or it.fits_weapon(_weapon.id):
			return it
	return null


# --- the show -----------------------------------------------------------------------

func _ready() -> void:
	KitDialog.open_count += 1
	_counted = true
	_place()
	if _preview:
		_preview.set_hint_shown(false)
	# The layers are drawn from where the layout puts the star row.
	_row.item_rect_changed.connect(_redraw)
	resized.connect(_redraw)
	if Settings.reduce_motion():
		_show_result(true)
		return
	_dim_in = 0.0
	_seq = create_tween()
	_seq.set_parallel(true)
	_seq.tween_property(self, "_dim_in", 1.0, 0.25)
	_seq.tween_property(self, "_beam", 1.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_top.modulate.a = 0.0
	_seq.tween_property(_top, "modulate:a", 1.0, 0.3).set_delay(0.15)
	_cue(0.0, func(): Sfx.play(&"prog_ascend_roll", -4.0))
	for i in Mastery.max_rank():
		_cue(T_COUNT + i * COUNT_STEP, _count_pip.bind(i))
	_cue(T_FORGE, _start_forge)
	_seq.tween_property(self, "_fly", 1.0, FORGE_TIME).set_delay(T_FORGE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_cue(T_STAR, _strike_star)
	_seq.tween_property(self, "_star_grow", 1.0, 0.45).set_delay(T_STAR).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_seq.tween_property(self, "_flash", 0.0, 0.5).set_delay(T_STAR).from(1.0)
	_seq.tween_property(_row, "modulate:a", 1.0, 0.3).set_delay(T_LAND - 0.35)
	_seq.tween_property(self, "_star_land", 1.0, LAND_TIME).set_delay(T_LAND).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_cue(T_LAND + LAND_TIME, _land_star)
	_cue(T_MARQUEE, _light_marquee)
	var count := _cards.get_child_count()
	for i in count:
		_cue(T_CARDS + i * CARD_STEP, _deal_card.bind(i))
	_cue(T_CARDS + count * CARD_STEP + 0.25, _show_result.bind(false))


## Calls `what` `at` seconds into the show.
func _cue(at: float, what: Callable) -> void:
	_seq.tween_callback(what).set_delay(at)


func _process(delta: float) -> void:
	_time += delta
	_pip_flash = maxf(0.0, _pip_flash - delta * 5.0)
	_halo.queue_redraw()
	if not _settled:
		_shade.queue_redraw()
		_stage.queue_redraw()


## Pip `i` is counted: it lights, flashes and rings one note higher than the last.
func _count_pip(i: int) -> void:
	_counted_pips = i + 1
	_pip_flash = 1.0
	_meter.set_ranks(i + 1, Mastery.max_rank(), 0.0)
	Sfx.play(&"prog_ascend_pip", -6.0, pow(2.0, i / 12.0))
	_fx.sparkle(_pip_centre(i), 2, ProgStyle.rank_color(i + 1), 24.0)


## The pips leave the meter and rush together.
func _start_forge() -> void:
	_meter.set_ranks(0, Mastery.max_rank(), 0.0)
	_counted_pips = 0
	Sfx.play(&"prog_ascend_forge", -3.0)


## The star is struck: light, confetti, and the weapon takes its turn.
func _strike_star() -> void:
	_meter.modulate.a = 0.0
	_fx.centre = _forge_point()
	_fx.rays = RAYS
	create_tween().tween_property(_fx, "rays", RAYS * 0.5, 1.2)
	_fx.burst(3, _forge_point(), StarRow.gold())
	Sfx.play(&"prog_ascend_star", -1.0)
	if _preview:
		_preview.stage_turn(1.0, 1.9)
		_preview.set_ring_color(StarRow.gold())


## The star takes its place in the row.
func _land_star() -> void:
	_row.set_stars(_star)
	_row.pop(_star - 1)
	_fx.sparkle(_slot_point(), 10, StarRow.gold(), 70.0)
	Sfx.play(&"prog_ascend_card", -4.0, 1.2)


## The marquee with the star's billing comes on.
func _light_marquee() -> void:
	_marquee.modulate.a = 1.0
	UiFx.pop_in(_marquee)
	_marquee.flash()
	_name.add_theme_color_override(&"font_color", StarRow.gold())
	Sfx.play(&"prog_ascend_marquee", -2.0)
	create_tween().tween_property(_fx, "rays", 0.0, 0.7)


## Deals reward card `i` onto the table.
func _deal_card(i: int) -> void:
	var card := _cards.get_child(i) as Control
	card.modulate.a = 1.0
	UiFx.pop_in(card)
	Sfx.play(&"prog_ascend_card", -8.0, 1.0 + 0.06 * i)


## The last frame: everything in its place, the buttons live. `calm` (Reduce
## motion) fades it in with one chord in place of the show.
func _show_result(calm: bool) -> void:
	if _settled:
		return
	_settled = true
	if _seq and _seq.is_valid():
		_seq.kill()
	_dim_in = 1.0
	_beam = 1.0
	_fly = 1.0
	_star_grow = 1.0
	_star_land = 1.0
	_flash = 0.0
	_counted_pips = 0
	_top.modulate.a = 1.0
	_meter.modulate.a = 0.0
	_row.modulate.a = 1.0
	_row.set_stars(_star)
	_name.add_theme_color_override(&"font_color", StarRow.gold())
	_marquee.modulate.a = 1.0
	_marquee.scale = Vector2.ONE
	for card: Control in _cards.get_children():
		card.modulate.a = 1.0
		card.scale = Vector2.ONE
	_buttons.modulate.a = 1.0
	_hint.modulate.a = 0.0
	_fx.rays = 0.0
	if _preview:
		_preview.set_ring_color(StarRow.gold())
	if calm:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
		Sfx.play(&"prog_ascend_final", -2.0)
		set_process(false)
	_redraw()
	_done.grab_focus.call_deferred()
	if _wear:
		_trap(_wear, _done)
		_trap(_done, _wear)
	else:
		_trap(_done, _done)
	settled.emit()


## Jumps to the last frame (any key, button or click during the show).
func skip() -> void:
	if _settled:
		return
	_fx.clear()
	_fx.golden = 1.0
	_show_result(false)


## Closes the ceremony (DONE, Esc, the pad's B once it has settled).
func close() -> void:
	if _closing:
		return
	_closing = true
	_release()
	UiSound.confirm()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	tw.tween_callback(func():
		finished.emit()
		get_parent().queue_free())


## WEAR IT: puts the star's reward on, then closes.
func _wear_and_close(it: CosmeticItem) -> void:
	var ctx := _weapon.id if it.is_weapon_slot() else &""
	if Cosmetics.equip(it.slot, it, ctx):
		UiSound.equip()
		UiKit.toast("Now wearing %s." % it.display_name, StarRow.gold())
	close()


func _exit_tree() -> void:
	_release()


## The page behind gets its shortcuts back.
func _release() -> void:
	if _preview and is_instance_valid(_preview):
		_preview.restore_ring()
		_preview.set_hint_shown(true)
	if _counted:
		_counted = false
		KitDialog.open_count -= 1
	set_process_input(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if KitDialog.open_count > 1:
		return
	var pad := event as InputEventJoypadButton
	var key := event as InputEventKey
	var click := event as InputEventMouseButton
	if not _settled:
		# Not the press that confirmed the dialog: the show has to have begun.
		if _time >= SKIP_AFTER and ((pad and pad.pressed) or (key and key.pressed and not key.echo) or (click and click.pressed)):
			get_viewport().set_input_as_handled()
			skip()
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause") or (pad and pad.pressed and pad.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		close()
	elif pad and pad.pressed and pad.button_index == JOY_BUTTON_A:
		var focused := get_viewport().gui_get_focus_owner() as BaseButton
		if focused and is_ancestor_of(focused):
			get_viewport().set_input_as_handled()
			focused.pressed.emit()


## Focus cannot leave the ceremony's buttons.
func _trap(b: Control, other: Control) -> void:
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		b.set_focus_neighbor(side, b.get_path_to(other))
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		b.set_focus_neighbor(side, b.get_path_to(b))
	b.focus_next = b.get_path_to(other)
	b.focus_previous = b.get_path_to(other)


# --- where things are ---------------------------------------------------------------

## Puts the light and the layers where the layout has put the weapon.
func _place() -> void:
	_fx.centre = _forge_point()
	_shade.queue_redraw()
	_stage.queue_redraw()


## Where the weapon stands, in this control's space (the middle of the
## screen without a showroom).
func _pedestal() -> Vector2:
	if _preview and _preview.is_visible_in_tree():
		return _preview.get_global_rect().get_center() - global_position
	return size * 0.5


## What the pool of light is measured in: the showroom's height, or less in
## a narrow showroom so the pool stays inside it and the panels beside it go
## dark (the window's shorter side without a showroom).
func _pool() -> float:
	if _preview and _preview.is_visible_in_tree():
		return minf(_preview.size.x / POOL_STRETCH, _preview.size.y)
	return minf(size.x, size.y) * 0.6


## The middle of the place where the pips become the star.
func _forge_point() -> Vector2:
	return _meter_point() + Vector2(0.0, FORGE_DROP)


## The middle of the row of pips.
func _meter_point() -> Vector2:
	return _slot.get_global_rect().get_center() - global_position


## Where the new star sits in the row.
func _slot_point() -> Vector2:
	return _row.global_position - global_position + _row.star_center(_star - 1)


## The middle of pip `i` (0-9) in the row of pips.
func _pip_centre(i: int) -> Vector2:
	var count := Mastery.max_rank()
	var gap := METER_HEIGHT * TierMeter.GAP_SHARE
	var w := (METER_WIDTH - gap * (count - 1)) / count
	return _meter_point() + Vector2(-METER_WIDTH * 0.5 + i * (w + gap) + w * 0.5, 0.0)


# --- drawing ------------------------------------------------------------------------

## The house lights: everything dark but a pool of light on the weapon, and
## the two spotlights that make it.
func _draw_shade() -> void:
	var at := _pedestal()
	var pool := _pool()
	# A radial texture, clear in the middle, drawn big enough to cover the window.
	var side := maxf(size.x, size.y) * 2.6
	_spot_tex.gradient.set_offset(1, pool * POOL_CLEAR / (side * 0.5))
	_spot_tex.gradient.set_offset(2, pool * POOL_DARK / (side * 0.5))
	var rect := Vector2(side * POOL_STRETCH, side)
	_shade.draw_texture_rect(_spot_tex, Rect2(at - rect * 0.5, rect), false, Color(1, 1, 1, DIM * _dim_in))
	var sway := sin(_time * 0.7) * 0.012 if not _settled else 0.0
	for dir: float in [-1.0, 1.0]:
		var lamp := Vector2(size.x * 0.5 + dir * size.x * 0.44, -60.0)
		# The beam swings in from the side and settles on the weapon.
		var aim := at + Vector2(dir * ((1.0 - _beam) * 0.5 + sway) * size.x, (1.0 - _beam) * 200.0)
		var across := (aim - lamp).orthogonal().normalized() * pool * POOL_CLEAR
		# Cones inside one another: bright down the middle, soft at the edges.
		for k in BEAM_LAYERS:
			var half := across * (1.0 - float(k) / BEAM_LAYERS)
			var cone := PackedVector2Array([lamp, aim + half, aim - half])
			var lit := Color(1.0, 0.93, 0.72, BEAM_LIGHT / BEAM_LAYERS * _dim_in)
			_shade.draw_polygon(cone, PackedColorArray([lit, Color(lit, 0.0), Color(lit, 0.0)]))


## Draws every layer again (the layout moved, or the show jumped to its end).
func _redraw() -> void:
	_shade.queue_redraw()
	_stage.queue_redraw()
	_halo.queue_redraw()


## A soft glow behind the new star once it sits in the row.
func _draw_halo() -> void:
	if _star_land < 1.0:
		return
	var at := _row.star_center(_star - 1)
	var breath := 0.75 + 0.25 * sin(_time * 2.2) if is_processing() else 0.8
	for k in 5:
		_halo.draw_circle(at, ROW_STAR * (0.58 + 0.2 * k), Color(StarRow.gold(), (0.11 - 0.018 * k) * breath))


## The counted pips, the pips rushing together, the forged star and the flash.
func _draw_stage() -> void:
	var forge := _forge_point()
	var count := Mastery.max_rank()
	if _counted_pips > 0 and _pip_flash > 0.0:
		var at := _pip_centre(_counted_pips - 1)
		_stage.draw_circle(at, METER_HEIGHT * (0.9 + 0.8 * (1.0 - _pip_flash)), Color(1, 1, 1, 0.55 * _pip_flash))
	if _fly > 0.0 and _star_grow <= 0.0:
		for i in count:
			var from := _pip_centre(i)
			var at := from.lerp(forge, _fly)
			var col := ProgStyle.rank_color(i + 1)
			var length := lerpf(METER_WIDTH / count * 0.8, METER_HEIGHT, _fly)
			_stage.draw_line(from.lerp(forge, maxf(0.0, _fly - 0.25)), at, Color(col, 0.35), METER_HEIGHT * 0.5, true)
			_stage.draw_line(at - Vector2(length * 0.5, 0.0), at + Vector2(length * 0.5, 0.0), col.lightened(0.2), METER_HEIGHT, true)
		_stage.draw_circle(forge, 20.0 + 70.0 * _fly * _fly, Color(1.0, 0.95, 0.75, 0.5 * _fly))
	if _star_grow > 0.0 and _star_land < 1.0:
		var landed := _star_land
		var at := forge.lerp(_slot_point(), landed)
		var radius := lerpf(BIG_STAR * 0.5 * _star_grow, ROW_STAR * 0.5, landed)
		var pulse := 1.0 + 0.03 * sin(_time * 5.0) * (1.0 - landed)
		_stage.draw_circle(at, radius * 1.5, Color(StarRow.gold(), 0.16 * (1.0 - landed)))
		StarRow.draw_star(_stage, at, radius * pulse)
	if _flash > 0.0:
		_stage.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, FLASH * _flash))
