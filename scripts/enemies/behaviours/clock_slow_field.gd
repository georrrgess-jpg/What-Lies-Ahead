class_name ClockSlowField
extends CanvasLayer
## Slowed time on the player (the Timekeeper's rings): while it lasts the
## player walks and sprints at `factor` x speed and a tint creeps in at the
## screen's edges. A second hit refreshes it (it never stacks). It restores the
## speeds when it ends or leaves the tree (death, retry, the end of the run).

const FADE := 0.25

var _player: Player
var _factor := 1.0
var _left := 0.0
var _speeds := Vector2.ZERO
var _rect: ColorRect
var _mat: ShaderMaterial

static var _shader: Shader


## Slows `player` to `factor` for `seconds` (or refreshes the slow already on).
static func apply(player: Player, factor: float, seconds: float, tint: Color) -> void:
	for child in player.get_children():
		if child is ClockSlowField:
			(child as ClockSlowField)._left = maxf((child as ClockSlowField)._left, seconds)
			return
	var field := ClockSlowField.new()
	field._player = player
	field._factor = factor
	field._left = seconds
	field._speeds = Vector2(player.walk_speed, player.sprint_speed)
	field.layer = 5
	field._build(tint)
	player.add_child(field)
	player.walk_speed *= factor
	player.sprint_speed *= factor


func _build(tint: Color) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """shader_type canvas_item;
uniform vec4 tint : source_color;
uniform float level = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = max(abs(p.x), abs(p.y) * 0.85) + 0.05 * sin(atan(p.y, p.x) * 12.0 + TIME * 3.0);
	COLOR = vec4(tint.rgb, tint.a * smoothstep(0.72, 1.05, d) * level);
}
"""
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.set_shader_parameter("tint", Color(tint, 0.75))
	_rect.material = _mat
	add_child(_rect)


func _process(delta: float) -> void:
	_left -= delta
	_mat.set_shader_parameter("level", clampf(minf(_left, 1.0) / FADE, 0.0, 1.0))
	if _left <= 0.0:
		queue_free()


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.walk_speed = _speeds.x
		_player.sprint_speed = _speeds.y
