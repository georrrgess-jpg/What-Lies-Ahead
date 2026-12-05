class_name UnderBoneKnightBehaviour
extends CityRiotShieldBehaviour
## Bone Knight (The Undercroft, Bone Catacombs): a skeleton knight behind a
## tower shield with a ghost-lantern on its face. From the front, body shots
## clang off the shield until it cracks; headshots over the rim and shots from
## the side or behind land. It is slow, but at mid range it raps its sword on
## the shield three times while the lantern flickers ghost-green (the
## telegraph), then charges shield-first; afterwards it stands open, shield
## wide, for a moment.

## Lantern flicker colours (bright and dim ghost-green) during the rap and charge.
const GHOST := Color(0.55, 1.0, 0.48)
const GHOST_DIM := Color(0.2, 0.55, 0.3)


## Flickers the lantern between bright and dim ghost-green.
func _flash_lights(delta: float) -> void:
	_flash += delta * FLASH_RATE
	_light.light_color = GHOST if int(_flash) % 2 == 0 else GHOST_DIM
	_light.light_energy = 2.6 if int(_flash) % 2 == 0 else 1.2
