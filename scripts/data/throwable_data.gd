class_name ThrowableData
extends WeaponData
## One throwable (data/throwables/*.tres, found by folder scan through
## ThrowableCatalog): the fourth piece of kit, thrown with its own input
## (ThrowController) whatever weapon is in hand.
##
## It is a WeaponData so the menus treat it like any other piece of kit: the
## Arsenal's cards, preview, thumbnails and token purchase (token_price, the
## "weapon:<id>" grant), and a blast through WeaponController's splash code
## (damage, splash_radius, splash_push, splash_edge_scale, explosion_sound,
## tracer_color) with kills credited to its id. Only the fields below and those
## are used: it never sits in a weapon slot (slot_class "throwable").
##
## The viewmodel (art/blender/build_throwables.py) is the item in the right
## hand; the item alone flies (Arm* hidden), world_scale times its real size.

enum Effect {
	BLAST,   ## a blast: damage and knockback in splash_radius (Cherry Bomb)
	SNARE,   ## a sticky puddle: roots zombies at first, then slows them (Taffy Snare)
	FLASH,   ## a spinning flash: stuns zombies in splash_radius and marks them through walls (Pinwheel Flash)
	DECOY,   ## a lure: zombies in lure_radius go for it, then it pops (Decoy Duck)
}
## How the arm throws it (ThrowView's key poses).
enum Style { OVERHAND, LOB, UNDERHAND }

@export_group("Throwable")
@export var effect: Effect = Effect.BLAST
@export var style: Style = Style.OVERHAND
## Charges carried into a run; the loadout station fills them back up.
@export var charges := 2
## Launch speed (m/s) at a full wind-up and for a quick tap, and the
## upward lift added to the aim (degrees).
@export var throw_speed := 17.0
@export var tap_speed := 13.0
@export var throw_lift := 6.0
@export var throw_gravity := 16.0
## Bounce: share of speed kept on each bounce, and how many before it settles.
@export var bounce_keep := 0.35
@export var bounces := 2
## Seconds from the throw (or from the start of cooking) to the effect;
## 0 = on landing. A cookable fuse already burns in the hand while winding up.
@export var fuse := 1.6
@export var cookable := false
## Seconds the effect lasts (root, stun, lure), and its strength: the root's
## first seconds and the slow after it (speed share) for a snare.
@export var effect_time := 4.0
@export var root_time := 1.4
@export var slow := 0.45
## Radius (m) a decoy draws zombies from, and how long it squeaks before it pops.
@export var lure_radius := 14.0
## The item's size in flight against its real size (it reads at range).
@export var world_scale := 1.6
## Sounds: pulled from the belt, wound up, thrown, landing, the effect.
@export var draw_sound: StringName = &"ssx_click"
@export var windup_sound: StringName = &"hstrk_windup"
@export var throw_sound: StringName = &"hub_throw"
@export var land_sound: StringName = &"weap_popper_bounce"
@export var effect_sound: StringName = &"weap_lobber_boom"
## Spin of the item in flight (degrees a second about its local X).
@export var spin := 540.0
## Three words for the Arsenal's stat tiles: [caption, text].
@export var stat_tiles: Array[String] = []


## The Arsenal's tags for this throwable.
func tags() -> Array[String]:
	var out: Array[String] = ["THROWABLE"]
	match effect:
		Effect.BLAST:
			out.append("BLAST %.1f m" % splash_radius)
		Effect.SNARE:
			out.append("ROOTS %.1fs" % root_time)
		Effect.FLASH:
			out.append("STUNS %.1fs" % effect_time)
		Effect.DECOY:
			out.append("LURES %d m" % roundi(lure_radius))
	out.append("%d CHARGES" % charges)
	if cookable:
		out.append("COOKABLE")
	return out
