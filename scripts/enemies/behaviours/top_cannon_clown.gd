class_name TopCannonClownBehaviour
extends CityFirebugBehaviour
## Cannon Clown (Big Top): carries a mortar on its back. From range it plants
## its big shoes and squats (the tell: the threat ring warns, the fuse fizzes
## at the muzzle), then the mortar booms a salvo of striped shells high over
## its shoulder. Rings mark where each will land, one on where the player is
## heading and the rest around it; each shell drops in as its ring fills.
## Step out of the rings. Up close it is a clumsy brawler that cannot fire
## (it never backs away): rush it. A headshot during the squat makes it fumble
## the shot.

## Shells per salvo, and how far the extra ones land from the first.
@export var shots := 2
@export var spread := 3.4
## Seconds between the shells' landings (the first lands after its flight).
@export var shot_gap := 0.35
## The mortar's muzzle in the model's space (before body_scale).
@export var muzzle := Vector3(-0.42, 2.16, -0.1)
@export var boom_sound: StringName = &"top_cannon_boom"


func _release(z: Zombie) -> void:
	if _anim:
		_anim.speed_scale = 1.0
	var player := z.target
	var from := z.global_transform * (muzzle * z.data.body_scale)
	var t := clampf(z.distance_to_target() / projectile_speed, 0.9, 1.7)
	var aim := player.global_position + player.velocity * Vector3(1, 0, 1) * t * lead
	var start := randf() * TAU
	for i in shots:
		var at := aim
		if i > 0:
			var a := start + TAU * (i - 1) / maxf(1.0, shots - 1)
			at = aim + Vector3(cos(a), 0.0, sin(a)) * spread
		var flight := t + i * shot_gap
		var zone := BossZone.new()
		zone.radius = radius
		zone.telegraph = flight
		zone.damage = damage
		zone.color = color
		zone.prop = BossZone.Prop.NONE
		zone.warn_sound = &""
		zone.hit_sound = smash_sound
		zone.source = z
		z.get_parent().add_child(zone)
		zone.global_position = BossMove.floor_point(z, at)
		TopLobbed.throw(z.get_parent(), from, zone.global_position + Vector3.UP * 0.3, flight, apex + i * 0.6, TopLobbed.Kind.SHELL)
	Fx.impact(z.get_parent(), from, Vector3.UP, Color(1.0, 0.8, 0.4))
	Fx.impact(z.get_parent(), from + Vector3.UP * 0.3, Vector3.UP, Color(0.7, 0.68, 0.7))
	Sfx.play_at(boom_sound, from, 0.0, randf_range(0.94, 1.05))
	z.play_animation(z.data.move_animation, 0.3)
