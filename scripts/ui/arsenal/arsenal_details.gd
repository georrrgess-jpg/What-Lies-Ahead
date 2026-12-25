class_name ArsenalDetails
extends KitPanel
## The Arsenal's right panel: the selected weapon's name and firing tags,
## what it does, six stats, its mastery and the button that equips it. Only
## the description scrolls (inside its own box) when it is longer than the
## room left; the name, stats, mastery and button always show.
##
## The button says what pressing it does: EQUIP PRIMARY / EQUIP SECONDARY,
## or, disabled, EQUIPPED or LOCKED · what unlocks it (the full requirement
## is also written above it); a locked weapon with a token price instead
## offers BUY · <price> TOKENS.
##
## Ascension (docs/ASCENSION.md): a weapon that holds stars shows them beside
## its chip with its billing (the chip then names the firing kind alone), a
## gold STAR POWER pill and its two damage tiles in gold; the mastery track
## shows the lap's rank. When the lap is mastered and a star is left to earn,
## the track says READY TO ASCEND and a gold ASCEND button takes the place of
## the ten full pips, above EQUIP, with a line that says nothing is lost.

signal equip_pressed
signal ascend_pressed

const NAME_SIZE := 52
const NAME_MIN_SIZE := 38
const BUTTON_SIZE := 34
const BUTTON_MIN_SIZE := 22
const ASCEND_SIZE := 30
## Height of EQUIP, and of ASCEND and EQUIP when both show.
const EQUIP_HEIGHT := 76.0
const PAIR_HEIGHT := 60.0
## Height of the stars under the chip.
const STAR_SIZE := 26.0
## What the ASCEND line promises: said here and in the confirm dialog.
const KEPT_LINE := "Free. Your rank 10, every reward and all XP are kept."
## Tags shown as pills under the chip (the first tag is on the chip).
const MAX_PILLS := 4

var _scroll: ScrollContainer
var _body: VBoxContainer
var _name: Label
var _chip: KitChip
var _pills: HFlowContainer
var _about: Label
var _stats: GridContainer
var _stat_values: Array[Label] = []
var _stat_captions: Array[Label] = []
var _rank: Label
var _tier: Label
var _pips: TierMeter
var _note: Label
var _equip: SignButton
var _star_line: HBoxContainer
var _stars: StarRow
var _star_caption: Label
var _ascend_note: Label
var _ascend: SignButton
## The gap over the action block (closed when ASCEND shows, to leave the
## description its room).
var _action_gap: Control
var _fade: Tween


func _init() -> void:
	kind = Kind.SIGNBOARD
	_style()
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", UiKit.GAP_S)
	add_child(_body)
	_build_head()
	_build_stats()
	_build_mastery()
	_body.add_child(_build_action())


func _build_head() -> void:
	_name = UiKit.sign_label("", NAME_SIZE)
	_name.name = "WeaponName"
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.add_theme_constant_override("line_spacing", -10)
	_name.resized.connect(_fit_name)
	_body.add_child(_name)
	# The chip, then the stars and billing: one row where they fit, two where not.
	var tag_line := HFlowContainer.new()
	tag_line.name = "TagLine"
	tag_line.alignment = FlowContainer.ALIGNMENT_CENTER
	tag_line.add_theme_constant_override("h_separation", UiKit.GAP_M)
	tag_line.add_theme_constant_override("v_separation", UiKit.GAP_XS)
	_body.add_child(tag_line)
	_chip = UiKit.chip("", UiKit.CYAN, 24)
	_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag_line.add_child(_chip)
	_star_line = HBoxContainer.new()
	_star_line.name = "StarLine"
	_star_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_star_line.add_theme_constant_override("separation", UiKit.GAP_S)
	tag_line.add_child(_star_line)
	_stars = StarRow.make(STAR_SIZE)
	_stars.name = "Stars"
	_stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_star_line.add_child(_stars)
	_star_caption = UiKit.label("", UiKit.SIZE_SMALL, StarRow.gold(), true)
	_star_caption.name = "StarCaption"
	_star_caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_star_line.add_child(_star_caption)
	_scroll = UiKit.scroll()
	_scroll.name = "AboutScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = false
	_body.add_child(_scroll)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", UiKit.GAP_S)
	_scroll.add_child(text)
	_pills = HFlowContainer.new()
	_pills.alignment = FlowContainer.ALIGNMENT_CENTER
	_pills.add_theme_constant_override("h_separation", UiKit.GAP_S)
	_pills.add_theme_constant_override("v_separation", UiKit.GAP_XS)
	text.add_child(_pills)
	_about = UiKit.body("", 0.0, 22, UiKit.CREAM)
	_about.name = "About"
	_about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_about.add_theme_constant_override("line_spacing", -4)
	text.add_child(_about)


func _build_stats() -> void:
	_stats = GridContainer.new()
	_stats.add_theme_constant_override("h_separation", UiKit.GAP_S)
	_stats.add_theme_constant_override("v_separation", UiKit.GAP_XS)
	_body.add_child(_stats)
	for entry in ArsenalStats.STATS:
		var tile := UiKit.card_panel()
		tile.set_padding(14, 4)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stats.add_child(tile)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UiKit.GAP_S)
		tile.add_child(row)
		var caption := UiKit.label(entry[0], 24, UiKit.CREAM, true)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(caption)
		_stat_captions.append(caption)
		var value := UiKit.label("", 24, Color.WHITE)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)
		_stat_values.append(value)


func _build_mastery() -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UiKit.GAP_S)
	_body.add_child(head)
	_rank = UiKit.label("", 26, UiKit.AMBER, true)
	_rank.name = "MasteryRank"
	head.add_child(_rank)
	_tier = UiKit.label("", UiKit.SIZE_SMALL, UiKit.MUTED)
	_tier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tier.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tier.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_tier.clip_text = true
	head.add_child(_tier)
	_pips = TierMeter.make()
	_pips.name = "MasteryPips"
	_body.add_child(_pips)


## The requirement line (locked weapons) and the button: the coach mark's anchor.
func _build_action() -> Control:
	var action := VBoxContainer.new()
	action.name = "CoachAnchor"
	action.add_theme_constant_override("separation", UiKit.GAP_XS)
	_action_gap = UiKit.spacer(UiKit.GAP_XS)
	action.add_child(_action_gap)
	_note = UiKit.body("", 0.0, UiKit.SIZE_SMALL, UiKit.AMBER)
	_note.name = "UnlockNote"
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action.add_child(_note)
	_ascend_note = UiKit.body("", 0.0, UiKit.SIZE_SMALL, UiKit.CREAM)
	_ascend_note.name = "AscendNote"
	_ascend_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action.add_child(_ascend_note)
	_ascend = UiKit.sign_button("ASCEND", SignButton.Kind.GOLD, ASCEND_SIZE)
	_ascend.name = "AscendButton"
	_ascend.custom_minimum_size.y = PAIR_HEIGHT
	_ascend.clip_text = true
	_ascend.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_ascend.pressed.connect(func(): ascend_pressed.emit())
	_ascend.resized.connect(_fit_button.bind(_ascend, ASCEND_SIZE))
	action.add_child(_ascend)
	_equip = UiKit.sign_button("EQUIP", SignButton.Kind.PRIMARY, BUTTON_SIZE)
	_equip.name = "EquipButton"
	_equip.custom_minimum_size.y = EQUIP_HEIGHT
	_equip.clip_text = true
	_equip.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_equip.pressed.connect(func(): equip_pressed.emit())
	_equip.resized.connect(_fit_button.bind(_equip, BUTTON_SIZE))
	action.add_child(_equip)
	return action


## Fills the panel for `w`; `changed` is true when it is a different weapon
## than before (the text fades across and scrolls back to the top).
func show_weapon(w: WeaponData, changed: bool) -> void:
	_name.text = w.display_name.to_upper()
	_fit_name()
	_chip.set_color(w.tracer_color.lerp(Color.WHITE, 0.25))
	_fill_pills(ArsenalStats.tags(w), w)
	_about.text = w.role
	# The rank every screen shows: the lap's (the same as the rank until the first star).
	_rank.text = "MASTERY  %d / %d" % [Mastery.lap_rank(w.id), w.max_rank()]
	# A throwable has no mastery track.
	for node: Control in [_rank, _tier]:
		node.visible = not w is ThrowableData
	_pips.set_weapon(w.id)
	refresh_action(w)
	if changed:
		_scroll.scroll_vertical = 0
		_fade_in()


## The button's state for `w` (also after equipping).
func refresh_action(w: WeaponData) -> void:
	var unlocked := GameData.is_weapon_unlocked(w)
	_note.visible = not unlocked
	_note.text = "Unlock: %s" % ArsenalStats.unlock_text(w) if not unlocked else ""
	var for_sale := not unlocked and w.token_price > 0
	var equipped := ThrowableCatalog.in_loadout(w)
	if for_sale and w is ThrowableData:
		_note.text = "Sold for %s %s" % [Wallet.format(w.token_price), Wallet.CURRENCY]
		_equip.text = "BUY  ·  %s %s" % [Wallet.format(w.token_price), Wallet.CURRENCY_SHORT.to_upper()]
	elif for_sale:
		_note.text += "\nor buy it now for %s %s" % [Wallet.format(w.token_price), Wallet.CURRENCY]
		_equip.text = "BUY  ·  %s %s" % [Wallet.format(w.token_price), Wallet.CURRENCY_SHORT.to_upper()]
	elif not unlocked:
		_equip.text = "LOCKED  ·  %s" % ArsenalStats.short_unlock(w).to_upper()
	elif equipped:
		_equip.text = "EQUIPPED"
	elif w is ThrowableData:
		_equip.text = "EQUIP THROWABLE"
	else:
		_equip.text = "EQUIP %s" % String(Loadout.SLOT_NAMES[Loadout.slot_for(w)]).to_upper()
	_equip.disabled = (not unlocked and not for_sale) or equipped
	_equip.focus_mode = Control.FOCUS_NONE if _equip.disabled else Control.FOCUS_ALL
	if for_sale:
		_equip.tooltip_text = "Buy it now (F, pad Y): %s" % _note.text
	else:
		_equip.tooltip_text = _note.text if not unlocked else "Equip it (F, pad Y)"
	_fit_button(_equip, BUTTON_SIZE)
	_refresh_ascension(w)


## The stars, the Star Power figures, what the mastery track says and the
## ASCEND button for `w` (also after a star was added).
func _refresh_ascension(w: WeaponData) -> void:
	var tracked := not w is ThrowableData
	var held := Mastery.stars(w.id) if tracked else 0
	var ready := tracked and Mastery.can_ascend(w.id)
	var great := tracked and Mastery.is_all_time_great(w.id)
	_chip.set_text(_chip_text(w, held))
	# A first star that is only ready is said by the mastery track and the button.
	_star_line.visible = held > 0
	_stars.set_stars(held, great, ready)
	var power := Mastery.star_power_percent(held)
	_star_caption.text = (Mastery.ALL_TIME_GREAT if great else Mastery.billing(held)).to_upper()
	_star_line.tooltip_text = "Star Power: +%d%% damage with this weapon." % power if power > 0 else ""
	for i in ArsenalStats.STATS.size():
		_stat_captions[i].text = ArsenalStats.caption(w, i)
		_stat_values[i].text = ArsenalStats.stat(w, ArsenalStats.STATS[i][1])
		var boosted := ArsenalStats.star_boosted(w, i)
		_stat_values[i].add_theme_color_override(&"font_color", StarRow.gold() if boosted else Color.WHITE)
	if ready:
		_tier.text = "READY TO ASCEND"
	elif great:
		_tier.text = Mastery.ALL_TIME_GREAT.to_upper()
	else:
		_tier.text = Mastery.rank_label(Mastery.lap_rank(w.id))
	_tier.tooltip_text = _tier.text
	_tier.add_theme_color_override(&"font_color", StarRow.gold() if ready or great else UiKit.MUTED)
	# The ten full pips make way for the button that turns them into a star.
	_pips.visible = tracked and not ready
	_ascend.visible = ready
	_ascend_note.visible = ready
	_action_gap.visible = not ready
	_equip.custom_minimum_size.y = PAIR_HEIGHT if ready else EQUIP_HEIGHT
	if ready:
		_ascend.text = "ASCEND  ·  STAR %s" % Mastery.star_number(held + 1)
		_ascend.tooltip_text = "Ascend it (G, pad X): %s" % KEPT_LINE
		_ascend_note.text = KEPT_LINE
		_fit_button(_ascend, ASCEND_SIZE)


## The chip under the name: the firing kind and the name of the rank. A
## weapon that holds stars shows the kind alone: its billing stands beside it.
func _chip_text(w: WeaponData, held: int) -> String:
	var tags := ArsenalStats.tags(w)
	var kind := tags[0] if not tags.is_empty() else w.category.to_upper()
	if w is ThrowableData or held > 0:
		return kind
	return "%s  ·  %s" % [kind, UiKit.rank_name(Mastery.lap_rank(w.id), w.max_rank())]


## The description's font size (ArsenalLayout.about_size).
func set_about_size(font_size: int) -> void:
	_about.add_theme_font_size_override(&"font_size", font_size)


## Two columns of stats when the panel is short, one when it is tall.
func set_stat_columns(columns: int) -> void:
	_stats.columns = columns


func equip_button() -> SignButton:
	return _equip


## The gold ASCEND button (hidden unless the weapon can be ascended).
func ascend_button() -> SignButton:
	return _ascend


func _fill_pills(tags: Array[String], w: WeaponData) -> void:
	for c in _pills.get_children():
		_pills.remove_child(c)
		c.queue_free()
	var power := 0 if w is ThrowableData else Mastery.star_power_percent(Mastery.stars(w.id))
	_pills.visible = tags.size() > 1 or power > 0
	if power > 0:
		var pill := UiKit.chip("STAR POWER +%d%%" % power, StarRow.gold().lerp(UiKit.INK, 0.45), 18, false)
		pill.tooltip_text = "Each Ascension star adds damage with this weapon (the two damage figures include it)."
		pill.mouse_filter = Control.MOUSE_FILTER_PASS
		_pills.add_child(pill)
	for i in range(1, mini(tags.size(), MAX_PILLS + 1)):
		_pills.add_child(UiKit.chip(tags[i], w.tracer_color.lerp(UiKit.INK, 0.72), 18, false))


## The name in the largest size that fits one line, down to NAME_MIN_SIZE;
## below that it wraps (the label grows taller).
func _fit_name() -> void:
	var room := _name.size.x - 12.0
	if room <= 0.0:
		return
	var font := UiKit.display_font()
	var font_size := NAME_SIZE
	while font_size > NAME_MIN_SIZE and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 2
	if _name.get_theme_font_size(&"font_size") != font_size:
		_name.add_theme_font_size_override(&"font_size", font_size)


## `button`'s label in the largest size from `largest` down to BUTTON_MIN_SIZE that fits.
func _fit_button(button: SignButton, largest: int) -> void:
	var room := button.size.x - 60.0
	if room <= 0.0:
		return
	var font := UiKit.display_font()
	var font_size := largest
	while font_size > BUTTON_MIN_SIZE and font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 2
	if button.get_theme_font_size(&"font_size") != font_size:
		button.add_theme_font_size_override(&"font_size", font_size)


## A quick fade of the panel when the weapon changes (instant with reduced motion).
func _fade_in() -> void:
	if _fade and _fade.is_valid():
		_fade.kill()
	_body.modulate.a = 1.0
	if Settings.reduce_motion() or not is_visible_in_tree():
		return
	_body.modulate.a = 0.35
	_fade = create_tween()
	_fade.tween_property(_body, "modulate:a", 1.0, 0.16)
