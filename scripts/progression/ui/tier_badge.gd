class_name TierBadge
extends RankBadge
## The mastery badge by its old constructor: TierBadge.new(rank, height).
## RankBadge draws it (and the Ascension stars a weapon holds).


func _init(rank_number := 0, height := 64.0) -> void:
	_setup(rank_number, height)
