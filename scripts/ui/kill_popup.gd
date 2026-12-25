class_name KillPopup
extends Node3D
## Floating reward above a defeated zombie: the score the kill was worth in
## big arcade digits, a flavour line above it (HEADSHOT, COMBO x1.4) and the
## tickets it paid as a small line below. The score pops first, the other
## lines snap in after it, and the popup drifts up and to one side before it
## shrinks away. A kill made with a weapon that holds Ascension stars wears
## one gold star before the score (prismatic for an All-Time Great). Popups
## are pooled, so kills don't allocate (and re-rasterise) fresh text objects.

const RISE := 0.9
const LIFE := 0.95
const FADE := 0.3
## Sideways drift (metres) of a popup as it rises.
const DRIFT := 0.22
const SCORE_COLOR := Color(1.0, 0.8, 0.25)
const TICKET_COLOR := Color(1.0, 0.95, 0.85)
const OUTLINE := Color(0.12, 0.05, 0.2)
## The Ascension star: its texture's size, its height in metres and the gap to the score.
const STAR_PIXELS := 64
const STAR_HEIGHT := 0.36
const STAR_GAP := 0.06
const POINTS_SIZE := 104
const POINTS_PIXEL := 0.0046

static var _pool: Array = []

var _flavour: Label3D
var _points: Label3D
var _tickets: Label3D
var _star: Sprite3D
var _tween: Tween


## Shows a popup at `at` (world space) under `parent`. `star`: 0 none, 1 the
## gold Ascension star before the score, 2 the prismatic one.
static func spawn(parent: Node, at: Vector3, points: int, tickets: int, flavour := "", flavour_color := Color.WHITE, star := 0) -> KillPopup:
	if parent == null or not parent.is_inside_tree():
		return null
	var popup: KillPopup = null
	while not _pool.is_empty() and popup == null:
		# The pool outlives the level (Retry frees the old popups), so check first.
		var candidate = _pool.pop_back()
		if is_instance_valid(candidate) and candidate.is_inside_tree():
			popup = candidate
	if popup == null:
		popup = KillPopup.new()
	if popup.get_parent() != parent:
		if popup.get_parent():
			popup.get_parent().remove_child(popup)
		parent.add_child(popup)
	popup._play(at, points, tickets, flavour, flavour_color, star)
	return popup


## Rasterises every glyph the popups use, at their sizes, while the level is
## still black behind its fade-in (the first kill would hitch otherwise).
static func warm_up(parent: Node, at: Vector3) -> void:
	# The star's two textures are drawn here too, if any weapon holds a star.
	var star := 1 if Mastery.total_stars() > 0 else 0
	if star > 0:
		StarRow.texture(STAR_PIXELS, true)
	var popup := spawn(parent, at, 1234567890, 1234567890, "HEADSHOT COMBO x.", Color.WHITE, star)
	if popup:
		popup._tween.kill()
		popup._tween = popup.create_tween()
		popup._tween.tween_interval(0.1)
		popup._tween.tween_callback(popup._release)


func _init() -> void:
	_flavour = _label(64, 0.0036, 0.44)
	_points = _label(POINTS_SIZE, POINTS_PIXEL, 0.0)
	_tickets = _label(56, 0.0032, -0.36)
	_star = Sprite3D.new()
	_star.pixel_size = STAR_HEIGHT / STAR_PIXELS
	_star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_star.no_depth_test = true
	_star.shaded = false
	_star.render_priority = 10
	_star.visible = false
	add_child(_star)


func _label(font_size: int, pixel: float, height: float) -> Label3D:
	var l := Label3D.new()
	l.font = UiKit.display_font()
	l.font_size = font_size
	l.pixel_size = pixel
	l.outline_size = int(font_size * 0.24)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.render_priority = 10
	l.outline_render_priority = 9
	l.position.y = height
	add_child(l)
	return l


func _play(at: Vector3, points: int, tickets: int, flavour: String, flavour_color: Color, star := 0) -> void:
	visible = true
	_points.text = "+%d" % points
	_star.visible = star > 0
	if star > 0:
		_star.texture = StarRow.texture(STAR_PIXELS, star > 1)
		# Before the score as the player sees it: the popup turns to face the camera.
		var camera := get_viewport().get_camera_3d()
		if camera:
			global_rotation = Vector3(0.0, camera.global_rotation.y, 0.0)
		var width := UiKit.display_font().get_string_size(_points.text, HORIZONTAL_ALIGNMENT_LEFT, -1, POINTS_SIZE).x * POINTS_PIXEL
		_star.position = Vector3(-(width + STAR_HEIGHT) * 0.5 - STAR_GAP, 0.01, 0.0)
	_flavour.text = flavour
	_flavour.visible = flavour != ""
	_tickets.text = "+%d TICKETS" % tickets
	_tickets.visible = tickets > 0
	_set_colors(SCORE_COLOR, flavour_color, 1.0)
	global_position = at
	# Bigger rewards pop bigger (a 600-point headshot reads from across the pier).
	var size := clampf(0.9 + points / 1200.0, 0.9, 1.45)
	scale = Vector3.ONE * size * 0.3
	# The lines arrive one after another: score, then flavour, then tickets.
	_flavour.scale = Vector3.ONE * 0.01
	_tickets.scale = Vector3.ONE * 0.01
	# Each popup drifts its own way, so the rewards of a multi-kill fan out.
	var drift := Vector3(DRIFT, 0.0, 0.0).rotated(Vector3.UP, randf() * TAU)
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "scale", Vector3.ONE * size, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_flavour, "scale", Vector3.ONE, 0.16).set_delay(0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_tickets, "scale", Vector3.ONE, 0.16).set_delay(0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "global_position", at + Vector3.UP * RISE + drift, LIFE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(func(a: float): _set_colors(SCORE_COLOR, flavour_color, a), 1.0, 0.0, FADE).set_delay(LIFE - FADE)
	_tween.tween_property(self, "scale", Vector3.ONE * size * 0.8, FADE).set_delay(LIFE - FADE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(_release)


func _set_colors(score_color: Color, flavour_color: Color, alpha: float) -> void:
	_points.modulate = Color(score_color, alpha)
	_flavour.modulate = Color(flavour_color, alpha)
	_tickets.modulate = Color(TICKET_COLOR, alpha * 0.85)
	_star.modulate = Color(1, 1, 1, alpha)
	_points.outline_modulate = Color(OUTLINE, alpha)
	_flavour.outline_modulate = Color(OUTLINE, alpha)
	_tickets.outline_modulate = Color(OUTLINE, alpha)


func _release() -> void:
	visible = false
	_pool.append(self)
