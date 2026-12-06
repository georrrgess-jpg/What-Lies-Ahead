class_name WeaponView
extends Node3D
## First-person viewmodel: shows the held weapon and arms, applies mastery
## cosmetics, and animates its motion, recoil, reloads, the muzzle flash, the
## lower/raise of a weapon switch, charging and beams.
##
## Motion is a set of poses blended through springs (so moves overshoot and
## settle a little, like a weapon held in hands): the lowered and canted
## sprint pose, a tilt into strafes, a lag behind the look and behind rising
## and falling, a dip and kick on jumps and landings, a roll while sliding and
## a lowered weapon while mantling. The bob follows the player's step rhythm,
## in time with the footsteps, and only on the ground.
##
## Aiming down sights brings the weapon's sight (SightRig: its iron sights or
## the optic fitted in the Locker) up to the eye: the model is placed so the
## eye sits on the sight line, turning about the eye, so the sight picture
## holds while the weapon still sways, kicks and breathes a little. Shots go
## where the player's unshaken aim points, and an optic's reticle is drawn at
## exactly that point. A long scope shows only its eyepiece view once it is up.
## The sight comes up on Player.aim_blend, the same blend the zoom runs on,
## and seats with a small settle about the eye as it arrives.
##
## A shot kicks a goal (pushed back, muzzle up) that recovers on its own; the
## weapon follows it through a stiff, slightly springy spring, so the kick
## rises over a few frames and settles instead of jumping.
##
## The whole rig is scaled down and held very close to the camera. On screen it
## looks identical, but it can no longer poke through walls or zombies.

const VIEW_SCALE := 0.2
## Poses (position in view units, rotation in degrees) added to the hip pose.
const SPRINT_POS := Vector3(-0.07, -0.06, 0.03)
const SPRINT_ROT := Vector3(-14.0, 26.0, 16.0)
const SLIDE_POS := Vector3(-0.02, -0.035, 0.02)
const SLIDE_ROT := Vector3(-4.0, 6.0, -10.0)
const MANTLE_POS := Vector3(-0.03, -0.09, 0.04)
const MANTLE_ROT := Vector3(-20.0, 8.0, 6.0)
const VAULT_POS := Vector3(-0.02, -0.06, 0.03)
const VAULT_ROT := Vector3(-12.0, 4.0, -12.0)
## Tilt into a strafe at walking speed (degrees), and how far the weapon trails.
const STRAFE_ROLL := 4.0
const STRAFE_SHIFT := 0.012
## Lag behind vertical speed (view units per m/s, and its limit).
const RISE_LAG := 0.004
const RISE_LAG_MAX := 0.03
## Lag behind the look: degrees of lag per degree turned, and its limit.
const LOOK_LAG := 0.3
const LOOK_LAG_MAX := 6.0
## Bob per step: side swing, dip as a foot lands (view units), roll (degrees).
const BOB_SIDE := 0.012
const BOB_DIP := 0.015
const BOB_ROLL := 1.0
## Share of the hip motion the aimed weapon keeps: lag behind the look and
## the movement poses (rotation, position) and the step bob.
const AIM_SWAY_ROT := 0.1
const AIM_SWAY_POS := 0.3
const AIM_BOB := 0.15
## Slow drift of the aimed weapon, like breathing (degrees: pitch, yaw).
const AIM_BREATH := Vector2(0.1, 0.14)
## Aim blend at which an optic's reticle starts to light, and at which a long
## scope switches to its eyepiece view.
const RETICLE_IN := 0.45
const SCOPE_IN := 0.9
## Initial spring velocity per unit of wanted peak (for the pose springs).
const KICK_GAIN := 30.0
## Weight in the raise: a spring trails the aim blend, and how far it trails
## (or runs past, as the sight arrives) turns the weapon about the eye and
## moves it along the sight line, per unit of blend (muzzle up in degrees,
## back toward the eye in view units). About 0.3 degrees of settle on arrival.
const SEAT := Vector3(2.0, 0.0, 0.03)
## How fast a shot's kick goal recovers (1/s: push back, muzzle up), and the
## spring the weapon follows it with (rad/s, damping).
const KICK_RECOVER := Vector2(14.0, 12.0)
const KICK_FOLLOW := Vector2(48.0, 0.55)
const HOLO_SHADER := "res://art/shaders/holo.gdshader"
## Parts the reload animations may move (see art/blender/weapon_kit.py).
const ANIMATED_PARTS := ["Cell", "CellHolo", "Slide", "Hammer", "Panel", "Vents", "Barrels", "Pump",
	"Drum", "Capsules", "CapsulesHolo", "ArmL", "ArmR"]

## Where the gun dips to while a throwable is out (ThrowView sets throw_dip 0..1).
const THROW_DIP_POS := Vector3(-0.1, -0.62, 0.14)
const THROW_DIP_ROT := Vector3(-42.0, 10.0, 16.0)

var data: WeaponData
## 0..1: how far the gun is dipped for a throw (ThrowView).
var throw_dip := 0.0
var model: Node3D
var _holder: Node3D
var _muzzle: Node3D
var _flash: MeshInstance3D
var _flash_light: OmniLight3D
var _flash_time := 0.0

## Pose offsets on top of the hip pose: position (view units), rotation (degrees).
var _pose_pos := MotionSpring.new(15.0, 0.6)
var _pose_rot := MotionSpring.new(15.0, 0.6)
## Lag behind the look: x yaw, y pitch (degrees).
var _look := MotionSpring.new(10.0, 0.5)
## A shot's kick: where it is headed (x push back in view units, y muzzle up
## in degrees), the spring that follows it, and where that is now.
var _kick_goal := Vector2.ZERO
var _kick_follow := MotionSpring.new(KICK_FOLLOW.x, KICK_FOLLOW.y)
var _kick := 0.0
var _kick_rot := 0.0
## Trails the aim blend for the weight of the raise and the settle.
var _seat := MotionSpring.new(20.0, 0.5)
## How far a charge has pulled the weapon back (view units); it eases home
## after the shot instead of snapping.
var _charge_pull := 0.0
var _raise := 1.0          # 1 = lowered off-screen, 0 = in firing position
var _reload_tween: Tween
var _glow_mats: Array[StandardMaterial3D] = []   # per-instance copies of the cell glow
var _glow_base := 2.6
var _holo_mats := {}                               # part name -> ShaderMaterial
var _rest := {}            # node -> rest Transform3D, for reload animations
var _pending: WeaponData   # weapon to show once the old one is lowered
var _reload_player: Object # the running custom reload (WeaponData.reload_script)
var _reload_duration := 0.0
var _view_driver: Object   # the weapon's own part motion (WeaponData.view_script)
var _lowering := false
var _time := 0.0
## The fitted sight, and where the eye sits in model space when aiming down it.
var _sight: SightRig
var _eye_local := Vector3(0.0, 0.13, 0.55)
## A long scope's eyepiece glass, shown alone once the scope is up.
var _scope_lens: MeshInstance3D
var _scoped := false
## The aimed field of view the sight was last fitted for.
var _fit_fov := 0.0
var _vignette: AimVignette

## Staged by a cinematic (no Player behind the view; ignored when there is
## one): the aim blend (0 hip, 1 down the sight, its reticle lit), the
## sprint, slide and mantle poses (0-1) and the run bob (x phase in radians,
## y amount 0-1).
var staged_aim := 0.0
var staged_sprint := 0.0
var staged_slide := 0.0
var staged_mantle := 0.0
var staged_gait := Vector2.ZERO

@onready var player: Player = owner as Player


func _ready() -> void:
	scale = Vector3.ONE * VIEW_SCALE
	_holder = Node3D.new()
	_holder.name = "Holder"
	add_child(_holder)
	if player:
		player.jumped.connect(_on_jumped)
		player.landed.connect(_on_landed)
		player.slide_started.connect(_on_slide_started)
		player.traversal_finished.connect(_on_traversal_finished)
		_vignette = AimVignette.new()
		add_child(_vignette)
		Settings.changed.connect(_on_settings_changed)
		player.damaged.connect(func(_amount: float, _from: Vector3) -> void: cancel_inspect())


## The view turned by `look` radians (x right, y down) this frame: the
## weapon trails behind the turn and swings back.
func add_look(look: Vector2) -> void:
	_look.value += Vector3(look.x, look.y, 0.0) * rad_to_deg(LOOK_LAG)
	_look.value = _look.value.limit_length(LOOK_LAG_MAX)


func _on_jumped() -> void:
	_kick_pose(Vector3(0.0, -0.02, 0.0), Vector3(-2.0, 0.0, 0.0))


func _on_landed(impact: float) -> void:
	var k := minf(impact * 0.004, 0.05)
	_kick_pose(Vector3(0.0, -k, 0.0), Vector3(-3.0 * k / 0.05, 0.0, 0.0))


func _on_slide_started() -> void:
	_kick_pose(Vector3(0.0, -0.02, 0.01), Vector3(-2.0, 0.0, -4.0))


func _on_traversal_finished(vault: bool) -> void:
	if not vault:
		_kick_pose(Vector3(0.0, -0.025, 0.0), Vector3(-3.0, 0.0, 0.0))


## A jolt that the pose springs carry through and settle (about `pos` and `rot` at its peak).
func _kick_pose(pos: Vector3, rot: Vector3) -> void:
	_pose_pos.kick(pos * KICK_GAIN)
	_pose_rot.kick(rot * KICK_GAIN)


## Shows `weapon`. If another weapon is up, it is lowered out of view first
## (WeaponController.LOWER_TIME), then the new one is raised over its equip_time.
func show_weapon(weapon: WeaponData) -> void:
	if _lowering and weapon == data:
		_lowering = false
		_pending = null
		return
	if model and data and weapon != data and is_visible_in_tree():
		_pending = weapon
		_lowering = true
		_kill_reload_tween()
		_reset_parts()
		return
	_build_model(weapon)


func _build_model(weapon: WeaponData) -> void:
	_end_inspect()
	data = weapon
	_kill_reload_tween()
	if model:
		model.queue_free()
	model = weapon.viewmodel.instantiate() if weapon.viewmodel else _placeholder_model()
	_holder.add_child(model)
	model.position = Vector3.ZERO
	_disable_shadows(model)
	_muzzle = model.find_child("Muzzle", true, false) as Node3D
	_rest.clear()
	for part_name in ANIMATED_PARTS:
		var part := model.find_child(part_name, true, false) as Node3D
		if part:
			_rest[part_name] = {"node": part, "transform": part.transform}
	# "Root" tilts the whole weapon (and both hands) during reloads.
	_rest["Root"] = {"node": model, "transform": model.transform}
	_build_flash()
	# Hologram copies (a reload's ghost drum, cell or capsules) only show while
	# a reload builds them: hidden from the start, wherever they are parented.
	for node in model.find_children("*Holo", "Node3D", true, false):
		(node as Node3D).visible = false
	WeaponCosmetics.apply(model, weapon, Cosmetics.weapon_loadout(weapon.id))
	_setup_reload_materials()
	_view_driver = weapon.view_script.new() if weapon.view_script else null
	if _view_driver:
		_view_driver.setup(self)
	_fit_sight()
	_raise = 1.0
	_kick_goal = Vector2.ZERO
	_kick_follow.reset()
	_kick = 0.0
	_kick_rot = 0.0
	_charge_pull = 0.0


# --- aim down sights --------------------------------------------------------------

## Takes over the sight WeaponCosmetics fitted to the model and finds the eye
## position for the aimed field of view.
func _fit_sight() -> void:
	_sight = WeaponSights.rig_of(model)
	_scoped = false
	if _scope_lens:
		_scope_lens.queue_free()
		_scope_lens = null
	if _sight == null:
		return
	_sight.set_preview(false)
	_refit_sight()
	if _sight.scope_view and _sight.lens:
		_scope_lens = MeshInstance3D.new()
		_scope_lens.mesh = _sight.lens.mesh
		_scope_lens.material_override = _sight.lens.get_surface_override_material(0)
		_scope_lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_scope_lens.transform = WeaponCosmetics.to_model(model, _sight.lens)
		_scope_lens.visible = false
		_holder.add_child(_scope_lens)


func _aimed_fov() -> float:
	if player == null:
		return SightRig.DEFAULT_FOV
	return player.head.base_fov * player.ads_fov_scale()


## The eye's place depends on the aimed field of view (the FOV setting and
## the zoom): the sight's window keeps its size on screen.
func _refit_sight() -> void:
	_fit_fov = _aimed_fov()
	_eye_local = _sight.fit(_fit_fov)
	if _scope_lens:
		_scope_lens.transform = WeaponCosmetics.to_model(model, _sight.lens)


func _on_settings_changed() -> void:
	if _sight:
		_sight.refresh_color()


## Fits the sight the model wears now again (after its cosmetics changed).
func refit_sight() -> void:
	_fit_sight()


## Magnification the fitted sight adds to the weapon's own aimed zoom.
func sight_zoom() -> float:
	return _sight.zoom if _sight else 1.0


## Multiplier the fitted sight puts on the weapon's time to aim.
func sight_ads_time_scale() -> float:
	return _sight.ads_time_scale if _sight else 1.0


## True when the fitted sight draws its own reticle (the HUD hides its dot).
func sight_has_reticle() -> bool:
	return _sight != null and _sight.has_reticle


## Aimed rotation (degrees): a share of the kick, the look lag and the
## movement poses, the seating settle, plus a slow breathing drift.
func _aim_rotation(look_rot: Vector3, pose_rot: Vector3, seat: Vector3) -> Vector3:
	var breath := AIM_BREATH * Settings.camera_motion()
	return Vector3(_kick_rot * 0.35 + seat.x, 0.0, 0.0) + (look_rot + pose_rot) * AIM_SWAY_ROT \
		+ Vector3(sin(_time * 1.3) * breath.x, sin(_time * 0.8 + 1.0) * breath.y, 0.0)


## The weight of the raise at shown aim `aim`: the muzzle trails low on the
## way up, then runs a little past and settles as the sight arrives (x muzzle
## up in degrees, z back toward the eye in view units). Continuous, so no jolt.
func _seat_motion(aim: float, delta: float) -> Vector3:
	var trail := _seat.update(Vector3.ONE * aim, delta).x - aim
	return SEAT * trail * Settings.camera_motion()


## Lights the optic's reticle at the true point of aim, switches a long scope
## to its eyepiece view and shades the screen edges.
func _update_sight(aim: float) -> void:
	if _sight == null:
		return
	if player == null:
		# Staged: the reticle lights straight ahead as the sight comes up.
		if _sight.has_reticle:
			_sight.set_aim(Basis.IDENTITY, smoothstep(RETICLE_IN, 0.95, aim))
		return
	if not is_equal_approx(_aimed_fov(), _fit_fov):
		_refit_sight()
	var scope := _sight.scope_view and _scope_lens != null
	var scoped := scope and aim >= SCOPE_IN
	if scoped != _scoped:
		_scoped = scoped
		model.visible = not scoped
		_scope_lens.visible = scoped
	if _sight.has_reticle:
		var camera := player.camera
		var aim_basis := camera.global_basis.orthonormalized().inverse() * player.aim_transform().basis
		var closed := 1.0 - smoothstep(SCOPE_IN, 1.0, aim) if scope else 0.0
		_sight.set_aim(aim_basis, smoothstep(RETICLE_IN, 0.95, aim), closed)
	if _vignette == null:
		return
	var mask := smoothstep(0.5, SCOPE_IN, aim) if scope else 0.0
	var centre := Vector2(0.5, 0.5)
	var radius := 0.4
	if mask > 0.0:
		var camera := player.camera
		var at := _scope_lens.global_position
		var depth := maxf(0.001, -(camera.global_transform.affine_inverse() * at).z)
		centre = camera.unproject_position(at) / get_viewport().get_visible_rect().size
		radius = _sight.lens_radius * VIEW_SCALE * 0.96 / depth / tan(deg_to_rad(camera.fov) * 0.5) * 0.5
	_vignette.set_state(aim * _sight.vignette, mask, centre, radius)


## Position of `node` in the model's own space (works before the first frame).
func _local_to_model(node: Node3D) -> Vector3:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n and n != model:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf.origin


func muzzle_position() -> Vector3:
	if _muzzle and is_instance_valid(_muzzle):
		return _muzzle.global_position
	return global_position + global_transform.basis * Vector3(0.25, -0.2, -0.8)


func on_fired(weapon: WeaponData) -> void:
	_inspect.note_shot()
	_kick_goal.x = minf(_kick_goal.x + weapon.view_kick, weapon.view_kick * 2.2)
	_kick_goal.y = minf(_kick_goal.y + weapon.recoil_kick * 1.6, 14.0)
	if _view_driver and weapon == data:
		_view_driver.fired(self)
	if weapon.beam:
		return
	_flash_time = 0.05
	if _flash:
		_flash.visible = Settings.flash_scale() > 0.05
		_flash.rotate_object_local(Vector3.UP, randf() * TAU)
		_flash.scale = Vector3.ONE * randf_range(0.85, 1.2) * lerpf(0.5, 1.0, Settings.flash_scale()) * (1.4 if weapon.pellets > 1 else 1.0)
	if _flash_light:
		_flash_light.visible = Settings.flash_scale() > 0.05
		_flash_light.light_energy = 3.0 * Settings.flash_scale()


func _process(delta: float) -> void:
	if data == null or model == null:
		return
	_time += delta
	if _lowering:
		_raise = move_toward(_raise, 1.0, delta / WeaponController.LOWER_TIME)
		if _raise >= 1.0:
			_lowering = false
			_build_model(_pending)
			_pending = null
			return
	else:
		_raise = move_toward(_raise, 0.0, delta / maxf(0.05, data.equip_time))
	_update_kick(delta)
	if _view_driver:
		_view_driver.update(self, delta)
	var ease_raise := _raise * _raise
	# Aim down sights: square the weapon up and bring its sight line onto the
	# eye. Motion and kick are damped so the sight picture holds.
	var aim := player.aim_blend if player else staged_aim
	var seat := _seat_motion(aim, delta)

	var pose_pos := _pose_pos.update(_pose_target_pos(), delta)
	var pose_rot := _pose_rot.update(_pose_target_rot(), delta)
	var look := _look.update(Vector3.ZERO, delta)
	var look_pos := Vector3(-look.x, look.y, 0.0) * 0.004
	var look_rot := Vector3(look.y, look.x, look.x * 0.8)
	var bob := _bob() * (1.0 - 0.85 * aim)
	var bob_pos := Vector3(bob.x, bob.y, 0.0)
	var charge := _weapon_state(delta)

	var hip_pos := data.view_position + bob_pos + charge + pose_pos + look_pos \
		+ Vector3(0.0, -ease_raise * 0.45, _kick)
	var hip_rot := data.view_rotation_degrees + pose_rot + look_rot \
		+ Vector3(_kick_rot + ease_raise * -35.0, 0.0, bob.z)
	# The weapon turns about the eye, so its sight stays in front of it.
	var ads_rot := _aim_rotation(look_rot, pose_rot, seat)
	var ads_pos := -(Basis.from_euler(ads_rot * (PI / 180.0)) * _eye_local) \
		+ (look_pos + pose_pos * 0.5) * AIM_SWAY_POS + Vector3(0.0, 0.0, _kick * 0.5 + seat.z) + bob_pos * AIM_BOB
	_holder.position = hip_pos.lerp(ads_pos + charge * 0.4, aim)
	_holder.rotation_degrees = hip_rot.lerp(ads_rot, aim)
	if throw_dip > 0.0:
		# A throwable is out (ThrowView): the gun dips down and away under it.
		_holder.position += THROW_DIP_POS * throw_dip
		_holder.rotation_degrees += THROW_DIP_ROT * throw_dip
	_apply_inspect(delta)
	_update_sight(aim)

	if _flash_time > 0.0:
		_flash_time -= delta
		if _flash_time <= 0.0:
			if _flash:
				_flash.visible = false
			if _flash_light:
				_flash_light.visible = false


## The kick's goal recovers and the weapon follows it.
func _update_kick(delta: float) -> void:
	_kick_goal.x *= exp(-KICK_RECOVER.x * delta)
	_kick_goal.y *= exp(-KICK_RECOVER.y * delta)
	var follow := _kick_follow.update(Vector3(_kick_goal.x, _kick_goal.y, 0.0), delta)
	_kick = follow.x
	_kick_rot = follow.y


## Where the movement poses pull the weapon (view units): sprint, slide,
## mantle or vault, a trail behind strafes and behind vertical speed.
func _pose_target_pos() -> Vector3:
	if player == null:
		return SPRINT_POS * staged_sprint + SLIDE_POS * staged_slide + MANTLE_POS * staged_mantle
	var lv := player.local_velocity()
	var strafe := clampf(lv.x / player.walk_speed, -1.0, 1.0)
	var target := SPRINT_POS * player.sprint_amount \
		+ Vector3(-STRAFE_SHIFT * strafe, clampf(-lv.y * RISE_LAG, -RISE_LAG_MAX, RISE_LAG_MAX), 0.0)
	if player.sliding:
		target += SLIDE_POS
	if player.is_traversing():
		target += VAULT_POS if player.traversal_is_vault() else MANTLE_POS
	return target


func _pose_target_rot() -> Vector3:
	if player == null:
		return SPRINT_ROT * staged_sprint + SLIDE_ROT * staged_slide + MANTLE_ROT * staged_mantle
	var strafe := clampf(player.local_velocity().x / player.walk_speed, -1.0, 1.0)
	var target := SPRINT_ROT * player.sprint_amount + Vector3(0.0, 0.0, -STRAFE_ROLL * strafe)
	if player.sliding:
		target += SLIDE_ROT
	if player.is_traversing():
		target += VAULT_ROT if player.traversal_is_vault() else MANTLE_ROT
	return target


## Bob on the player's step rhythm: a side swing across each stride and a dip
## as each foot lands. x, y in view units; z is the roll in degrees.
func _bob() -> Vector3:
	var phase := player.gait_phase if player else staged_gait.x
	var c := cos(phase)
	var size := (player.gait_amount * (1.0 + 0.5 * player.sprint_amount)) if player else staged_gait.y * (1.0 + 0.5 * staged_sprint)
	return Vector3(BOB_SIDE * sin(phase), BOB_DIP * (0.5 - c * c * c * c), BOB_ROLL * sin(phase)) * size


## Charge, heat and beam feedback. Returns the viewmodel offset for this frame
## (a pull-back and tremble while charging).
func _weapon_state(delta: float) -> Vector3:
	var w := player.weapons if player else null
	if w == null or w.current != data:
		return Vector3.ZERO
	var charge := w.shown_charge()
	_charge_pull = maxf(charge * 0.035, lerpf(_charge_pull, 0.0, 1.0 - exp(-20.0 * delta)))
	var reloading := _reload_tween != null and _reload_tween.is_valid()
	if not reloading and (charge > 0.0 or data.uses_heat() or data.charge_time > 0.0):
		var flicker := 0.85 + 0.15 * sin(_time * 45.0)
		_set_glow(1.0 + charge * charge * 2.4 * flicker + w.heat() * 1.2)
	if w.is_beaming() and _flash:
		_flash.visible = Settings.flash_scale() > 0.05
		_flash.scale = Vector3.ONE * randf_range(0.5, 0.75) * lerpf(0.5, 1.0, Settings.flash_scale())
		_flash.rotate_object_local(Vector3.UP, delta * 9.0)
		_flash_time = 0.06
	# A tremble from fast sines: the same at any frame rate, no per-frame jumps.
	var shake := charge * charge * 0.006
	return Vector3(sin(_time * 71.0) * shake, sin(_time * 53.0 + 2.0) * shake, _charge_pull)


# --- reload animations ------------------------------------------------------
# Each weapon names a style in its data. A reload is a set of keyframe tracks
# on the model's named parts (offsets in the model's space, rotations in
# degrees about the part's own pivot), plus timed events: hologram build-up,
# glow ramps, steam and sparks. Times are fractions of the reload duration.

func play_reload(weapon: WeaponData, duration: float) -> void:
	cancel_inspect()
	_kill_reload_tween()
	_reset_parts()
	_reload_tween = create_tween().set_parallel(true)
	_reload_duration = duration
	if weapon.reload_script:
		# Kept until the next reload so callbacks bound to it stay valid.
		_reload_player = weapon.reload_script.new()
		_reload_player.play(self, duration)
		return
	match weapon.reload_style:
		&"side_swap": _reload_vent_purge(duration)
		&"break_open": _reload_break_open(duration)
		_: _reload_holo_print(duration)


## Jumps the running reload `seconds` ahead (a cinematic cutting in on the
## middle of it).
func seek_reload(seconds: float) -> void:
	if is_reloading() and seconds > 0.0:
		_reload_tween.custom_step(seconds)


func cancel_reload() -> void:
	_kill_reload_tween()
	_reset_parts()


## The reload was cut short (WeaponController.hurry_reload): the rest of its
## animation plays out in the `left` seconds still to go.
func retime_reload(left: float) -> void:
	if not is_reloading():
		return
	var rest := _reload_duration - _reload_tween.get_total_elapsed_time()
	_reload_tween.set_speed_scale(maxf(1.0, rest / maxf(0.05, left)))


func _kill_reload_tween() -> void:
	if _reload_tween and _reload_tween.is_valid():
		_reload_tween.kill()
	_reload_tween = null


func _reset_parts() -> void:
	for key in _rest:
		var entry: Dictionary = _rest[key]
		var node: Node3D = entry["node"]
		if is_instance_valid(node):
			node.transform = entry["transform"]
			node.visible = not (String(key).ends_with("Holo") or String(key).ends_with("Fist"))
	_set_glow(1.0)


func _setup_reload_materials() -> void:
	# Per-instance copies of every "Cell" glow surface so reloads can dim and
	# flare the energy without touching other weapons.
	_glow_mats.clear()
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.name.ends_with("Holo"):
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.get_surface_override_material(i) as StandardMaterial3D
			if mat == null:
				mat = m.mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null or not (mat.resource_name == "Cell" or mat.emission_enabled and mat.resource_name.begins_with("Cell")):
				continue
			var copy: StandardMaterial3D = mat.duplicate()
			m.set_surface_override_material(i, copy)
			_glow_mats.append(copy)
			_glow_base = copy.emission_energy_multiplier
	_holo_mats.clear()
	for holo_name in ["CellHolo", "CapsulesHolo"]:
		var node := model.find_child(holo_name, true, false) as MeshInstance3D
		if node == null:
			continue
		var sm := ShaderMaterial.new()
		sm.shader = load(HOLO_SHADER)
		var tint: Color = _glow_mats[0].albedo_color if not _glow_mats.is_empty() else Color(0.35, 0.95, 1.0)
		sm.set_shader_parameter("holo_color", tint.lerp(Color.WHITE, 0.15))
		sm.set_shader_parameter("span", maxf(0.02, node.mesh.get_aabb().size.y * 0.55))
		node.material_override = sm
		node.visible = false
		_holo_mats[holo_name] = sm


## 1 = normal glow, 0 = dark, >1 = flare.
func _set_glow(k: float) -> void:
	for m in _glow_mats:
		m.emission_energy_multiplier = _glow_base * k


## `k` comes first so tween_method can drive it with the part name bound.
func _set_holo(k: float, part_name: String) -> void:
	if _holo_mats.has(part_name):
		_holo_mats[part_name].set_shader_parameter("materialize", k)


func _part(part_name: String) -> Node3D:
	return _rest[part_name]["node"] if _rest.has(part_name) else null


func _pose(part_name: String, offset: Vector3, rot_deg: Vector3, scale_k := 1.0) -> Transform3D:
	var rest: Transform3D = _rest[part_name]["transform"]
	var b := rest.basis * Basis.from_euler(rot_deg * (PI / 180.0))
	return Transform3D(b.scaled_local(Vector3.ONE * scale_k), rest.origin + offset)


## Keyframe track: keys = [[t, offset, rot_deg, (scale)], ...], t in 0-1 of d.
## The pose before the first key is the rest pose.
func _track(part_name: String, d: float, keys: Array, trans := Tween.TRANS_SINE, ease_type := Tween.EASE_IN_OUT) -> void:
	var node := _part(part_name)
	if node == null:
		return
	var prev_t := 0.0
	var prev := _pose(part_name, Vector3.ZERO, Vector3.ZERO)
	for k in keys:
		var t: float = k[0]
		var to := _pose(part_name, k[1], k[2], k[3] if k.size() > 3 else 1.0)
		var dur := maxf(0.001, (t - prev_t) * d)
		if k.size() > 4 and k[4] == "hold":
			# Jump straight to the pose at time t (after holding the previous one).
			_reload_tween.tween_callback(func(): if is_instance_valid(node): node.transform = to).set_delay(t * d)
		else:
			_reload_tween.tween_property(node, "transform", to, dur).from(prev).set_delay(prev_t * d).set_trans(trans).set_ease(ease_type)
		prev_t = t
		prev = to


func _at(t: float, d: float, fn: Callable) -> void:
	_reload_tween.tween_callback(fn).set_delay(t * d)


func _glow_ramp(t0: float, t1: float, d: float, from_k: float, to_k: float) -> void:
	_reload_tween.tween_method(_set_glow, from_k, to_k, maxf(0.001, (t1 - t0) * d)).set_delay(t0 * d)


func _holo_build(part_name: String, t0: float, t1: float, d: float) -> void:
	var node := _part(part_name)
	if node == null:
		return
	_at(t0, d, func(): node.visible = true; _set_holo(0.0, part_name))
	_reload_tween.tween_method(_set_holo.bind(part_name), 0.0, 1.0, maxf(0.001, (t1 - t0) * d)).set_delay(t0 * d)


## Swap a hologram for the real part: hide the holo, show the solid one, flare.
func _solidify(holo: String, solid: String, t: float, d: float) -> void:
	_at(t, d, func():
		var h := _part(holo)
		var s := _part(solid)
		if h:
			h.visible = false
		if s:
			s.transform = _rest[solid]["transform"]
			s.visible = true
		Sfx.play(&"reload_materialize", -6.0, randf_range(0.97, 1.05)))
	_glow_ramp(t, t + 0.12, d, 3.2, 1.0)


## A puff of steam or a shower of sparks at a named empty, in the model's space.
func _burst(t: float, d: float, anchor: String, kind: String) -> void:
	_at(t, d, func():
		var a := model.find_child(anchor, true, false) as Node3D if model else null
		if a == null:
			return
		var origin := _local_to_model(a)
		var b := FxBurst.new()
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(b)
		if kind == "steam":
			b.setup(origin, Vector3(-0.3, 1, 0), [Color(1, 1, 1), Color(1.0, 0.8, 0.95), Color(0.8, 0.95, 1.0)],
				14, 0.35, 0.7, 0.035, 35.0, Vector3(0, 0.25, 0), _burst_mesh())
			Sfx.play(&"reload_vent", -7.0, randf_range(0.95, 1.05))
		else:
			b.setup(origin, Vector3(0, -1, 0.3), [Color(0.4, 1.0, 1.0), Color.WHITE, Color(1.0, 0.5, 0.85)],
				12, 0.9, 0.35, 0.012, 70.0, Vector3(0, -2.0, 0), _burst_mesh()))


static var _burst_mesh_cache: Mesh


static func _burst_mesh() -> Mesh:
	if _burst_mesh_cache == null:
		var q := BoxMesh.new()
		q.size = Vector3.ONE
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.no_depth_test = true
		q.material = m
		_burst_mesh_cache = q
	return _burst_mesh_cache


# --- public reload API (for WeaponData.reload_script) -------------------------
# A custom reload script looks like:
#   extends RefCounted
#   func play(v: WeaponView, d: float) -> void:
#       v.track("Cell", d, [[0.2, Vector3(0, -0.3, 0), Vector3(0, 0, 90)], [0.6, Vector3.ZERO, Vector3.ZERO]])
#       v.burst(0.25, d, "VentPoint", "steam")
# Times are fractions (0-1) of the reload duration d. Offsets are in the
# model's own space; rotations are degrees about the part's own pivot.

func track(part: String, d: float, keys: Array, trans := Tween.TRANS_SINE, ease_type := Tween.EASE_IN_OUT) -> void:
	_track(part, d, keys, trans, ease_type)


func at(t: float, d: float, fn: Callable) -> void:
	_at(t, d, fn)


func glow_ramp(t0: float, t1: float, d: float, from_k: float, to_k: float) -> void:
	_glow_ramp(t0, t1, d, from_k, to_k)


func holo_build(part: String, t0: float, t1: float, d: float) -> void:
	_holo_build(part, t0, t1, d)


func solidify(holo_part: String, solid_part: String, t: float, d: float) -> void:
	_solidify(holo_part, solid_part, t, d)


## kind: "steam" or "sparks"; anchor: an empty in the model (EjectPoint, VentPoint, Muzzle...).
func burst(t: float, d: float, anchor: String, kind: String) -> void:
	_burst(t, d, anchor, kind)


func hide_part(t: float, d: float, part: String) -> void:
	_at(t, d, func(): var p := _part(part); if p: p.visible = false)


func has_part(part: String) -> bool:
	return _rest.has(part)


## A registered part's node (null if the model has none).
func part(part_name: String) -> Node3D:
	return _part(part_name)


## A registered part's rest transform (in its parent's space).
func rest_transform(part_name: String) -> Transform3D:
	return _rest[part_name]["transform"] if _rest.has(part_name) else Transform3D.IDENTITY


## True while a reload animation is playing (view scripts leave the parts to it).
func is_reloading() -> bool:
	return _reload_tween != null and _reload_tween.is_valid() and _reload_tween.is_running()


## A moment of the weapon's own (a thrown ring caught...), for its view_script.
func weapon_event(weapon: WeaponData, event_name: StringName) -> void:
	if _view_driver and weapon == data:
		_view_driver.event(self, event_name)


## A pinch of sparks (or confetti) at `origin` in the model's space, now
## rather than on the reload timeline (view scripts).
func spark_burst(origin: Vector3, direction: Vector3, colors: Array, amount: int, speed: float, life: float, size: float) -> void:
	if model:
		FxBurst.spawn(model, origin, direction, colors, amount, speed, life, size, 70.0, Vector3(0, -1.5, 0), _burst_mesh())


## Register extra animated parts (beyond ANIMATED_PARTS) for a custom model.
func register_part(part: String) -> void:
	if _rest.has(part) or model == null:
		return
	var node := model.find_child(part, true, false) as Node3D
	if node:
		_rest[part] = {"node": node, "transform": node.transform}


## Calls `fn(k)` every frame of the reload, k running 0 to 1 over `d`, for a
## reload that poses its parts itself on its own curves (the Lava Lampoon).
## It stops with the reload and follows retime_reload like the tracks.
func drive(d: float, fn: Callable) -> void:
	_reload_tween.tween_method(fn, 0.0, 1.0, maxf(0.001, d))


## Pulse Pistol "holo-print": the support hand lets go, the spent cell drops
## out of the grip and spins away, a new one is printed as a hologram and
## slides up into the grip, solidifies with a flare, and the slide snaps home.
func _reload_holo_print(d: float) -> void:
	_track("Root", d, [[0.14, Vector3(0, 0.02, 0), Vector3(14, 6, -26)], [0.78, Vector3(0, 0.02, 0), Vector3(14, 6, -26)],
		[1.0, Vector3.ZERO, Vector3.ZERO]])
	_track("Slide", d, [[0.1, Vector3(0, 0, 0.055), Vector3.ZERO], [0.8, Vector3(0, 0, 0.055), Vector3.ZERO],
		[0.86, Vector3.ZERO, Vector3.ZERO]], Tween.TRANS_BACK, Tween.EASE_IN)
	_track("Hammer", d, [[0.1, Vector3.ZERO, Vector3(-40, 0, 0)], [0.82, Vector3.ZERO, Vector3(-40, 0, 0)], [0.9, Vector3.ZERO, Vector3.ZERO]])
	_glow_ramp(0.08, 0.2, d, 1.0, 0.15)
	# Straight down the grip first (the grip leans 14 degrees), then it tumbles away.
	_track("Cell", d, [[0.14, Vector3.ZERO, Vector3.ZERO], [0.27, Vector3(0, -0.2, 0.05), Vector3.ZERO],
		[0.42, Vector3(0, -0.46, 0.16), Vector3(360, 0, 90), 0.7]], Tween.TRANS_QUAD, Tween.EASE_IN)
	_burst(0.16, d, "EjectPoint", "sparks")
	_at(0.42, d, func(): var c := _part("Cell"); if c: c.visible = false)
	_track("CellHolo", d, [[0.44, Vector3(0, -0.2, 0.05), Vector3.ZERO, 1.0, "hold"], [0.62, Vector3(0, -0.2, 0.05), Vector3.ZERO],
		[0.74, Vector3.ZERO, Vector3.ZERO]], Tween.TRANS_CUBIC, Tween.EASE_OUT)
	_holo_build("CellHolo", 0.44, 0.7, d)
	_solidify("CellHolo", "Cell", 0.76, d)
	_burst(0.84, d, "VentPoint", "steam")
	# The support hand slides forward off the firing hand, drops away, and comes back the same way.
	_track("ArmL", d, [[0.1, Vector3(-0.03, -0.012, -0.085), Vector3.ZERO], [0.24, Vector3(-0.12, -0.32, 0.04), Vector3(0, 0, -12)],
		[0.7, Vector3(-0.12, -0.32, 0.04), Vector3(0, 0, -12)], [0.84, Vector3(-0.03, -0.012, -0.085), Vector3.ZERO],
		[0.94, Vector3.ZERO, Vector3.ZERO]])


## Ion Carbine "vent purge": vents flip up and blow steam, the cage swings
## open, the spent cell spins out sideways, a hologram cell slides in and
## solidifies, the cage slams shut and the coils light one by one.
func _reload_vent_purge(d: float) -> void:
	_track("Root", d, [[0.14, Vector3(0.02, 0.02, 0), Vector3(-6, 22, 28)], [0.82, Vector3(0.02, 0.02, 0), Vector3(-6, 22, 28)],
		[1.0, Vector3.ZERO, Vector3.ZERO]])
	_track("Vents", d, [[0.14, Vector3.ZERO, Vector3(-70, 0, 0)], [0.86, Vector3.ZERO, Vector3(-70, 0, 0)], [0.94, Vector3.ZERO, Vector3.ZERO]],
		Tween.TRANS_BACK, Tween.EASE_OUT)
	_burst(0.16, d, "VentPoint", "steam")
	_burst(0.3, d, "VentPoint", "steam")
	_glow_ramp(0.12, 0.3, d, 1.0, 0.1)
	_track("Panel", d, [[0.2, Vector3.ZERO, Vector3.ZERO], [0.34, Vector3.ZERO, Vector3(0, 0, 115)], [0.78, Vector3.ZERO, Vector3(0, 0, 115)],
		[0.84, Vector3.ZERO, Vector3.ZERO]], Tween.TRANS_BACK, Tween.EASE_OUT)
	_track("Cell", d, [[0.36, Vector3.ZERO, Vector3.ZERO], [0.56, Vector3(-0.34, -0.05, 0.0), Vector3(0, 0, 0), 0.8]], Tween.TRANS_QUAD, Tween.EASE_IN)
	# The support hand drops off the foregrip, reaches out under the cell, and returns the same way.
	_track("ArmL", d, [[0.2, Vector3.ZERO, Vector3.ZERO], [0.3, Vector3(0, -0.11, 0.02), Vector3.ZERO], [0.42, Vector3(-0.22, -0.13, 0.05), Vector3.ZERO],
		[0.54, Vector3(-0.3, -0.07, 0.05), Vector3.ZERO], [0.74, Vector3(-0.22, -0.13, 0.05), Vector3.ZERO],
		[0.86, Vector3(0, -0.11, 0.02), Vector3.ZERO], [0.95, Vector3.ZERO, Vector3.ZERO]])
	_burst(0.42, d, "EjectPoint", "sparks")
	_at(0.56, d, func(): var c := _part("Cell"); if c: c.visible = false)
	_track("CellHolo", d, [[0.57, Vector3(-0.22, 0, 0), Vector3.ZERO, 1.0, "hold"], [0.74, Vector3.ZERO, Vector3.ZERO]], Tween.TRANS_CUBIC, Tween.EASE_OUT)
	_holo_build("CellHolo", 0.57, 0.74, d)
	_solidify("CellHolo", "Cell", 0.76, d)
	_at(0.84, d, func(): Sfx.play(&"reload_clunk", -4.0); var p := owner as Player; if p: p.add_shake(0.08))
	# Coils light one after another.
	_glow_ramp(0.86, 0.93, d, 0.6, 2.6)
	_glow_ramp(0.93, 1.0, d, 2.6, 1.0)


## Scatter Blaster "break open": the barrels drop on their hinge, both spent
## capsules kick out, new ones print in, the drum spins up, the action slams
## shut and the pump racks twice (the support hand rides the pump: ArmL is
## its child).
func _reload_break_open(d: float) -> void:
	_track("Root", d, [[0.12, Vector3(0, 0.03, 0.02), Vector3(10, 10, -14)], [0.66, Vector3(0, 0.03, 0.02), Vector3(10, 10, -14)],
		[0.8, Vector3.ZERO, Vector3.ZERO]])
	_track("Barrels", d, [[0.14, Vector3.ZERO, Vector3(-38, 0, 0)], [0.64, Vector3.ZERO, Vector3(-38, 0, 0)], [0.7, Vector3.ZERO, Vector3.ZERO]],
		Tween.TRANS_BACK, Tween.EASE_OUT)
	_glow_ramp(0.1, 0.22, d, 1.0, 0.1)
	_track("Capsules", d, [[0.18, Vector3.ZERO, Vector3.ZERO], [0.36, Vector3(0, 0.22, 0.2), Vector3(220, 0, 0), 0.8]], Tween.TRANS_QUAD, Tween.EASE_OUT)
	_burst(0.19, d, "EjectPoint", "sparks")
	_at(0.36, d, func(): var c := _part("Capsules"); if c: c.visible = false)
	_holo_build("CapsulesHolo", 0.38, 0.58, d)
	_solidify("CapsulesHolo", "Capsules", 0.6, d)
	_track("Drum", d, [[0.6, Vector3.ZERO, Vector3.ZERO], [0.78, Vector3.ZERO, Vector3(360, 0, 0)]], Tween.TRANS_CUBIC, Tween.EASE_OUT)
	_at(0.62, d, func(): Sfx.play(&"reload_spin", -6.0))
	_at(0.7, d, func(): Sfx.play(&"reload_clunk", -2.0); var p := owner as Player; if p: p.add_shake(0.12))
	_burst(0.71, d, "VentPoint", "steam")
	for i in 2:
		var t0 := 0.74 + i * 0.12
		_track("Pump", d, [[t0, Vector3.ZERO, Vector3.ZERO, 1.0, "hold"], [t0 + 0.05, Vector3(0, 0, 0.068), Vector3.ZERO], [t0 + 0.11, Vector3.ZERO, Vector3.ZERO]],
			Tween.TRANS_QUAD, Tween.EASE_OUT)


# --- inspect ------------------------------------------------------------------
# The `inspect` action shows the weapon off (WeaponInspect: one generic, eased
# turn for every weapon). A view_script may add to it with any of:
#   inspect_length() -> float          seconds (default WeaponInspect.LENGTH)
#   inspect_poses() -> Array           its own poses (see WeaponInspect.POSES)
#   inspect_start(v)                   it begins
#   inspect(v, t)                      every frame it plays, t seconds in
#   inspect_end(v)                     it ended or was cancelled: tidy up
# A WeaponView subclass (a melee view) overrides the _inspect_* methods instead.

var _inspect := WeaponInspect.new()
var _inspect_live := false
## Dev captures: every inspect plays its rare easter egg.
var inspect_force_rare := false


func _unhandled_input(event: InputEvent) -> void:
	if player == null or not event.is_action_pressed(&"inspect"):
		return
	# The pad's inspect button buys a snack at an open station instead.
	if event is InputEventJoypadButton and event.is_action_pressed(&"interact_alt"):
		var director := get_tree().get_first_node_in_group("run_director") as RunDirector
		if director and director.kiosk_available():
			return
	inspect()


## Starts an inspect when nothing is in the way. Returns true if it started.
func inspect() -> bool:
	if not _inspect.can_start(self):
		return false
	_inspect.begin(self, _inspect_length(), _inspect_poses())
	_inspect_live = true
	Sfx.play(WeaponController.SWITCH_SOUND, -14.0, 0.85)
	_inspect_started()
	return true


## Blends a running inspect back to the hip.
func cancel_inspect() -> void:
	_inspect.cancel()


func is_inspecting() -> bool:
	return _inspect.running()


## 0-1: how far the weapon is into its inspect pose (the HUD fades the reticle by it).
func inspect_weight() -> float:
	return _inspect.weight()


## True for a rare inspect outcome (an easter egg), `chance` in 0-1.
func inspect_rare(chance: float) -> bool:
	return inspect_force_rare or randf() < chance


## True while the weapon is being lowered for a switch.
func is_lowering() -> bool:
	return _lowering or _raise > 0.02


## `node`'s transform in the holder's space (the model's parent).
func holder_space(node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n and n != _holder:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


func _inspect_length() -> float:
	if _view_driver and _view_driver.has_method(&"inspect_length"):
		return _view_driver.inspect_length()
	return WeaponInspect.LENGTH


func _inspect_poses() -> Array:
	if _view_driver and _view_driver.has_method(&"inspect_poses"):
		return _view_driver.inspect_poses()
	return WeaponInspect.POSES


func _inspect_started() -> void:
	if _view_driver and _view_driver.has_method(&"inspect_start"):
		_view_driver.inspect_start(self)


## Every frame the inspect plays, `t` seconds in, after the weapon's own motion.
func _inspect_special(t: float) -> void:
	if _view_driver and _view_driver.has_method(&"inspect"):
		_view_driver.inspect(self, t)


func _inspect_finished() -> void:
	if _view_driver and _view_driver.has_method(&"inspect_end"):
		_view_driver.inspect_end(self)


func _apply_inspect(delta: float) -> void:
	var on := _inspect.advance(self, delta)
	if _inspect_live and not _inspect.playing():
		_inspect_live = false
		_inspect_finished()
	if not on:
		return
	if _inspect_live:
		_inspect_special(_inspect.clock)
	_holder.transform = _holder.transform.interpolate_with(_inspect.pose(), _inspect.weight())


func _end_inspect() -> void:
	if _inspect_live:
		_inspect_live = false
		_inspect_finished()
	_inspect.clock = -1.0


# --- helpers ------------------------------------------------------------------

func _disable_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_disable_shadows(child)


static var _flash_texture: ImageTexture


## Six-pointed star with a white-hot centre, drawn once and shared.
static func _star_texture() -> ImageTexture:
	if _flash_texture:
		return _flash_texture
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / n * 2.0 - Vector2.ONE
			var r := p.length()
			var a := atan2(p.y, p.x)
			var rays := pow(absf(cos(a * 3.0)), 6.0) * 0.55
			var shape := clampf(1.0 - r / (0.45 + rays), 0.0, 1.0)
			var core := clampf(1.0 - r / 0.32, 0.0, 1.0)
			var v := clampf(shape * shape + core, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, v))
	_flash_texture = ImageTexture.create_from_image(img)
	return _flash_texture


func _build_flash() -> void:
	_flash = null
	_flash_light = null
	if _muzzle == null:
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = _star_texture()
	mat.albedo_color = data.tracer_color.lerp(Color.WHITE, 0.35) * 1.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.42, 0.42)
	_flash = MeshInstance3D.new()
	_flash.mesh = quad
	_flash.material_override = mat
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.visible = false
	_muzzle.add_child(_flash)
	# The quad faces back along the barrel, i.e. toward the camera.
	_flash.rotation_degrees = Vector3(90, 0, 0)
	var side := MeshInstance3D.new()
	side.mesh = quad
	side.material_override = mat
	side.scale = Vector3(0.55, 1.6, 1.0)
	side.position = Vector3(0, 0.12, 0)
	side.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.add_child(side)
	_flash_light = OmniLight3D.new()
	_flash_light.light_color = data.tracer_color
	_flash_light.omni_range = 6.0
	_flash_light.visible = false
	_muzzle.add_child(_flash_light)


func _placeholder_model() -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 0.16, 0.5)
	body.mesh = box
	body.name = "Shell"
	root.add_child(body)
	var muzzle := Node3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0, 0.02, -0.3)
	root.add_child(muzzle)
	return root
