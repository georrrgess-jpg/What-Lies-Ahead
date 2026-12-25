extends RefCounted
## Star Turn "new worlds": the rifle is canted to bring the armillary and its
## left flank round to the eye; the left hand lets go of the forend, comes
## back along the rifle's left side, palm up, and flicks the clasp on the
## meridian (Latch) open with its forefinger. The three rings stop tumbling
## and fan open toward the eye; the sun pulses and each missing planet is
## born from it as a hologram bead that spirals out to its place on its ring
## and turns to glass on a rising chime, while the hand waits open beside the
## cage. Then the hand goes back to the forend, the rings whirl one full
## turn, the clasp snaps shut and the rifle rolls level.
##
## Only the missing planets are made, so a partial reload is shorter
## (StarTurnMode.load_time). The rings, planets, sun and clasp are posed by
## the view (StarTurnView.reload_frame); this script keeps the clock, cants
## the rifle and moves the hand.

## The rifle canted (model root): lift of the muzzle, turn in, roll of its top
## away to the right (degrees), and a shift up and in (model units).
const ROLL := Vector3(8.0, 7.0, -20.0)
const SHIFT := Vector3(-0.03, 0.045, -0.02)
## The clasp's free end on the left arc (model space), where the forefinger
## touches it; where the fingers point and the back of the hand faces as it
## does (the palm up, the finger in from the left: the arm is one rigid piece
## and this keeps its forearm running back, down and out to the left elbow);
## and where the fingertip waits while the planets are born: out to the
## left, lower and nearer the eye.
const LATCH_AT := Vector3(-0.0205, 0.0975, -0.075)
const FINGERS := Vector3(0.895, 0.405, -0.186)
const BACK := Vector3(0.436, -0.882, 0.179)
const WAIT_BY := Vector3(-0.055, -0.035, 0.03)
## How far the hand swings out and down on its way between the forend and the
## cage, so it clears the collar and the cage instead of passing through them.
const ARC := Vector3(-0.05, -0.045, 0.0)
## Seconds the fingers take to open off the forend before the hand moves, and
## the hand takes to come home at the end.
const LET_GO := 0.08
const HOME_TIME := 0.26

var _v: WeaponView
var _view: StarTurnView
var _planets := 6
var _length := 2.4


func play(v: WeaponView, d: float) -> void:
	_v = v
	var c: WeaponController = v.player.weapons if v.player and v.player.weapons and v.player.weapons.current == v.data else null
	_planets = maxi(1, StarTurnMode.planets_to_load(v.data, c))
	# The timeline is the reload's own length (`d` is that too in play; a
	# contact sheet passes 1 s and only reads the fractions).
	_length = StarTurnMode.load_time(v.data, _planets)
	_view = v.model.get_meta(&"star_turn_view", null) as StarTurnView
	v.drive(d, _frame)


## One frame of the reload, `k` 0-1 through it.
func _frame(k: float) -> void:
	var v := _v
	if v == null or not is_instance_valid(v.model) or _view == null:
		return
	var t := k * _length
	var opened := StarTurnView.open_time(_length)
	var close_at := _length - StarTurnView.close_time(_length)
	# The roll over and back.
	var roll := smoothstep(0.0, opened * 0.85, t) * (1.0 - smoothstep(close_at + 0.05, _length - 0.04, t))
	v.model.transform = v.rest_transform("Root") * Transform3D(Basis.from_euler(ROLL * roll * (PI / 180.0)), SHIFT * roll)
	_view.reload_frame(v, t, _length, _planets)
	# The hand: its fingers open, it swings round to the clasp and flicks it,
	# waits open beside the cage, and goes home as the rings whirl shut.
	var hold := smoothstep(LET_GO, opened * 0.66, t) * (1.0 - smoothstep(close_at - 0.06, close_at - 0.06 + HOME_TIME, t))
	var aside := smoothstep(opened * 0.95, opened + 0.28, t)
	var pose := HandRig.Pose.GRIP
	if t < close_at - 0.06 + HOME_TIME:
		pose = HandRig.Pose.OPEN
		if hold > 0.3:
			pose = HandRig.Pose.RELAXED if aside > 0.5 else HandRig.Pose.POINT
	_view.left_pose(pose, 0.1)
	_view.place_left(v, LATCH_AT + WAIT_BY * aside, FINGERS, BACK, hold, ARC)
