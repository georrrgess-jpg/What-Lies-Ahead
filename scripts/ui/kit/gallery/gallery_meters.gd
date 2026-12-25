extends KitGalleryPage
## Gallery page: meters and counters. KitMeter empty, part full and full,
## with ticks, milestones, a caption line and a gain chunk; the plain
## progress bar beside it; KitCounter and UiKit.num().

var _gain: KitMeter
var _road: KitMeter
var _tokens: KitCounter
var _xp: KitCounter
var _score: KitCounter


func build() -> void:
	var cols := columns([0, 680])
	_meters(cols[0])
	_counters(cols[1])


func stages() -> PackedStringArray:
	return ["gain", "count"]


## "gain": the pale chunk, then the fill running through two milestones.
## "count": the counters rolling, with the change floating off them.
func stage(stage_name: String) -> void:
	match stage_name:
		"gain":
			_gain.set_gain(0.22, 0.71, 1.2)
			_road.set_gain(0.18, 0.66, 1.2)
			await get_tree().create_timer(0.95).timeout
		"count":
			_tokens.set_value(13590)
			_xp.set_value(1240)
			_score.set_value(78090)
			await get_tree().create_timer(0.3).timeout


func _meters(v: VBoxContainer) -> void:
	v.add_child(UiKit.section("METER", "UiKit.meter(height, colour): an empty meter still reads as a meter"))
	var states := row_in(v, UiKit.GAP_L)
	for entry in [["empty", 0.0], ["a little", 0.04], ["part", 0.45], ["full", 1.0]]:
		var m := UiKit.meter(18.0, UiKit.CYAN)
		m.set_value(entry[1], false)
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(note(entry[0]))
		box.add_child(m)
		states.add_child(box)
	var sizes := row_in(v, UiKit.GAP_L)
	for entry in [[8.0, UiKit.GREEN], [12.0, UiKit.PINK], [18.0, UiKit.AMBER], [26.0, UiKit.PURPLE.lightened(0.25)]]:
		var m := UiKit.meter(entry[0], entry[1])
		m.set_value(0.62, false)
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(note("%d px" % entry[0]))
		box.add_child(m)
		sizes.add_child(box)
	v.add_child(UiKit.section("CAPTION AND TICKS", "set_text(left, right), set_segments(n)"))
	var level := UiKit.meter(18.0, UiKit.AMBER)
	level.set_text("LEVEL 62", "1,240 / 3,000 XP")
	level.set_value(0.41, false)
	v.add_child(level)
	var rank := UiKit.meter(18.0, UiKit.CYAN)
	rank.set_text("RANK 7 OF 10", "MASTERY")
	rank.set_segments(10)
	rank.set_value(0.7, false)
	v.add_child(rank)
	v.add_child(UiKit.section("MILESTONES", "set_milestones([{at, icon, tip}]): lit once the fill reaches them"))
	var track := UiKit.meter(18.0, UiKit.PINK)
	track.set_text("WEEKLY GOALS", "6 / 12")
	track.set_milestones([
		{"at": 0.25, "icon": &"icon_spark", "tip": "3 goals: 500 Tokens"},
		{"at": 0.5, "icon": &"icon_gift", "tip": "6 goals: a capsule"},
		{"at": 0.75, "icon": &"icon_spark", "tip": "9 goals: 1,500 Tokens"},
		{"at": 1.0, "icon": &"icon_gift", "tip": "12 goals: a Legendary capsule"},
	])
	track.set_value(0.5, false)
	v.add_child(track)
	_road = UiKit.meter(14.0, UiKit.GREEN)
	_road.set_milestones([{"at": 0.2}, {"at": 0.4}, {"at": 0.6}, {"at": 0.8}, {"at": 1.0, "icon": &"icon_lock", "reached": false}])
	_road.set_value(0.66, false)
	v.add_child(_road)
	v.add_child(UiKit.section("GAIN", "set_gain(from, to): what this run added shows pale, then fills in"))
	_gain = UiKit.meter(22.0, UiKit.AMBER)
	_gain.set_text("LEVEL 62", "+1,470 XP")
	_gain.set_milestones([{"at": 0.5, "icon": &"icon_gift"}, {"at": 1.0, "icon": &"icon_gift"}])
	_gain.set_value(0.71, false)
	v.add_child(_gain)
	v.add_child(UiKit.section("PLAIN BAR", "UiKit.progress(): the simple bar, for stat rows"))
	v.add_child(UiKit.progress(0.45, 18.0, UiKit.AMBER))


func _counters(v: VBoxContainer) -> void:
	v.add_child(UiKit.section("COUNTER", "UiKit.counter(size, colour, icon)"))
	var board := UiKit.signboard()
	v.add_child(board)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiKit.GAP_M)
	board.add_child(col)
	_tokens = UiKit.counter(UiKit.SIZE_TITLE, Wallet.COLOR, &"icon_spark")
	_tokens.set_value(12340, false)
	sample(col, "tokens, 64 px", _tokens)
	_xp = UiKit.counter(UiKit.SIZE_HEADING, UiKit.CREAM)
	_xp.suffix = " XP"
	_xp.set_value(790, false)
	sample(col, "suffix \" XP\", 44 px", _xp)
	_score = UiKit.counter(UiKit.SIZE_LABEL, UiKit.CYAN)
	_score.prefix = "SCORE  "
	_score.set_value(0, false)
	sample(col, "prefix, 26 px", _score)
	v.add_child(note("set_value(n) rolls with ticks, floats the change (+1,250, or a loss in red) and lands with a pop. The row keeps the width of the wider figure while it rolls."))
	v.add_child(UiKit.section("NUMBERS", "UiKit.num(n)"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UiKit.GAP_XL)
	v.add_child(grid)
	for n in [7, 1250, 98000, 1234567, -450]:
		grid.add_child(UiKit.label("num(%d)" % n, UiKit.SIZE_SMALL, UiKit.MUTED))
		grid.add_child(UiKit.label(UiKit.num(n), UiKit.SIZE_LABEL, UiKit.CREAM, true))
