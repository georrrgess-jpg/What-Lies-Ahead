class_name ClockAutomatonBehaviour
extends EnemyBehaviour
## Tin Automaton (The Gearworks): a breastplate covers its whole front, so
## body shots from the front mostly clang off it (white sparks; headshots over
## the plate still land). Its winding key turns in its back (ToyKeySpinBehaviour
## mounts clock_key.glb): shots that hit near the key do `key_scale` damage
## with an amber flash, and every `jam_damage` dealt to the key jams the
## clockwork for a moment (it stops dead). It turns slowly, so getting round it
## is the way to kill it: dodge its charge, sidestep, or come at it from the
## gallery while it marches past below.

## Hits whose direction from the zombie is within this cone (dot with its
## facing) count as frontal.
@export var front_cone := 0.2
## Share of a frontal body shot the breastplate absorbs.
@export_range(0.0, 1.0) var block_fraction := 0.72
## Where the key sits, in the model's rest space (metres, scaled with the body).
@export var key_mount := Vector3(0.0, 1.22, -0.36)
## Hits within this distance of the key count as key hits.
@export var key_radius := 0.55
@export var key_scale := 2.4
## Key damage that jams it, and how long the jam lasts.
@export var jam_damage := 120.0
@export var jam_seconds := 1.4
@export var spark_color := Color(0.92, 0.95, 1.0)
@export var key_color := Color(1.0, 0.7, 0.25)
@export var block_sound: StringName = &"clock_automaton_clang"
@export var key_sound: StringName = &"clock_automaton_key"

## Minimum seconds between block sparks/clangs.
const BLOCK_FX_GAP := 0.12

var _next_fx_ms := 0
var _key_damage := 0.0
var _jam := 0.0


func on_physics(z: Zombie, delta: float) -> bool:
	if _jam <= 0.0:
		return false
	_jam -= delta
	z.move_with(Vector3.ZERO)
	return true


func on_hit(z: Zombie, amount: float, hit_position: Vector3, headshot: bool) -> float:
	var forward := Vector3(sin(z.rotation.y), 0.0, cos(z.rotation.y))
	var to_hit := hit_position - z.global_position
	to_hit.y = 0.0
	var key := z.global_transform * (key_mount * z.data.body_scale)
	if hit_position.distance_to(key) <= key_radius * z.data.body_scale or (to_hit.length() > 0.01 and forward.dot(to_hit.normalized()) < -0.55
			and absf(hit_position.y - key.y) < 0.5 * z.data.body_scale):
		var dealt := amount * key_scale
		_key_damage += dealt
		Fx.impact(z.get_parent(), hit_position, -forward, key_color)
		Sfx.play_at(key_sound, hit_position, -1.0, randf_range(0.95, 1.1))
		if _key_damage >= jam_damage:
			_key_damage = 0.0
			_jam = jam_seconds
			z.interrupt()
		return dealt
	if headshot or to_hit.length() < 0.01 or forward.dot(to_hit.normalized()) < front_cone:
		return amount
	var now := Time.get_ticks_msec()
	if now >= _next_fx_ms:
		_next_fx_ms = now + int(BLOCK_FX_GAP * 1000.0)
		Fx.impact(z.get_parent(), hit_position, to_hit.normalized(), spark_color)
		Sfx.play_at(block_sound, hit_position, -4.0, randf_range(0.9, 1.1))
	return amount * (1.0 - block_fraction)


## True while its key is jammed (it stands still).
func is_jammed() -> bool:
	return _jam > 0.0
