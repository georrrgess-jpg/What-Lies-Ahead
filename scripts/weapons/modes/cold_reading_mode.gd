class_name ColdReadingMode
extends WeaponMode
## Cold Reading: a card pistol. Every shot deals the top card of a nine-card
## deck (ColdReadingCard, a card that flies dead straight). Six cards of
## every deck are plain; one is The Sun, one The Moon and one The Star,
## shuffled in, and the crystal ball (and the HUD) always show the sign of the
## card that is next:
##
##   The Sun   bursts in a flare (SUN_RADIUS) and leaves what it burns alight
##   The Moon  leaves the zombie it strikes, and every one near it, moonstruck
##             (ColdReadingMoonstruck: they stand and sway)
##   The Star  flies through STAR_PIERCE zombies and hits far harder
##
## A reload is a reshuffle: the three fated cards come back in a new order,
## so reloading early throws a bad deal away. A deck dealt from a short
## reserve keeps its fated cards and loses plain ones. What the fated cards
## do when they land is in scripts/weapons/cold_reading_fates.gd.
##
## The ball, the eye, the deck in its window and the hands are drawn by
## scripts/weapons/views/cold_reading_view.gd, which reads next_sign().

## The Arsenal's word for it.
const TRAIT := "FATED CARDS"
## The signs of the cards.
const PLAIN := 0
const SUN := 1
const MOON := 2
const STAR := 3
## The Sun: the flare's damage at its heart, how far it reaches, what is left
## of it at the rim, and the burn it leaves (damage a second, seconds).
const SUN_DAMAGE := 80.0
const SUN_RADIUS := 2.8
const SUN_EDGE := 0.6
const SUN_BURN_DPS := 14.0
const SUN_BURN_TIME := 3.0
## The Moon: how far from the card it reaches, how long a zombie stays
## moonstruck, how long after the start it cannot be struck again, and the
## share of its speed a heavy keeps (heavies are only slowed, bosses unaffected).
const MOON_RADIUS := 3.0
const MOON_TIME := 2.5
const MOON_IMMUNE := 6.0
const MOON_HEAVY_SLOW := 0.5
## The Star: its damage, its headshot multiplier and how many zombies it passes through.
const STAR_DAMAGE := 144.0
const STAR_HEAD := 2.5
const STAR_PIERCE := 3
## The colour of each sign (plain, Sun, Moon, Star).
const COLORS: Array[Color] = [Color(0.72, 0.52, 1.0), Color(1.0, 0.78, 0.25), Color(0.66, 0.8, 1.0), Color(1.0, 1.0, 1.0)]
## The fortune card shader's symbol for each sign.
const SYMBOLS: Array[int] = [0, 2, 1, 0]
## The sound a fated card makes as it is dealt, and the cue when one comes up next.
const CAST_SOUNDS: Array[StringName] = [&"", &"crd_sun_cast", &"crd_moon_cast", &"crd_star_cast"]
const OMEN_SOUND := &"crd_omen"
const OMEN_PITCH: Array[float] = [1.0, 1.0, 0.84, 1.26]
## Where the controller keeps the deck while the weapon is put away.
const DECK_META := &"cold_reading_deck"

## The deck, bottom card first: the next card dealt is the last entry.
var _deck: Array = []
var _loaded := false
var _omen := -1
var _hud: ColdReadingHud


func trigger(_spinning: bool, _delta: float) -> bool:
	_hook()
	var kind := next_sign()
	if kind != _omen:
		if kind > PLAIN and _omen != -1:
			Sfx.play(OMEN_SOUND, -8.0, OMEN_PITCH[kind])
		_omen = kind
	return true


func launch(from: Vector3, dir: Vector3, _scale: float) -> bool:
	# The controller has already taken the round out of the magazine.
	_sync(controller.magazine() + 1)
	var kind := int(_deck.pop_back()) if not _deck.is_empty() else PLAIN
	var player := controller.player
	var eye := player.aim_transform().origin
	var query := PhysicsRayQueryParameters3D.create(eye, eye + dir * data.max_range, WeaponController.MASK_WORLD | WeaponController.MASK_ENEMIES)
	query.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	var at: Vector3 = hit["position"] if not hit.is_empty() else eye + dir * data.max_range
	# A card aimed beside a zombie bends a little toward it; one aimed at a zombie flies true.
	var target: Zombie = null
	if hit.is_empty() or not (hit["collider"] is Zombie):
		target = controller.seek(eye, dir, data)
	var to := at - from
	ColdReadingCard.launch(self, kind, from, to.normalized() if to.length() > 1.0 else dir, target)
	if kind > PLAIN:
		Sfx.play(CAST_SOUNDS[kind], -5.0, randf_range(0.98, 1.03))
	return true


func reloaded() -> void:
	_deck.clear()
	_deck.append_array(shuffled(controller.magazine()))
	_loaded = true
	_omen = PLAIN
	controller.set_meta(DECK_META, _deck)


func dispose() -> void:
	if is_instance_valid(_hud):
		_hud.get_parent().queue_free()
	_hud = null


## The sign of the card that is dealt next (-1 with no card in the deck, or
## while the deck is being shuffled).
func next_sign() -> int:
	if controller == null or controller.current != data or controller.is_reloading():
		return -1
	_sync(controller.magazine())
	return int(_deck.back()) if not _deck.is_empty() else -1


## True while fated card `kind` is still in the deck.
func in_deck(kind: int) -> bool:
	return _deck.has(kind)


## A deck of `count` cards, bottom first: the three fated cards and plain
## ones, shuffled. A short deck keeps its fated cards.
static func shuffled(count: int) -> Array:
	var fated := [SUN, MOON, STAR]
	fated.shuffle()
	var cards: Array = fated.slice(0, mini(count, fated.size()))
	while cards.size() < count:
		cards.append(PLAIN)
	cards.shuffle()
	return cards


## A plain card (or the Moon's own card) struck `z` at `at`.
func card_hit(z: Zombie, at: Vector3, dir: Vector3) -> void:
	var head := z.is_head_hit(at)
	controller.ring_hit(data, z, at, dir, data.damage * (data.headshot_multiplier if head else 1.0), head)


## A whole deck on one target, three cards in ten on the head: the plain
## cards and the Moon's, the Sun's flare and burn, and the Star.
func arsenal_dps(_base: float) -> float:
	var plain := data.damage * lerpf(1.0, data.headshot_multiplier, 0.3)
	var deck := plain * (data.magazine_size - 2) + SUN_DAMAGE + SUN_BURN_DPS * SUN_BURN_TIME + STAR_DAMAGE * lerpf(1.0, STAR_HEAD, 0.3)
	return deck / (data.magazine_size * data.fire_interval + data.reload_time)


## Keeps the deck as long as the magazine: a deck left in the weapon while it
## was away comes back as it was; rounds that arrive outside a reload are
## plain cards under the deck, and a magazine topped up to full that way with
## every fated card spent is a new deck.
func _sync(count: int) -> void:
	if not _loaded:
		_loaded = true
		var saved: Variant = controller.get_meta(DECK_META) if controller.has_meta(DECK_META) else null
		if saved is Array and (saved as Array).size() == count:
			_deck = saved
		else:
			_deck = shuffled(count)
			controller.set_meta(DECK_META, _deck)
	while _deck.size() < count:
		_deck.push_front(PLAIN)
	while _deck.size() > count:
		_deck.pop_front()
	if count >= data.magazine_size and not (_deck.has(SUN) or _deck.has(MOON) or _deck.has(STAR)):
		_deck.assign(shuffled(count))


## Adds the next card's sign to the HUD the first time the weapon is used.
func _hook() -> void:
	if _hud != null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 4
	_hud = ColdReadingHud.new()
	_hud.mode = self
	layer.add_child(_hud)
	controller.add_child(layer)
