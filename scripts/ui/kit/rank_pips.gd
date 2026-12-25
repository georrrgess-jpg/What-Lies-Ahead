class_name RankPips
extends RefCounted
## The mastery meter in one flat colour: the earned pips filled, the next one
## filled as far as its progress, the rest empty. The meter itself is
## TierMeter (scripts/progression/ui/tier_meter.gd), which also draws the
## tier colours and the Ascension laps; this keeps the old constructor.
##
##   var pips := RankPips.make(UiKit.AMBER)
##   pips.set_ranks(2, 10, 0.4)       # two earned, 40% into the third

const HEIGHT := 18.0


static func make(fill_color := UiKit.AMBER) -> TierMeter:
	var meter := TierMeter.make(10, HEIGHT)
	meter.set_tiers(false, fill_color)
	return meter
