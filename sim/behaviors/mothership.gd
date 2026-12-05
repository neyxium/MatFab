class_name MothershipBehavior extends Behavior


func accept(building: BuildingState, _cell: Vector2i, _side: int, number: int) -> bool:
	if sim().tracker != null:
		sim().tracker.receive(number)
	building.record_output(sim().tick_count)
	return true
