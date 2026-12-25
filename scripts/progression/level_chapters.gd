class_name LevelChapters
extends RefCounted
## The level road in chapters of ten levels, each with a name: the Career
## page shows one chapter at a time. Chapter 0 is levels 1-10, the last one
## ends at Progression.MAX_LEVEL.

## Levels per chapter.
const SIZE := 10
## Chapter names, first to last.
const NAMES: PackedStringArray = [
	"Opening Day", "Penny Arcade", "Sideshow Alley", "Grand Parade", "Main Event",
	"Midnight Midway", "Funhouse", "Thrill Ride", "Fireworks Finale", "Century Club",
]


static func count() -> int:
	return ceili(float(Progression.MAX_LEVEL) / SIZE)


## The chapter that holds `lvl`.
static func of_level(lvl: int) -> int:
	return clampi((lvl - 1) / SIZE, 0, count() - 1)


static func first_level(chapter: int) -> int:
	return chapter * SIZE + 1


static func last_level(chapter: int) -> int:
	return mini((chapter + 1) * SIZE, Progression.MAX_LEVEL)


static func title(chapter: int) -> String:
	return NAMES[chapter] if chapter >= 0 and chapter < NAMES.size() else "Chapter %d" % (chapter + 1)


## "51-60".
static func range_text(chapter: int) -> String:
	return "%d-%d" % [first_level(chapter), last_level(chapter)]
