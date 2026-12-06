class_name ItemView extends Node2D

const RADIUS := 0.3
const FONT_SIZE := 24
const MIN_FONT_SIZE := 6
const TEXT_MAX_WIDTH_RATIO := 1.65
const TEXT_COLOR := Color.WHITE
const TEXT_OUTLINE_COLOR := Color(0, 0, 0, 0.55)
const OUTLINE_COLOR := Color(0, 0, 0, 0.55)
const NEGATIVE_OUTLINE_COLOR := Color("d94f4f")
const FONT := preload("res://assets/fonts/Conthrax-SemiBold.otf")

var sim: Simulation
var clock: SimClock


func show_sim(simulation: Simulation, sim_clock: SimClock) -> void:
	sim = simulation
	clock = sim_clock


static func number_color(value: int) -> Color:
	return Color.from_hsv(fposmod(0.08 + value * 0.17, 1.0), 0.6, 0.78)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	for building in sim.buildings:
		match building.def.behavior:
			BuildingDef.Behavior.CONVEYOR:
				draw_conveyor_number(building)
			BuildingDef.Behavior.PROCESSOR, BuildingDef.Behavior.SPLITTER, BuildingDef.Behavior.MERGER, BuildingDef.Behavior.TUNNEL_IN, BuildingDef.Behavior.TUNNEL_OUT:
				draw_processor_numbers(building)


func draw_conveyor_number(conveyor: BuildingState) -> void:
	if conveyor.inputs[0] == null:
		return
	var progress := ConveyorPath.progress(conveyor.timer, clock.fraction(), conveyor.duration_ticks())
	var local := ConveyorPath.point(ConveyorPath.input_side(sim, conveyor), conveyor.front_side(), progress)
	draw_number(Grid.cell_center(conveyor.origin) + local * Grid.CELL_SIZE, conveyor.inputs[0], 1.0)


# Numbers waiting in a processor's slots sit just inside the port they belong to.
func draw_processor_numbers(processor: BuildingState) -> void:
	for i in processor.def.outputs.size():
		if processor.outputs[i] != null:
			draw_number(port_point(processor, processor.def.outputs[i]), processor.outputs[i], 0.8)
	for i in processor.def.inputs.size():
		var port := processor.def.inputs[i]
		if port.source == PortDef.Source.NEIGHBOR and processor.inputs[i] != null:
			draw_number(port_point(processor, port), processor.inputs[i], 0.65)


func port_point(building: BuildingState, port: PortDef) -> Vector2:
	var center := Grid.cell_center(Ports.world_cell(building, port))
	return center + Vector2(Ports.direction(Ports.world_side(building, port))) * Grid.CELL_SIZE * 0.25


func draw_number(at: Vector2, value: int, scale_factor: float) -> void:
	var radius := RADIUS * Grid.CELL_SIZE * scale_factor
	var outline := NEGATIVE_OUTLINE_COLOR if value < 0 else OUTLINE_COLOR
	draw_circle(at, radius + 2.0, outline)
	draw_circle(at, radius, number_color(value))
	var text := str(value)
	var font_size := maxi(MIN_FONT_SIZE, int(round(FONT_SIZE * scale_factor)))
	var max_width := radius * TEXT_MAX_WIDTH_RATIO
	var text_size := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	if text_size.x > max_width and text_size.x > 0.0:
		font_size = maxi(MIN_FONT_SIZE, int(floor(font_size * max_width / text_size.x)))
		text_size = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		while font_size > MIN_FONT_SIZE and text_size.x > max_width:
			font_size -= 1
			text_size = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline_y := at.y + (FONT.get_ascent(font_size) - FONT.get_descent(font_size)) * 0.5
	var pos := Vector2(at.x - text_size.x * 0.5, baseline_y)
	var outline_size := maxi(1, int(round(font_size * 0.12)))
	draw_string_outline(FONT, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline_size, TEXT_OUTLINE_COLOR)
	draw_string(FONT, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, TEXT_COLOR)
