class_name MenuHome
extends MenuPage
## The home screen: a menu column on the left and a showcase on the right,
## over the live world the showcase presents.
##   left, on a dark scrim: the neon logo; the big pink PLAY (the one
##   action); the navigation list (MenuNavTile rows): ENDLESS with its
##   record, then Arsenal, Locker, Shop, Prizes, Career and Settings, each
##   saying what waits there; TRAILER and TUTORIAL at the foot.
##   right: the showcase (MenuHero): the world PLAY opens, its name large
##   over the live world with the player's operator beside it and a pager
##   through the open worlds; the Nightmare Midway spotlight
##   (MenuFeatureStrip), a key-art card per world of the newest region; the
##   player card beside two news cards (the next level reward or the
##   closest contract, and today's featured Shop pick); a rotating tip.
## The live world behind the menu follows the showcase's world. Up and down
## run through the menu column; right crosses to the showcase.

## PLAY was pressed: open the Play page on this world.
signal play_requested(world_index: int)
## The ENDLESS row was pressed: open the Play page in Endless mode.
signal endless_requested
## The hero shows this level: the shell puts its world behind the menu.
signal world_shown(level: LevelData)

const TIPS := [
	"Right mouse aims down sights: tighter spread and more zoom.",
	"Headshots score half again. Chain kills inside 3 seconds to build the combo.",
	"Sprint, then press C to slide. Jump out of a slide to keep the speed.",
	"Between waves, spend tickets at the Loadout Station on boosts, or swap weapons for free.",
	"Zombies flank. Keep moving and use both lanes around the station.",
	"A flawless wave doubles the wave-clear bonus.",
	"The zombies hoard the arcade's tokens. Pop one to win back an Arcade Token, then spend Tokens in the shop.",
]

## Width of the menu column.
const MENU_W := 580.0
const PLAY_SIZE := Vector2(MENU_W, 112)
## Height of a news card (two stack beside the player card).
const NEWS_H := 76.0
const NEWS_ICON := 48.0
## Seconds between the glints of light across PLAY (the eye's resting place).
const GLINT_EVERY := 5.5
## The sections listed under ENDLESS, in reading order: page id, name.
const SECTIONS := [
	["arsenal", "ARSENAL"], ["locker", "LOCKER"], ["shop", "SHOP"],
	["prizes", "PRIZES"], ["career", "CAREER"], ["settings", "SETTINGS"],
]

## Page ids the shell has (cards and rows only link to pages that exist).
var known_pages: Array[String] = []
var _scrim: Control
var _logo: NeonLogo
var _hero: MenuHero
var _feature: MenuFeatureStrip
var _play: SignButton
var _nav: VBoxContainer
var _endless: MenuNavTile
var _tile: Dictionary = {}
var _rows_built := false
var _extras: HBoxContainer
var _news: VBoxContainer
var _today: Button
var _today_holder: CenterContainer
var _today_caption: Label
var _today_name: Label
var _today_price: HBoxContainer
var _tip: Label
var _tip_index := 0
var _left_items: Array[Control] = []
var _right_items: Array[Control] = []
## Seconds without input while this page has focus (attract mode).
var _idle := 0.0
var _attract: CinePlayer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim = Control.new()
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim.draw.connect(_draw_scrim)
	_scrim.resized.connect(_scrim.queue_redraw)
	add_child(_scrim)
	var root := HBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 64
	root.offset_right = -64
	root.offset_top = UiKit.GAP_M
	root.offset_bottom = -UiKit.GAP_L
	root.add_theme_constant_override("separation", UiKit.GAP_XL)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.add_child(_build_left())
	root.add_child(_build_right())
	_tip_index = randi() % TIPS.size()
	_rotate_tip()
	var timer := Timer.new()
	timer.wait_time = 7.0
	timer.autostart = true
	timer.timeout.connect(_rotate_tip)
	add_child(timer)
	var glint := Timer.new()
	glint.wait_time = GLINT_EVERY
	glint.autostart = true
	glint.timeout.connect(_glint)
	add_child(glint)
	set_process(Showreel.available() and DisplayServer.get_name() != "headless")


## Attract mode: after Showreel.attract_delay() seconds on the home page with
## no input, the trailer plays and hands focus back to PLAY when it ends.
func _process(delta: float) -> void:
	if is_instance_valid(_attract) or not is_visible_in_tree():
		_idle = 0.0
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus == null or not is_ancestor_of(focus):
		_idle = 0.0
		return
	_idle += delta
	if _idle >= Showreel.attract_delay():
		_idle = 0.0
		_attract = Showreel.play(get_tree().current_scene, func(): if is_instance_valid(_play): _play.grab_focus())


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton \
			or (event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 2.0):
		_idle = 0.0


func refresh() -> void:
	if not _rows_built:
		_rows_built = true
		_build_rows()
	_hero.refresh()
	_feature.refresh()
	_on_world_changed(_hero.world_index, null)
	_refresh_endless()
	_refresh_news()
	_refresh_today()
	_refresh_tiles()
	_wire_focus()


func first_focus() -> Control:
	return _play


## After the intro: the logo's letters drop in, the menu column deals in
## from the left and the showcase after it.
func animate_in() -> void:
	_logo.appear(0.0, 0.04)
	UiFx.stagger_in(_left_items + _nav.get_children(), 0.3, 0.04)
	UiFx.stagger_in(_right_items, 0.45, 0.06)


# --- layout -------------------------------------------------------------------------

## The logo, PLAY, the navigation list and the extras.
func _build_left() -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = MENU_W
	col.add_theme_constant_override("separation", UiKit.GAP_M)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo = NeonLogo.new()
	_logo.size_px = 70
	col.add_child(_logo)
	col.add_child(UiKit.filler())
	_play = UiKit.sign_button("PLAY", SignButton.Kind.PRIMARY, 80)
	_play.name = "PlayButton"
	_play.custom_minimum_size = PLAY_SIZE
	UiKit.tooltip(_play, "Pick your loadout and difficulty, then deploy")
	_play.pressed.connect(func(): play_requested.emit(_hero.world_index))
	col.add_child(_play)
	_nav = VBoxContainer.new()
	_nav.add_theme_constant_override("separation", 6)
	_nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_nav)
	if not GameData.endless_levels().is_empty():
		_endless = MenuNavTile.make("endless", "ENDLESS", MenuSections.icon("endless", 44.0))
		_endless.name = "EndlessTile"
		UiKit.tooltip(_endless, "Endless: survive waves without end")
		_endless.pressed.connect(func(): endless_requested.emit())
		_nav.add_child(_endless)
	col.add_child(UiKit.filler())
	_extras = HBoxContainer.new()
	_extras.add_theme_constant_override("separation", UiKit.GAP_M)
	_extras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_extras)
	_build_extras()
	_left_items = [_play]
	if _extras.get_child_count() > 0:
		_left_items.append(_extras)
	return col


## The rows for the pages the shell has (built on the first refresh, once
## the shell has said which pages exist).
func _build_rows() -> void:
	for entry in SECTIONS:
		var id: String = entry[0]
		if id not in known_pages:
			continue
		var tile := MenuNavTile.make(id, entry[1], MenuSections.icon(id, 40.0))
		tile.pressed.connect(func(): open_page.emit(StringName(id)))
		_nav.add_child(tile)
		_tile[id] = tile


## TRAILER and TUTORIAL, small, at the foot of the menu column, when the
## game has them.
func _build_extras() -> void:
	if Showreel.available():
		var trailer := UiKit.sign_button("TRAILER", SignButton.Kind.SECONDARY, 24)
		trailer.icon = KitTex.tex(&"icon_film")
		trailer.add_theme_constant_override("icon_max_width", 28)
		UiKit.tooltip(trailer, "Watch the trailer")
		trailer.pressed.connect(func(): Showreel.play(get_tree().current_scene, func(): trailer.grab_focus()))
		_extras.add_child(trailer)
	if Onboarding.has_tutorial():
		var tutorial := UiKit.sign_button("TUTORIAL", SignButton.Kind.NEUTRAL, 24)
		tutorial.icon = KitTex.tex(&"icon_tutorial")
		tutorial.add_theme_constant_override("icon_max_width", 28)
		tutorial.pressed.connect(Onboarding.start_tutorial)
		_extras.add_child(tutorial)


## The hero, the Nightmare Midway, the player card with the news and the tip.
func _build_right() -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", UiKit.GAP_M)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero = MenuHero.new()
	_hero.new_from_sort = MenuFeatureStrip.FROM_SORT
	_hero.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hero.world_changed.connect(_on_world_changed)
	col.add_child(_hero)
	_feature = MenuFeatureStrip.new()
	_feature.picked.connect(_on_feature_picked)
	_feature.item_rect_changed.connect(_scrim.queue_redraw)
	col.add_child(_feature)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", UiKit.GAP_M)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bottom)
	var card := PlayerCard.build(true)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(card)
	_news = VBoxContainer.new()
	_news.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_news.add_theme_constant_override("separation", UiKit.GAP_S)
	_news.alignment = BoxContainer.ALIGNMENT_CENTER
	_news.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_news)
	_today = _build_today()
	_news.add_child(_today)
	var ticker := UiKit.card_panel(10)
	col.add_child(ticker)
	_tip = UiKit.label("", UiKit.SIZE_SMALL, UiKit.CREAM)
	_tip.clip_text = true
	_tip.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ticker.add_child(_tip)
	_right_items = [_hero, _feature, bottom, ticker]
	return col


## Right from PLAY reaches the pager, from the navigation rows the Midway,
## from the foot's buttons the news; the pager, the Midway cards and the
## news run top to bottom; left from the showcase returns to PLAY.
func _wire_focus() -> void:
	var arrows := _hero.pager_buttons()
	var cards := _feature.cards()
	_play.focus_neighbor_right = _play.get_path_to(arrows[1])
	for arrow in arrows:
		arrow.focus_neighbor_left = arrow.get_path_to(_play) if arrow == arrows[0] else NodePath()
		if not cards.is_empty():
			arrow.focus_neighbor_bottom = arrow.get_path_to(cards[0])
	for c in cards:
		c.focus_neighbor_top = c.get_path_to(arrows[1])
	if not cards.is_empty():
		cards[0].focus_neighbor_left = cards[0].get_path_to(_play)
	# Right from the navigation rows reaches the Midway; from the foot's
	# buttons, the news beside them.
	var news: Array[Control] = []
	for c in _news.get_children():
		if c is Button and (c as Button).visible:
			news.append(c)
	var row_target: Control = cards[0] if not cards.is_empty() else (news[0] if not news.is_empty() else null)
	# The menu column is the screen's left edge: left from it stays put.
	_play.focus_neighbor_left = NodePath(".")
	for row in _nav.get_children():
		if row is MenuNavTile:
			row.focus_neighbor_left = NodePath(".")
			if row_target:
				row.focus_neighbor_right = row.get_path_to(row_target)
	if news.is_empty():
		return
	for b in _extras.get_children():
		if b is Control:
			b.focus_neighbor_right = b.get_path_to(news[-1]) if b == _extras.get_child(-1) else NodePath()
	# The news is the right edge; the Midway sits above it.
	for n in news:
		n.focus_neighbor_right = NodePath(".")
	for c in cards:
		c.focus_neighbor_bottom = c.get_path_to(news[0])
	var above: Control = cards[0] if not cards.is_empty() else arrows[1]
	news[0].focus_neighbor_top = news[0].get_path_to(above)


## Today's featured Shop pick: its picture, the discount, name and price.
func _build_today() -> Button:
	var b := _card_button("shop")
	b.name = "TodaysPick"
	var row := b.get_child(0) as HBoxContainer
	_today_holder = CenterContainer.new()
	_today_holder.custom_minimum_size = Vector2(NEWS_ICON + 8, NEWS_ICON + 8)
	_today_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_today_holder)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", -6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_today_caption = UiKit.label("", UiKit.SIZE_SMALL, Wallet.COLOR, true)
	_today_caption.clip_text = true
	_today_caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_today_caption)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", UiKit.GAP_M)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(line)
	_today_name = UiKit.sign_label("", 24)
	_today_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_today_name.clip_text = true
	_today_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(_today_name)
	_today_price = HBoxContainer.new()
	_today_price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_today_price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_today_price)
	return b


# --- content ------------------------------------------------------------------------

## The hero moved to another world: the live world behind follows it and
## the Midway card of that world lights.
func _on_world_changed(_index: int, _level: LevelData) -> void:
	var world := GameData.worlds()[_hero.world_index] if _hero.world_index >= 0 else null
	_feature.light(_hero.world_index)
	if world and not world.levels.is_empty():
		world_shown.emit(world.levels[0])


## A Midway card: an open world goes up in the hero; a locked one opens the
## Play page on it (its lock and what opens it are shown there).
func _on_feature_picked(index: int, open: bool) -> void:
	if open:
		_hero.show_world(index)
	else:
		play_requested.emit(index)


## The ENDLESS row's line: NEW MODE and the pitch until the first run, then
## the best wave and score.
func _refresh_endless() -> void:
	if _endless == null:
		return
	_endless.set_flag("NEW MODE" if MenuPlay.endless_is_new() else "", UiKit.PINK)
	var best := EndlessRecords.best_wave()
	if best > 0:
		_endless.set_note("Best wave %d  ·  %s" % [best, ScorePanel._fmt(EndlessRecords.best_score())], true)
	else:
		_endless.set_note("Waves without end")


## "Best wave 3 / 8", "Cleared  ·  best 48,210" or "Not played yet  ·  7 waves".
static func goal_progress(level: LevelData) -> String:
	if level == null:
		return ""
	var waves := level.wave_set.waves.size() if level.wave_set else 0
	if Profile.is_level_completed(level.id):
		return "Cleared  ·  best %s" % ScorePanel._fmt(Profile.best_score(level.id))
	if Profile.best_wave(level.id) > 0:
		return "Best wave %d / %d" % [mini(Profile.best_wave(level.id), waves), waves]
	return "Not played yet  ·  %d waves" % waves


## The news: the next level's reward (or, at the top level, the contract
## closest to done) above today's Shop pick.
func _refresh_news() -> void:
	for c in _news.get_children():
		if c != _today:
			_news.remove_child(c)
			c.queue_free()
	if "career" in known_pages:
		var goal := _career_card()
		if goal:
			_news.add_child(goal)
			_news.move_child(goal, 0)


func _career_card() -> Button:
	if Progression.level() < Progression.MAX_LEVEL:
		var next := Progression.level() + 1
		var reward := Progression.reward_text(next)
		if reward == "":
			reward = "+%d %s" % [Progression.level_sparks(next), Wallet.CURRENCY]
		var card := _news_card(null, "LEVEL %d  ·  %s XP TO GO" % [next, Wallet.format(Progression.xp_to_next())], reward, UiKit.AMBER, "career")
		card.find_child("Icon", true, false).add_child(_pinned_badge(next))
		return card
	var best: Dictionary = {}
	for entry: Dictionary in ContractBoard.active():
		if not ContractBoard.is_done(entry) and (best.is_empty() or ContractBoard.fraction(entry) > ContractBoard.fraction(best)):
			best = entry
	if best.is_empty():
		return null
	return _news_card(&"icon_check", "CONTRACT  ·  %d / %d" % [ContractBoard.progress(best), ContractBoard.goal(best)], ContractBoard.describe(best), UiKit.CYAN, "career")


## Today's featured pick: the first one with a picture ready (a baked
## thumbnail from the Shop or a drawn icon), else the first one.
func _refresh_today() -> void:
	var picks := ShopCatalog.featured() if "shop" in known_pages else ([] as Array[CosmeticItem])
	_today.visible = not picks.is_empty()
	if picks.is_empty():
		return
	var pool := _today_pool(picks)
	var pick: CosmeticItem = pool[0]
	var art: Control = null
	for it in pool:
		art = _pick_art(it)
		if art:
			pick = it
			break
	for c in _today_holder.get_children():
		_today_holder.remove_child(c)
		c.queue_free()
	if art == null:
		art = UiKit.icon(&"icon_spark", NEWS_ICON)
	_today_holder.add_child(art)
	_today_caption.text = "TODAY'S PICK  ·  %d%% OFF" % roundi(ShopCatalog.discount(pick) * 100.0)
	_today_name.text = pick.display_name.to_upper()
	_today.tooltip_text = pick.display_name
	for c in _today_price.get_children():
		_today_price.remove_child(c)
		c.queue_free()
	if not Cosmetics.is_for_sale(pick):
		_today_price.add_child(UiKit.chip("OWNED", UiKit.GREEN, UiKit.SIZE_SMALL, false))
	else:
		var price := ShopCatalog.price(pick)
		_today_price.add_child(UiKit.price_tag(price, UiKit.SIZE_SMALL, Wallet.can_afford(price)))


## The picks worth showing first: the ones the player can buy now, else the
## ones still for sale (cheapest first), else all of them.
static func _today_pool(picks: Array[CosmeticItem]) -> Array[CosmeticItem]:
	var sale := picks.filter(func(it: CosmeticItem) -> bool: return Cosmetics.is_for_sale(it))
	var now := sale.filter(func(it: CosmeticItem) -> bool: return Wallet.can_afford(ShopCatalog.price(it)))
	var out: Array[CosmeticItem] = []
	if not now.is_empty():
		out.assign(now)
	elif not sale.is_empty():
		out.assign(sale)
		out.sort_custom(func(a: CosmeticItem, b: CosmeticItem) -> bool: return ShopCatalog.price(a) < ShopCatalog.price(b))
	else:
		out.assign(picks)
	return out


## A picture of `it` that costs nothing to show, or null.
func _pick_art(it: CosmeticItem) -> Control:
	var thumb := CosmeticThumbs.cached(it, GameData.weapon(ShopCatalog.buy_context(it)))
	if thumb:
		var rect := TextureRect.new()
		rect.texture = thumb
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.custom_minimum_size = Vector2(NEWS_ICON + 8, NEWS_ICON + 8)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return rect
	if it.slot in [&"weapon_cell", &"kill_effect", &"tracer"]:
		var icon := CosmeticIcon.new(it)
		icon.custom_minimum_size = Vector2(NEWS_ICON + 8, NEWS_ICON + 8)
		return icon
	return null


## What waits in each section: a line and, for what is new, a count badge.
func _refresh_tiles() -> void:
	if _tile.has("arsenal"):
		var open := GameData.weapons().filter(func(w): return GameData.is_weapon_unlocked(w)).size()
		var arsenal := _tile["arsenal"] as MenuNavTile
		# A weapon waiting for its Ascension star is the Arsenal's news.
		var ready := Mastery.ready_count()
		arsenal.set_note("%d ready to ascend" % ready if ready > 0 else "%d / %d weapons" % [open, GameData.weapons().size()], ready > 0)
		arsenal.set_flag(str(ready) if ready > 0 else "", StarRow.gold())
	if _tile.has("locker"):
		var fresh := Cosmetics.new_count()
		_set_tile("locker", "%d new to try on" % fresh if fresh > 0 else "Looks & operators", fresh)
	if _tile.has("shop"):
		var fresh_shop := ShopCatalog.new_count()
		_set_tile("shop", "%d new items" % fresh_shop if fresh_shop > 0 else "Daily deals", fresh_shop)
	if _tile.has("prizes"):
		var n := PrizePrints.capsules()
		_set_tile("prizes", "%d capsule%s to open" % [n, "" if n == 1 else "s"] if n > 0 else "Your prize prints", n)
	if _tile.has("career"):
		(_tile["career"] as MenuNavTile).set_note("Level %d  ·  contracts" % Progression.level())
	if _tile.has("settings"):
		(_tile["settings"] as MenuNavTile).set_note("Controls · video · audio")


func _set_tile(id: String, note: String, count: int) -> void:
	var tile := _tile[id] as MenuNavTile
	tile.set_note(note, count > 0)
	tile.set_badge(count)


func _pinned_badge(level: int) -> LevelBadge:
	var badge := UiKit.level_badge(NEWS_ICON + 4.0)
	badge.set_level(level)
	return badge


## A card-styled button that opens `page_id`, with an empty row (its first
## child) to fill. Grows a little on hover and focus.
func _card_button(page_id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, NEWS_H)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("normal", KitTex.box(&"card"))
	b.add_theme_stylebox_override("hover", KitTex.box(&"card_hover"))
	b.add_theme_stylebox_override("pressed", KitTex.box(&"card_hover"))
	b.add_theme_stylebox_override("focus", KitTex.box(&"focus_ring"))
	b.mouse_entered.connect(func():
		UiSound.hover()
		UiFx.hover(b, true, 1.02))
	b.mouse_exited.connect(func(): if not b.has_focus(): UiFx.hover(b, false))
	b.focus_entered.connect(func(): UiFx.hover(b, true, 1.02))
	b.focus_exited.connect(func(): UiFx.hover(b, false))
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.pressed.connect(func():
		UiSound.click()
		UiFx.squash(b, b.scale.x)
		open_page.emit(StringName(page_id)))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12
	row.offset_right = -14
	row.offset_top = 4
	row.offset_bottom = -4
	row.add_theme_constant_override("separation", UiKit.GAP_M)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	return b


## A news card that opens a page: an icon, a caption in `accent` and a line
## of text (cut to one line; in full in the tooltip).
func _news_card(icon_name: Variant, caption: String, text: String, accent: Color, page_id: String) -> Button:
	var b := _card_button(page_id)
	b.tooltip_text = text
	var row := b.get_child(0) as HBoxContainer
	var holder := CenterContainer.new()
	holder.name = "Icon"
	holder.custom_minimum_size = Vector2(NEWS_ICON + 8, NEWS_ICON + 8)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(holder)
	if icon_name != null:
		holder.add_child(UiKit.icon(icon_name, NEWS_ICON))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", -6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var head := UiKit.label(caption, UiKit.SIZE_SMALL, accent, true)
	head.clip_text = true
	head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(head)
	var line := UiKit.label(text, 22, UiKit.CREAM)
	line.clip_text = true
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(line)
	return b


## The scrims that keep text readable over the live world: a dark column
## behind the menu that fades out towards the showcase, and a shade rising
## from the foot behind the showcase's name, the Midway and the news.
func _draw_scrim() -> void:
	var w := _scrim.size.x
	var h := _scrim.size.y
	var ink := Color(UiKit.INK, 0.86)
	var clear := Color(UiKit.INK, 0.0)
	var edge := 64.0 + MENU_W + UiKit.GAP_L
	_scrim.draw_rect(Rect2(0, 0, edge, h), ink)
	_scrim.draw_polygon(PackedVector2Array([Vector2(edge, 0), Vector2(edge + 260.0, 0), Vector2(edge + 260.0, h), Vector2(edge, h)]),
		PackedColorArray([ink, clear, clear, ink]))
	var top := _feature.get_global_rect().position.y - _scrim.get_global_rect().position.y if _feature.is_inside_tree() else h * 0.6
	var foot := Color(UiKit.INK, 0.8)
	var rise := top - 300.0
	_scrim.draw_polygon(PackedVector2Array([Vector2(edge, rise), Vector2(w, rise), Vector2(w, top), Vector2(edge, top)]),
		PackedColorArray([clear, clear, foot, foot]))
	_scrim.draw_rect(Rect2(edge, top, w - edge, h - top), foot)


## A band of light crosses PLAY now and then while the home screen is up.
func _glint() -> void:
	if not is_visible_in_tree() or _play.shine >= 0.0:
		return
	var tw := _play.create_tween()
	tw.tween_property(_play, "shine", 1.0, 0.5).from(0.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): _play.shine = -1.0)


func _rotate_tip() -> void:
	_tip_index = (_tip_index + 1) % TIPS.size()
	_tip.text = "TIP  ·  " + TIPS[_tip_index]
	if is_visible_in_tree():
		UiFx.fade_in(_tip, 0.4)
