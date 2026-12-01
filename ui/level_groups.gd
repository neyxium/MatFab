class_name LevelGroups extends RefCounted

# Buttons on the left of the level map, top to bottom.
const TUTORIAL := &"tutorial"
const SANDBOX := &"sandbox"
const PRIMARY := &"primary"
const SECONDARY := &"secondary"
const CATEGORY_TITLES: Dictionary[StringName, String] = {
	TUTORIAL: "Navodila",
	SANDBOX: "Peskovnik",
	PRIMARY: "Osnovna šola",
	SECONDARY: "Srednja šola",
}


# Grade 0 holds the tutorial and the sandbox (the one without goals); the rest go by school type.
static func category(level: LevelDef) -> StringName:
	if level.grade == 0:
		return SANDBOX if level.goals.is_empty() else TUTORIAL
	return SECONDARY if level.type == LevelDef.SchoolType.SECONDARY else PRIMARY


# Levels under each grade, grades ascending; each grade keeps the order it was given (file-name order).
static func by_grade(levels: Array[LevelDef]) -> Dictionary[int, Array]:
	var groups: Dictionary[int, Array] = {}
	for level in levels:
		if not groups.has(level.grade):
			groups[level.grade] = []
		groups[level.grade].append(level)
	groups.sort()
	return groups


# Grade 0 holds the tutorial level, which comes before every grade. High-school levels share one title.
static func grade_title(grade: int, type: LevelDef.SchoolType = LevelDef.SchoolType.PRIMARY) -> String:
	if type == LevelDef.SchoolType.SECONDARY:
		return "Srednja šola"
	return "Navodila" if grade == 0 else "%d. razred" % grade
