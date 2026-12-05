extends RefCounted
## Flare Fun viewmodel motion (WeaponData.view_script). A shot drops the
## hammer and squeezes the trigger, the muzzle spits embers and the
## portholes either side of the breech (Cell) go dark: the chamber holds a
## spent shell until the reload (scripts/weapons/reloads/flare_fun_reload.gd)
## breaks the gun open and loads another, which cocks the hammer again.
##
## The inspect breaks the gun open to show the loaded flare in the chamber,
## then flicks it shut with a snap of the wrist (the left hand rides the
## barrel down and up). Rarely (RARE_CHANCE) the flick sets off a little
## celebration: the muzzle pops a burst of carnival confetti sparks.

## Degrees the hammer swings from cocked to down, and the trigger's squeeze.
const HAMMER_DOWN := 52.0
const TRIGGER_PULL := 18.0
const HAMMER_FALL := 0.05
const TRIGGER_TIME := 0.16
## Degrees the barrel drops when the gun breaks open (the reload uses it too).
const BREAK_ANGLE := 42.0
const LATCH_PRESS := 24.0
const EMBERS := [Color(1.0, 0.85, 0.45), Color(1.0, 0.45, 0.2), Color(1.0, 0.3, 0.3)]
const CONFETTI := [Color(1.0, 0.3, 0.55), Color(1.0, 0.85, 0.25), Color(0.4, 0.9, 1.0), Color(0.55, 1.0, 0.5), Color(1.0, 1.0, 1.0)]
## The inspect: its length (s), when the barrel drops open and when it snaps shut.
const INSPECT_LENGTH := 3.3
const OPEN_AT := 0.45
const OPEN_TIME := 0.2
const SHUT_AT := 2.15
const SHUT_TIME := 0.12
const RARE_CHANCE := 0.12
## [time 0-1, centre (view units, camera space), turn (pitch, yaw, roll degrees)].
const INSPECT_POSES := [
	[0.0, Vector3(0.14, -0.14, -0.6), Vector3(2.0, 8.0, -4.0)],
	[0.16, Vector3(0.09, -0.1, -0.52), Vector3(16.0, 24.0, 18.0)],
	[0.4, Vector3(0.07, -0.08, -0.5), Vector3(30.0, 30.0, 34.0)],
	[0.6, Vector3(0.07, -0.09, -0.5), Vector3(26.0, 36.0, 30.0)],
	[0.72, Vector3(0.08, -0.1, -0.52), Vector3(8.0, 58.0, -6.0)],
	[0.86, Vector3(0.1, -0.12, -0.56), Vector3(4.0, 34.0, -4.0)],
	[1.0, Vector3(0.14, -0.15, -0.6), Vector3(4.0, 4.0, 0.0)],
]

var _rig: HandRig
var _barrel: Node3D
var _hammer: Node3D
var _trigger: Node3D
var _latch: Node3D
var _cell: Node3D
var _muzzle: Node3D
var _grip_upper: Node3D
var _since_shot := 10.0
var _inspecting := false
var _snapped := false
var _opened := false
var _rare := false
var _was_reloading := false


func setup(v: WeaponView) -> void:
	for p in ["Barrel", "Round", "Hammer", "Trigger", "Latch", "Cell"]:
		v.register_part(p)
	_barrel = v.part("Barrel")
	_hammer = v.part("Hammer")
	_trigger = v.part("Trigger")
	_latch = v.part("Latch")
	_cell = v.part("Cell")
	_muzzle = v.model.find_child("Muzzle", true, false) as Node3D
	_grip_upper = v.model.find_child("GripUpper", true, false) as Node3D
	_rig = HandRig.of(v.model)
	# The left hand holds the barrel: it rides it down when the gun breaks open.
	if _grip_upper:
		_rig.attach(&"L", _grip_upper, 0.0)


func fired(v: WeaponView) -> void:
	_since_shot = 0.0
	if _muzzle:
		var at := v.model.global_transform.affine_inverse() * _muzzle.global_position
		v.spark_burst(at, Vector3(0, 0.4, -1), EMBERS, 10, 1.4, 0.4, 0.008)


func event(_v: WeaponView, _event_name: StringName) -> void:
	pass


func update(v: WeaponView, delta: float) -> void:
	_since_shot += delta
	if v.is_reloading():
		_was_reloading = true
		return
	if _was_reloading:
		_settle(v)
	if _inspecting:
		return
	var loaded := _magazine(v) > 0
	if _hammer:
		var down := 0.0 if loaded else smoothstep(0.0, HAMMER_FALL, _since_shot)
		_hammer.transform = v.rest_transform("Hammer") * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(HAMMER_DOWN * down)), Vector3.ZERO)
	if _trigger:
		var pull := sin(clampf(_since_shot / TRIGGER_TIME, 0.0, 1.0) * PI)
		_trigger.transform = v.rest_transform("Trigger") * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(TRIGGER_PULL * pull)), Vector3.ZERO)
	if _cell:
		_cell.visible = loaded


## After a reload (finished or cut short): the hands back on the gun, the shell in.
func _settle(v: WeaponView) -> void:
	_was_reloading = false
	var round_part := v.part("Round")
	if round_part:
		round_part.visible = true
	if _rig:
		_rig.set_pose(&"L", HandRig.Pose.GRIP, 0.1)
		_rig.set_finger(&"R", &"Thumb", HandRig.Pose.GRIP, 0.1)
		if _grip_upper:
			_rig.attach(&"L", _grip_upper, 0.1)


func _magazine(v: WeaponView) -> int:
	var p := v.player
	if p == null or p.weapons == null or p.weapons.current != v.data:
		return v.data.magazine_size
	return p.weapons.magazine()


# --- inspect -------------------------------------------------------------------

func inspect_length() -> float:
	return INSPECT_LENGTH


func inspect_poses() -> Array:
	return INSPECT_POSES


func inspect_start(v: WeaponView) -> void:
	_inspecting = true
	_snapped = false
	_opened = false
	_rare = v.inspect_rare(RARE_CHANCE)


func inspect(v: WeaponView, t: float) -> void:
	# The right thumb presses the latch, the barrel drops open (the left hand
	# rides it down), hangs open showing the chamber, and the wrist flicks it shut.
	var press := smoothstep(OPEN_AT - 0.15, OPEN_AT, t) * (1.0 - smoothstep(OPEN_AT + 0.1, OPEN_AT + 0.25, t))
	if _latch:
		_latch.transform = v.rest_transform("Latch") * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-LATCH_PRESS * press)), Vector3.ZERO)
	var open := 1.0 - pow(1.0 - clampf((t - OPEN_AT) / OPEN_TIME, 0.0, 1.0), 3.0)
	if t >= SHUT_AT:
		var k := clampf((t - SHUT_AT) / SHUT_TIME, 0.0, 1.0)
		open *= 1.0 - k * k
	if _barrel:
		_barrel.transform = v.rest_transform("Barrel") * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-BREAK_ANGLE * open)), Vector3.ZERO)
	if _rig:
		if t >= OPEN_AT + 0.1 and t < OPEN_AT + 0.2:
			_rig.set_finger(&"R", &"Thumb", HandRig.Pose.GRIP, 0.15)
	if t >= OPEN_AT - 0.15 and not _opened:
		_opened = true
		Sfx.play(&"ff_break", -4.0)
		if _rig:
			_rig.set_finger(&"R", &"Thumb", HandRig.Pose.RELAXED, 0.12)
	if t >= SHUT_AT + SHUT_TIME * 0.8 and not _snapped:
		_snapped = true
		Sfx.play(&"ff_snap", -2.0)
		var p := v.owner as Player
		if p:
			p.add_shake(0.05)
		if _rare and _muzzle:
			var at := v.model.global_transform.affine_inverse() * _muzzle.global_position
			v.spark_burst(at, Vector3(0, 1, -0.6), CONFETTI, 28, 1.8, 0.8, 0.009)
			Sfx.play(&"ff_toot", -6.0)


func inspect_end(v: WeaponView) -> void:
	_inspecting = false
	if _barrel:
		_barrel.transform = v.rest_transform("Barrel")
	if _latch:
		_latch.transform = v.rest_transform("Latch")
	if _rig:
		_rig.set_finger(&"R", &"Thumb", HandRig.Pose.GRIP, 0.1)
