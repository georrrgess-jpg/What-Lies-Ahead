extends RefCounted
## Star Turn "new worlds": the left hand comes off the forend and flips the
## clasp on the meridian (Latch); the three rings stop tumbling and fan open
## toward the eye; the sun pulses and each missing planet is born from it as
## a hologram bead that spirals out to its place on its ring and turns to
## glass on a rising chime. Then the rings whirl one full turn, the hand
## presses the clasp shut and goes back to the forend.
##
## Only the missing planets are made, so a partial reload is shorter
## (StarTurnMode.load_time). The rings, planets, sun and clasp are posed by
## the view (StarTurnView.reload_frame); this script keeps the clock and
## moves the hand.

## The clasp's free end on the left arc (model space) and where the hand
## waits while the planets are born: out to the left, lower and nearer the eye.
const LATCH_AT := Vector3(-0.022, 0.098, -0.076)
const WAIT_AT := Vector3(-0.085, 0.045, -0.02)
## Seconds: the hand reaches the clasp, backs off, and comes back to shut it
## this long before the end.
const REACH_TIME := 0.16
const BACK_OFF := 0.2
const SHUT_BEFORE := 0.3
const RETURN_BEFORE := 0.1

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
	_view.reload_frame(v, t, _length, _planets)
	# The hand: to the clasp, off to the side, back to the clasp, home.
	var shut := _length - SHUT_BEFORE
	var home := _length - RETURN_BEFORE
	var away := smoothstep(0.0, REACH_TIME, t) * (1.0 - smoothstep(home, _length, t))
	var aside := smoothstep(REACH_TIME + 0.04, REACH_TIME + 0.04 + BACK_OFF, t) * (1.0 - smoothstep(shut, shut + 0.14, t))
	_view.left_pose(HandRig.Pose.RELAXED if aside > 0.5 else (HandRig.Pose.POINT if t < home else HandRig.Pose.GRIP), 0.12)
	_view.reach(v, LATCH_AT.lerp(WAIT_AT, aside), away)
