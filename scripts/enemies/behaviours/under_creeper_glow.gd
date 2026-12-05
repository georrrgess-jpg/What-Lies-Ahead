class_name UnderCreeperGlowBehaviour
extends CityCrawlerBehaviour
## Mushroom Creeper (The Undercroft, Bone Catacombs): a mould-eaten crawler
## with glowing toadstools sprouting from its back. It scuttles in low and
## jinks like any crawler, but its tell is its caps: before a pounce they
## flare and pulse bright teal (with a wet puff of spores), so a creeper
## winding up in a dark corner is easy to spot. Strafe as the glow peaks.

@export_group("Glow")
## The mesh whose glow flares during the wind-up.
@export var caps_mesh := "Acc_Creeper_Caps"
@export var glow_color := Color(0.34, 1.0, 0.82)
## Pulses per second while it winds up.
@export var pulse_rate := 7.0
@export var spore_color := Color(0.5, 1.0, 0.85)

var _caps: GeometryInstance3D
var _overlay: StandardMaterial3D
var _pulse := 0.0


func on_ready(z: Zombie) -> void:
	super.on_ready(z)
	_caps = z.model_root.find_child(caps_mesh, true, false) as GeometryInstance3D
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_overlay.albedo_color = Color(glow_color, 0.0)


func on_physics(z: Zombie, delta: float) -> bool:
	var busy := super.on_physics(z, delta)
	_set_glow(is_winding_up(), delta)
	return busy


func on_death(_z: Zombie) -> void:
	_set_glow(false, 0.0)


func interrupt(z: Zombie) -> void:
	super.interrupt(z)
	_set_glow(false, 0.0)


func _launch(z: Zombie) -> void:
	super._launch(z)
	Fx.impact(z.get_parent(), z.global_position + Vector3.UP * 0.7, Vector3.UP, spore_color)


## Flares the caps (an additive overlay pulsing in and out) while `on` is set.
func _set_glow(on: bool, delta: float) -> void:
	if _caps == null:
		return
	if not on:
		_pulse = 0.0
		_caps.material_overlay = null
		return
	_pulse += delta * pulse_rate
	_caps.material_overlay = _overlay
	_overlay.albedo_color = Color(glow_color, 0.45 + 0.4 * sin(_pulse * TAU))
