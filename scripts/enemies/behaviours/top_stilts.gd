class_name TopStiltsBehaviour
extends EnemyBehaviour
## Stilt Walker (Big Top): towers on wooden stilts and covers ground fast in
## long, loping strides, looking down over every barrier. Its stilts are its
## weak point: shots that land below its hips splinter them (a crack and a
## burst of wood chips; the stilts take the full hit while the body takes only
## `body_share` of it), and once they have taken `stilt_health` the stilts
## snap and the walker crashes down, finished. Body and head shots work too,
## the long way round.

## Damage the stilts take before they snap (scaled with the walker's health).
@export var stilt_health := 70.0
## A hit lower than this share of the walker's height (from its feet, the
## capsule's) strikes the stilts: the legs, below the belt.
@export_range(0.1, 0.9) var stilt_reach := 0.32
## Share of a stilt hit that also hurts the body.
@export_range(0.0, 1.0) var body_share := 0.5
@export var crack_sound: StringName = &"top_stilt_crack"
@export var snap_sound: StringName = &"top_stilt_snap"
@export var chip_color := Color(0.78, 0.55, 0.3)

var _stilts := 70.0
var _full := 70.0
var _height := 4.0


func on_ready(z: Zombie) -> void:
	_full = stilt_health * z.max_health / maxf(1.0, z.data.max_health)
	_stilts = _full
	_height = z.data.capsule_height * z.data.body_scale


func on_hit(z: Zombie, amount: float, hit_position: Vector3, headshot: bool) -> float:
	if headshot or _stilts <= 0.0:
		return amount
	if hit_position.y - z.global_position.y > _height * stilt_reach:
		return amount
	_stilts -= amount
	Fx.impact(z.get_parent(), hit_position, Vector3.UP, chip_color)
	if _stilts <= 0.0:
		# The stilts snap: the walker comes down for good.
		Sfx.play_at(snap_sound, hit_position, 2.0, randf_range(0.95, 1.05))
		return z.health + 1.0
	Sfx.play_at(crack_sound, hit_position, -2.0, randf_range(0.9, 1.12) + 0.3 * (1.0 - _stilts / _full))
	return amount * body_share


## Share of the stilts left (1 = untouched), for the HUD and the bot.
func stilts_left() -> float:
	return clampf(_stilts / maxf(1.0, _full), 0.0, 1.0)
