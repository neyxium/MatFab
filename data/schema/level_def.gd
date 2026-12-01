class_name LevelDef extends Resource

enum SchoolType { PRIMARY = 0, SECONDARY = 1 }

@export var title := ""
@export var type: SchoolType = SchoolType.PRIMARY
@export var grade := 1
@export var map_size := Vector2i(40, 30)
@export var ore_patches: Array[OrePatch] = []
@export var goals: Dictionary[int, int] = {}
@export var buildable: Array[BuildingDef] = []
# Goal time v sekundah (0 ce nima goal time)
@export var target_time := 0.0
@export var par_cost := 0
@export var budget := 0
# Shown one step at a time in the tutorial panel; shared steps live in data/tutorial/.
@export var tutorial: Array[TutorialStep] = []

# Progress and world saves store this id; renaming the .tres loses that level's progress and save.
var id: StringName
