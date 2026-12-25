class_name StringTheoryTricks
extends RefCounted
## The String Theory's inspect, driven by the hand. The view
## (string_theory_view.gd) hands its inspect hooks to this and runs the
## cable: a trick moves the wrist (the whole model about the grip), lays the
## cable's guide (StringTheoryRope), works the thumb (HandRig) and tells the
## view which lamps to hold dark or turn gold.
##
##   CORKSCREW  the handle is twirled and the cable winds into a turning
##              corkscrew of light in front of the eye; it is caught and
##              looped over the forearm, where one lamp is out: the thumb
##              taps the plug twice, the lamp flickers and comes on
##   SKIP       (one inspect in RARE_ODDS) the whip is swung as a skipping
##              rope, two full loops of light round the eye; on the first
##              every lamp turns gold and stays gold for the rest of it
##
## Cancel rules are WeaponInspect's; stop() puts everything back at once.

enum Trick { CORKSCREW, SKIP }

## Seconds of each trick (Trick order).
const LENGTHS: Array[float] = [4.8, 5.0]
const RARE_ODDS := 15
## The holder's place (camera space) and turn for the tricks: the plug up
## beside the middle of the screen.
const SIDE_POS := Vector3(0.2, -0.2, -0.74)
const SIDE_ROT := Vector3(56.0, 16.0, -12.0)
## The corkscrew: when it winds and lets go (seconds), its line in the
## view, how wide it is, how far along the line a metre of cable goes, and
## how fast it turns (rad/s).
const SCREW := Vector2(0.4, 2.1)
const SCREW_AXIS := Vector3(-0.78, 0.2, -0.3)
const SCREW_RADIUS := 0.15
const SCREW_PITCH := 0.3
const SCREW_SPIN := 8.5
## The loop over the forearm: until when (seconds), how far behind the grip
## and below it the coils hang (view units), how much cable reaches them and
## how much smaller the coils are.
const ARM_UNTIL := 4.0
const ARM_BACK := 0.2
const ARM_DROP := 0.05
const ARM_LEAD := 0.62
const ARM_SHRINK := 0.86
## The lamp that is out, when it goes out, the thumb's two taps and when it comes on.
const DEAD_LAMP := 2
const DEAD_FROM := 1.9
const TAPS: Array[float] = [2.95, 3.25]
const DEAD_ON := 3.4
## The skipping rope: when it turns (seconds), where its far end is held
## (the view's space: off to the left, so the arc passes ahead of the eye,
## under it, behind it and over it), how far its middle trails (radians),
## the turn it starts from (behind and above) and when the lamps turn gold.
const SKIP := Vector2(0.55, 2.75)
const SKIP_FAR := Vector3(-1.2, -0.2, -0.8)
const SKIP_LAG := 0.5
const SKIP_START := 3.9
const SKIP_GOLD := 1.0
const SPARKLE: Array[Color] = [Color(1.0, 0.82, 0.27), Color(1.0, 0.93, 0.6), Color(1, 1, 1)]

## The trick picked for the inspect starting now (a Trick).
var trick: int = Trick.CORKSCREW
## How much faster than at rest the chaser runs along the lamps.
var chase := 1.0

var _rng := RandomNumberGenerator.new()
var _force := -1
var _view: WeaponView
var _owner: Object
var _rig: HandRig
var _t := 0.0
var _prev_t := 0.0
var _active := false


func _init() -> void:
	_rng.randomize()
	# Dev captures (scripts/dev/inspect_strip.gd): --shot-trick=<Trick> plays that trick every time.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot-trick="):
			_force = int(arg.trim_prefix("--shot-trick="))


func setup(view: WeaponView, owner_view: Object) -> void:
	_view = view
	_owner = owner_view


## Picks the next inspect's trick; returns its length (seconds).
func choose() -> float:
	var rare := _view != null and _view.inspect_force_rare
	if _force >= 0:
		trick = _force
	elif rare or _rng.randi_range(1, RARE_ODDS) == 1:
		trick = Trick.SKIP
	else:
		trick = Trick.CORKSCREW
	return LENGTHS[trick]


## The holder's path for the picked trick (WeaponInspect poses).
func poses() -> Array:
	if trick == Trick.SKIP:
		return [
			[0.0, SIDE_POS + Vector3(0.04, -0.03, 0.0), SIDE_ROT + Vector3(-6.0, -6.0, 0.0)],
			[0.14, SIDE_POS + Vector3(0.02, 0.05, 0.0), SIDE_ROT + Vector3(14.0, 4.0, -8.0)],
			[0.55, SIDE_POS + Vector3(0.02, 0.05, 0.0), SIDE_ROT + Vector3(14.0, 4.0, -8.0)],
			[0.72, SIDE_POS + Vector3(-0.04, 0.02, 0.04), SIDE_ROT + Vector3(0.0, 24.0, 6.0)],
			[1.0, SIDE_POS, SIDE_ROT],
		]
	return [
		[0.0, SIDE_POS + Vector3(0.04, -0.03, 0.0), SIDE_ROT + Vector3(-6.0, -6.0, 0.0)],
		[0.12, SIDE_POS + Vector3(0.05, 0.0, 0.0), SIDE_ROT + Vector3(-8.0, 10.0, -6.0)],
		[0.42, SIDE_POS + Vector3(0.05, 0.0, 0.0), SIDE_ROT + Vector3(-8.0, 14.0, -6.0)],
		[0.6, SIDE_POS + Vector3(-0.07, 0.04, 0.05), SIDE_ROT + Vector3(8.0, 30.0, 8.0)],
		[0.82, SIDE_POS + Vector3(-0.07, 0.04, 0.05), SIDE_ROT + Vector3(8.0, 32.0, 8.0)],
		[1.0, SIDE_POS, SIDE_ROT],
	]


func start(v: WeaponView) -> void:
	stop(v)
	_t = 0.0
	_prev_t = 0.0
	_active = true
	_rig = HandRig.of(v.model) if v.model else null
	if _rig and not _rig.has_hand(&"R"):
		_rig = null


## Every frame the inspect plays, `t` seconds in (the view poses it next frame, in apply).
func play(_v: WeaponView, t: float) -> void:
	_t = t


## The wrist, the thumb, the lamps and the sounds for the trick now (before the cable is laid).
func apply(v: WeaponView) -> void:
	if not _active:
		return
	var t := _t
	var wrist := Vector3.ZERO
	var turn := Vector3.ZERO
	chase = 1.0
	match trick:
		Trick.CORKSCREW:
			# The twirl: the wrist rolls a small circle with the corkscrew.
			var k := WeaponInspect.window(t, SCREW.x, SCREW.x + 0.3) * (1.0 - WeaponInspect.window(t, SCREW.y - 0.2, SCREW.y))
			var a := t * SCREW_SPIN
			turn = Vector3(9.0 * sin(a), 0.0, 9.0 * cos(a)) * k
			wrist = Vector3(0.008 * cos(a), 0.008 * sin(a), 0.0) * k
			# The catch: a dip of the hand as the cable comes round the forearm.
			var caught := WeaponInspect.hump(t, SCREW.y - 0.1, SCREW.y + 0.5)
			turn += Vector3(-16.0, 0.0, 10.0) * caught
			wrist += Vector3(0.0, -0.02, 0.0) * caught
			chase = lerpf(1.0, 3.5, k)
			var dead := t >= DEAD_FROM and t < DEAD_ON
			# The second tap: it flickers before it holds.
			if t >= TAPS[1] and t < DEAD_ON:
				dead = fmod(t * 22.0, 2.0) < 1.0
			_owner.set("dead_lamp", DEAD_LAMP if dead else -1)
		Trick.SKIP:
			var k := WeaponInspect.window(t, SKIP.x - 0.2, SKIP.x + 0.1) * (1.0 - WeaponInspect.window(t, SKIP.y - 0.1, SKIP.y + 0.2))
			var a := _skip_angle(t)
			turn = Vector3(10.0 * cos(a), 0.0, 6.0 * sin(a)) * k
			wrist = Vector3(0.0, 0.012 * cos(a), 0.012 * sin(a)) * k
			chase = 2.0
			_owner.set("gold", t >= SKIP_GOLD)
	v.model.transform = v.rest_transform("Root") * Transform3D(Basis.from_euler(turn * (PI / 180.0)), wrist)
	_hand(t)
	_cues(v, t)
	_prev_t = t


## Lays the cable for the trick now. Returns how fast (1/s) its near and far
## end follow, or Vector2.ZERO while the trick leaves it on the hook.
func lay(rope: StringTheoryRope, anchor: Vector3, down: Vector3, grip: Vector3) -> Vector2:
	if not _active:
		return Vector2.ZERO
	var t := _t
	match trick:
		Trick.CORKSCREW:
			if t < SCREW.x or t >= ARM_UNTIL:
				return Vector2.ZERO
			if t < SCREW.y:
				var open := WeaponInspect.window(t, SCREW.x, SCREW.x + 0.5)
				rope.lay_helix(anchor, SCREW_AXIS.normalized(), t * SCREW_SPIN, SCREW_RADIUS * lerpf(0.5, 1.0, open), SCREW_PITCH)
				return Vector2(26.0, 12.0)
			# Caught: the coils hang over the forearm, behind the grip.
			var back := (grip - anchor).normalized()
			var arm := grip + back * ARM_BACK + down * ARM_DROP
			var across := down.cross(-arm.normalized()).normalized()
			rope.lay_coil(anchor, arm, down, across, -arm.normalized() * 0.09 - down * 0.05, ARM_LEAD, ARM_SHRINK)
			return Vector2(13.0, 7.0)
		Trick.SKIP:
			if t < SKIP.x or t >= SKIP.y:
				return Vector2.ZERO
			rope.lay_skip(anchor, SKIP_FAR, _skip_angle(t), SKIP_LAG)
			return Vector2(30.0, 24.0)
	return Vector2.ZERO


func stop(v: WeaponView) -> void:
	_active = false
	chase = 1.0
	if _owner:
		_owner.set("gold", false)
		_owner.set("dead_lamp", -1)
	if v and v.model:
		v.model.transform = v.rest_transform("Root")
	if _rig:
		_rig.set_pose(&"R", HandRig.Pose.GRIP, 0.1)
		_rig = null


## The skipping rope's turn: two loops from SKIP_START, easing in and out.
static func _skip_angle(t: float) -> float:
	return SKIP_START + TAU * 2.0 * smoothstep(SKIP.x - 0.1, SKIP.y + 0.1, t)


## The thumb lifts off the plug and comes down on it for each tap.
func _hand(t: float) -> void:
	if _rig == null:
		return
	var thumb := 1.0
	if trick == Trick.CORKSCREW:
		for at in TAPS:
			thumb -= 0.75 * WeaponInspect.hump(t, at - 0.16, at + 0.02)
	_rig.set_curl(&"R", &"Thumb", clampf(thumb, 0.0, 1.0))


## Sounds and sparkles as the clock passes their moments.
func _cues(v: WeaponView, t: float) -> void:
	match trick:
		Trick.CORKSCREW:
			if _passed(SCREW.x, t):
				Sfx.play(&"st_windup", -11.0, 1.25)
			if _passed(SCREW.y, t):
				Sfx.play(&"st_slap", -12.0, 1.2)
			if _passed(TAPS[0], t):
				Sfx.play(&"st_tap", -6.0, 1.0)
		Trick.SKIP:
			if _passed(SKIP.x, t):
				Sfx.play(&"st_skip", -7.0, 1.0)
			if _passed(SKIP_GOLD, t) or _passed(SKIP_GOLD + 0.9, t):
				v.spark_burst(Vector3(0.0, 0.0, -0.3), Vector3.UP, SPARKLE, 26, 2.2, 0.8, 0.014)


func _passed(at: float, t: float) -> bool:
	return _prev_t < at and t >= at
