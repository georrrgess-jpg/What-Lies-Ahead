class_name LevelEmblem
extends Control
## The level badge for the run screens (HUD, results, level-up toast): the
## same shield as LevelBadge, drawn through it, showing whatever level it is
## given and flashing when asked to.

var level := 1:
	set(v):
		level = v
		_refresh()
## 0-1 white flash, set to 1 on a level-up and faded out here.
var flash := 0.0:
	set(v):
		flash = v
		_refresh()

var _time := 0.0


func _init(lvl := 1, height := 64.0) -> void:
	level = lvl
	custom_minimum_size = Vector2(height * 0.9, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	flash = maxf(0.0, flash - delta * 1.4)


func _draw() -> void:
	LevelBadge.draw_on(self, Rect2(Vector2.ZERO, size), level, _time, flash)


## Redraws, and keeps running only while something moves.
func _refresh() -> void:
	set_process(flash > 0.0 or LevelBadge.animated(level))
	queue_redraw()
