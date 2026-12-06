extends RefCounted
## Grand Prize viewmodel motion (WeaponData.view_script).
##
## Every shot is a big one: the gold slide (Slide) slams back and returns,
## the trigger (Trigger) breaks, a fireball blooms at the muzzle with flame
## jetting out of the compensator's top and side ports (extra flash sprites
## on the Muzzle, on top of the shared flash), a spent case spins out of the
## ejection port, and the gun bucks: the wrists roll the muzzle up and the
## gun settles back over a beat (on top of WeaponView's kick, which follows
## WeaponData.recoil_kick / view_kick). The last round leaves the slide
## locked back until the reload. The prize rosette (Ribbon) hangs from the
## butt on a damped pendulum: it hangs toward the ground however the gun is
## turned and swings with every shot.
## Inspect: the gun comes up to show its engraved left flank, rolls over to
## show the right, then tips its muzzle up so the compensator's ports curl
## smoke. One time in RARE_CHANCE it is a JACKPOT: a bell rings and gold
## confetti bursts out of the ports.

## The slide's run back on a shot (model space, +Z = toward the camera), and its timing.
const SLIDE_BACK := Vector3(0.0, 0.0, 0.05)
const SLIDE_OUT := 0.035
const SLIDE_HOME := 0.11
const TRIGGER_TIME := 0.1
## The buck: muzzle flip (degrees), wrist roll (degrees) and push back (model units), and how fast it settles (1/s).
const FLIP_DEG := 9.0
const ROLL_DEG := 3.0
const PUSH := 0.025
const SETTLE := 7.0
## The extra flash: seconds it shows, the fireball's and the port jets' sizes (model units).
const FLASH_TIME := 0.06
const FIREBALL := 0.5
const JET := Vector2(0.09, 0.32)
const FLAME := [Color(1.0, 0.96, 0.78), Color(1.0, 0.78, 0.26), Color(1.0, 0.5, 0.12)]
const BRASS := [Color(1.0, 0.86, 0.45), Color(1.0, 0.72, 0.3)]
const SMOKE := [Color(0.78, 0.74, 0.7, 0.7), Color(0.6, 0.58, 0.56, 0.5)]
const CONFETTI := [Color(1.0, 0.84, 0.25), Color(0.16, 0.36, 0.86), Color(0.72, 0.08, 0.18), Color(1.0, 0.97, 0.86)]
## The rosette's pendulum: stiffness toward hanging straight (1/s^2), damping (1/s),
## the kick a shot gives it (rad/s) and how far it may swing (rad).
const SWING_K := 70.0
const SWING_DAMP := 4.5
const SWING_KICK := 7.0
const SWING_MAX := 0.9
## Inspect.
const INSPECT_LENGTH := 3.2
const SMOKE_FROM := 0.55
const SMOKE_TO := 0.82
const RARE_AT := 0.6
const RARE_CHANCE := 1.0 / 12.0
const INSPECT_POSES := [
	[0.0, Vector3(0.14, -0.14, -0.62), Vector3(2.0, 0.0, 0.0)],
	[0.16, Vector3(0.05, -0.1, -0.52), Vector3(6.0, -52.0, -14.0)],
	[0.3, Vector3(0.05, -0.1, -0.52), Vector3(4.0, -60.0, -16.0)],
	[0.46, Vector3(0.06, -0.1, -0.54), Vector3(4.0, 64.0, 10.0)],
	[0.56, Vector3(0.06, -0.1, -0.54), Vector3(8.0, 70.0, 12.0)],
	[0.7, Vector3(0.08, -0.12, -0.58), Vector3(48.0, 16.0, -4.0)],
	[0.84, Vector3(0.08, -0.12, -0.58), Vector3(52.0, 12.0, -6.0)],
	[1.0, Vector3(0.14, -0.15, -0.62), Vector3(4.0, 2.0, 0.0)],
]

var _slide: Node3D
var _trigger: Node3D
var _ribbon: Node3D
var _muzzle: Node3D
## Holds the extra flash beside the model (not in it: the sight fit measures
## the model's outline, and the upward jet would block the iron sights).
var _flash_root: Node3D
var _flashes: Array[MeshInstance3D] = []
var _flash_t := 0.0
var _since_shot := 10.0
var _buck := 0.0
var _bucked := false
var _swing := Vector2.ZERO
var _swing_v := Vector2.ZERO
var _rare := false
var _jackpot := false
var _smoke_at := 0.0
## A reload ran last frame (its hand poses are put back to the grip when it ends or is cut short).
var _was_reloading := false


func setup(v: WeaponView) -> void:
	for p in ["Slide", "Trigger", "Ribbon", "Mag", "CellHolo"]:
		v.register_part(p)
	_slide = v.part("Slide")
	_trigger = v.part("Trigger")
	_ribbon = v.part("Ribbon")
	_muzzle = v.model.find_child("Muzzle", true, false) as Node3D
	if _muzzle:
		_build_flash(v)


func fired(v: WeaponView) -> void:
	_since_shot = 0.0
	_buck = 1.0
	_flash_t = FLASH_TIME
	_swing_v += Vector2(SWING_KICK, randf_range(-0.4, 0.4) * SWING_KICK)
	var amount := Settings.flash_scale()
	for f in _flashes:
		f.visible = amount > 0.05
		f.scale = Vector3.ONE * randf_range(0.85, 1.15) * lerpf(0.5, 1.0, amount)
	if not _flashes.is_empty():
		_flashes[0].rotate_object_local(Vector3.BACK, randf() * TAU)
		_flash_root.global_transform = _muzzle.global_transform
	v.spark_burst(_model_point(v, "Muzzle"), Vector3(0, 0.15, -1), FLAME, 10, 2.4, 0.16, 0.01)
	v.spark_burst(_model_point(v, "VentPoint"), Vector3(0, 1, -0.2), FLAME, 6, 1.6, 0.14, 0.008)
	v.spark_burst(_model_point(v, "EjectPoint"), Vector3(1, 0.8, 0.3), BRASS, 2, 1.2, 0.35, 0.007)


## Part of the view-script interface; a plain hand cannon has no weapon events.
func event(_v: WeaponView, _event_name: StringName) -> void:
	pass


func update(v: WeaponView, delta: float) -> void:
	_since_shot += delta
	_flash_t -= delta
	if _flash_t <= 0.0:
		for f in _flashes:
			f.visible = false
	elif _flash_root:
		_flash_root.global_transform = _muzzle.global_transform
	_swing_ribbon(v, delta)
	if v.is_reloading():
		_bucked = false
		_was_reloading = true
		return
	if _was_reloading:
		_was_reloading = false
		HandRig.of(v.model).set_pose(&"L", HandRig.Pose.GRIP, 0.1)
	_pose_slide(v)
	_pose_buck(v, delta)
	if _trigger:
		var k := sin(clampf(_since_shot / TRIGGER_TIME, 0.0, 1.0) * PI)
		_trigger.transform = v.rest_transform("Trigger") * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-16.0 * k)), Vector3.ZERO)


## Back hard on the shot, home a little slower; locked back once the magazine is empty.
func _pose_slide(v: WeaponView) -> void:
	if _slide == null:
		return
	var back := 0.0
	if _since_shot < SLIDE_OUT:
		back = _since_shot / SLIDE_OUT
	elif _since_shot < SLIDE_OUT + SLIDE_HOME:
		back = 1.0 - smoothstep(0.0, 1.0, (_since_shot - SLIDE_OUT) / SLIDE_HOME)
	if _empty(v) and _since_shot >= SLIDE_OUT:
		back = 1.0
	_slide.transform = v.rest_transform("Slide").translated(SLIDE_BACK * back)


## The wrists take the kick: the muzzle flips up and rolls a little, then settles.
func _pose_buck(v: WeaponView, delta: float) -> void:
	_buck = maxf(0.0, _buck - delta * SETTLE * _buck - delta * 0.5)
	if _buck <= 0.0 and not _bucked:
		return
	_bucked = _buck > 0.0
	# A fast rise over the first 30 ms, then the slow settle of _buck.
	var k := _buck * smoothstep(0.0, 0.03, _since_shot)
	var turn := Basis.from_euler(Vector3(deg_to_rad(FLIP_DEG * k), 0.0, deg_to_rad(-ROLL_DEG * k)))
	# About the grip (the model's origin is the top of the grip), pushed back toward the camera.
	v.model.transform = v.rest_transform("Root") * Transform3D(turn, Vector3(0.0, 0.0, PUSH * k))


## The rosette hangs toward the ground on a damped pendulum (about the model's X and Z).
func _swing_ribbon(v: WeaponView, delta: float) -> void:
	if _ribbon == null or delta <= 0.0:
		return
	var parent := _ribbon.get_parent() as Node3D
	var down := (parent.global_transform.basis.inverse() * Vector3.DOWN).normalized()
	var target := Vector2(atan2(-down.z, -down.y), atan2(down.x, -down.y))
	target = target.clamp(-Vector2.ONE * SWING_MAX, Vector2.ONE * SWING_MAX)
	var step := minf(delta, 1.0 / 30.0)
	_swing_v += ((target - _swing) * SWING_K - _swing_v * SWING_DAMP) * step
	_swing = (_swing + _swing_v * step).clamp(-Vector2.ONE * SWING_MAX, Vector2.ONE * SWING_MAX)
	_ribbon.transform = v.rest_transform("Ribbon") * Transform3D(Basis.from_euler(Vector3(_swing.x, 0.0, _swing.y)), Vector3.ZERO)


func _empty(v: WeaponView) -> bool:
	var p := v.player
	return p != null and p.weapons != null and p.weapons.current == v.data and p.weapons.magazine() <= 0


## A named empty's position in the model's space.
func _model_point(v: WeaponView, empty_name: String) -> Vector3:
	var n := v.model.find_child(empty_name, true, false) as Node3D
	if n == null:
		return Vector3.ZERO
	return v.model.global_transform.affine_inverse() * n.global_position


## The extra flash at the Muzzle: a fireball facing the camera and three jets
## out of the compensator's ports (up, left, right), additive and unshaded. It
## lives beside the model and goes when the model does.
func _build_flash(v: WeaponView) -> void:
	_flash_root = Node3D.new()
	_flash_root.name = "GrandPrizeFlash"
	v.model.get_parent().add_child(_flash_root)
	v.model.tree_exiting.connect(_flash_root.queue_free)
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.97, 0.85, 1.0))
	grad.set_color(1, Color(1.0, 0.55, 0.1, 0.0))
	grad.add_point(0.45, Color(1.0, 0.8, 0.3, 0.75))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	# The fireball, just ahead of the muzzle, facing back along the barrel.
	_flashes.append(_quad(m, Vector2(FIREBALL, FIREBALL), Vector3(0.0, 0.0, -0.06)))
	# Jets out of the ports (the compensator sits just behind the muzzle): up, left and right.
	_flashes.append(_quad(m, Vector2(JET.x, JET.y), Vector3(0.0, JET.y * 0.5, 0.03)))
	_flashes.append(_quad(m, Vector2(JET.y, JET.x), Vector3(-JET.y * 0.5, 0.0, 0.03)))
	_flashes.append(_quad(m, Vector2(JET.y, JET.x), Vector3(JET.y * 0.5, 0.0, 0.03)))


func _quad(m: Material, size: Vector2, at: Vector3) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.visible = false
	_flash_root.add_child(mi)
	return mi


# --- inspect -------------------------------------------------------------------

func inspect_length() -> float:
	return INSPECT_LENGTH


func inspect_poses() -> Array:
	return INSPECT_POSES


func inspect_start(v: WeaponView) -> void:
	_rare = v.inspect_rare(RARE_CHANCE)
	_jackpot = false
	_smoke_at = 0.0


## Smoke curls out of the ports while the muzzle is up; the rare JACKPOT
## rings a bell and bursts confetti out of them instead.
func inspect(v: WeaponView, t: float) -> void:
	var u := t / INSPECT_LENGTH
	if _rare:
		if u >= RARE_AT and not _jackpot:
			_jackpot = true
			Sfx.play(&"gp_jackpot", -4.0)
			v.spark_burst(_model_point(v, "VentPoint"), Vector3(0, 1, 0.2), CONFETTI, 28, 1.4, 0.9, 0.01)
			v.spark_burst(_model_point(v, "Muzzle"), Vector3(0, 0.6, -1), CONFETTI, 16, 1.2, 0.8, 0.01)
		return
	if u < SMOKE_FROM or u > SMOKE_TO or t < _smoke_at:
		return
	_smoke_at = t + 0.12
	v.spark_burst(_model_point(v, "VentPoint"), Vector3(0, 1, 0.1), SMOKE, 3, 0.25, 0.9, 0.012)


func inspect_end(v: WeaponView) -> void:
	v.model.transform = v.rest_transform("Root")
