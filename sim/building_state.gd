class_name BuildingState extends RefCounted

var def: BuildingDef
var origin: Vector2i
var rotation: int
# One slot per port, each an int or null. A conveyor has one input slot and no ports.
var inputs: Array = []
var outputs: Array = []
var timer := 0
var stuck := false
var next_output := 0
var output_ticks: Array[int] = []


func _init(building_def: BuildingDef, at: Vector2i, quarter_turns: int) -> void:
	def = building_def
	origin = at
	rotation = posmod(quarter_turns, 4)
	inputs.resize(1 if def.behavior == BuildingDef.Behavior.CONVEYOR else def.inputs.size())
	outputs.resize(def.outputs.size())


func size() -> Vector2i:
	return Ports.rotated_size(def.size, rotation)


func covered_cells() -> Array[Vector2i]:
	return Ports.covered_cells(def.size, origin, rotation)


func front_side() -> int:
	return Ports.rotate_side(PortDef.Side.UP, rotation)


func duration_ticks() -> int:
	return Simulation.ticks_for(def.duration)


func record_output(tick: int, window_ticks := Simulation.THROUGHPUT_WINDOW_TICKS) -> void:
	output_ticks.append(tick)
	_prune_output_ticks(tick, window_ticks)


func throughput_per_second(current_tick: int, window_ticks := Simulation.THROUGHPUT_WINDOW_TICKS) -> float:
	_prune_output_ticks(current_tick, window_ticks)
	if window_ticks <= 0:
		return 0.0
	return float(output_ticks.size()) * Simulation.TICKS_PER_SECOND / float(window_ticks)


func _prune_output_ticks(current_tick: int, window_ticks: int) -> void:
	var cutoff := current_tick - window_ticks
	while not output_ticks.is_empty() and output_ticks[0] <= cutoff:
		output_ticks.pop_front()
