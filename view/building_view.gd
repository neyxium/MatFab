class_name BuildingView extends Node2D

const FILL_COLOR := Color("3c4a63")
const BORDER_COLOR := Color("8fa3c7")
const SYMBOL_COLOR := Color.WHITE
const SYMBOL_FONT_SIZE := 34
const FONT := preload("res://assets/fonts/Conthrax-SemiBold.otf")

const BELT_STRAIGHT := preload("res://assets/real/belt_gor_dol.png")
const BELT_TURN_RIGHT := preload("res://assets/real/belt_zavoj_desno.png")
const BELT_TURN_LEFT := preload("res://assets/real/belt_zavoj_levo.png")
const PORT_COLOR := Color("f0c35a")
const GOAL_RADIUS := 0.62
const GOAL_FONT_SIZE := 72
const GOAL_PROGRESS_FONT_SIZE := 34
const STUCK_COLOR := Color("e5484d")
const STUCK_FONT_SIZE := 26
const INFIX: Dictionary[StringName, String] = {
	&"sum": "+", &"subtract": "−", &"multiply": "·", &"divide": ":", &"modulo": "mod", &"power": "^",
	&"divide_with_remainder": ":",
}

var sim: Simulation


func show_sim(simulation: Simulation) -> void:
	sim = simulation


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	for building in sim.buildings:
		if building.def.behavior == BuildingDef.Behavior.CONVEYOR:
			draw_conveyor(building.origin, ConveyorPath.input_side(sim, building), building.front_side(), 1.0)
		elif building.def.behavior == BuildingDef.Behavior.MOTHERSHIP and sim.tracker != null and not sim.tracker.goals.is_empty() and not sim.tracker.is_complete():
			draw_mothership_goal(building)
		else:
			draw_placeholder(building.def, building.origin, building.rotation, 1.0)
			if building.stuck:
				draw_stuck(building)


func draw_placeholder(def: BuildingDef, origin: Vector2i, rotation: int, alpha: float, tint := Color.WHITE) -> void:
	var size := Ports.rotated_size(def.size, rotation)
	if def.sprite != null:
		draw_sprite(def, Grid.cells_rect(origin, size).get_center(), rotation, Color(tint, alpha))
	else:
		var rect := Grid.cells_rect(origin, size).grow(-4)
		draw_rect(rect, FILL_COLOR * tint * Color(1, 1, 1, alpha))
		draw_rect(rect, BORDER_COLOR * tint * Color(1, 1, 1, alpha), false, 3.0)
		var font_size := SYMBOL_FONT_SIZE * mini(size.x, size.y)
		var baseline := rect.position + Vector2(0, rect.size.y * 0.5 + font_size * 0.35)
		draw_string(FONT, baseline, def.symbol, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, Color(SYMBOL_COLOR, alpha))
	var probe := BuildingState.new(def, origin, rotation)
	for port in def.inputs:
		if port.source == PortDef.Source.NEIGHBOR:
			draw_port_mark(Ports.world_cell(probe, port), Ports.world_side(probe, port), false, alpha)
	for port in def.outputs:
		draw_port_mark(Ports.world_cell(probe, port), Ports.world_side(probe, port), true, alpha)


func draw_stuck(building: BuildingState) -> void:
	var rect := Grid.cells_rect(building.origin, building.size()).grow(-4)
	draw_rect(rect, Color(STUCK_COLOR, 0.35))
	draw_rect(rect, STUCK_COLOR, false, 4.0)
	var inset := rect.grow(-rect.size.length() * 0.12)
	draw_line(inset.position, inset.end, STUCK_COLOR, 6.0)
	draw_line(Vector2(inset.end.x, inset.position.y), Vector2(inset.position.x, inset.end.y), STUCK_COLOR, 6.0)
	var text := stuck_text(building)
	var baseline := Vector2(rect.position.x - Grid.CELL_SIZE, rect.position.y - 10)
	draw_string_outline(FONT, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + Grid.CELL_SIZE * 2, STUCK_FONT_SIZE, 6, Color.BLACK)
	draw_string(FONT, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + Grid.CELL_SIZE * 2, STUCK_FONT_SIZE, STUCK_COLOR)


static func stuck_text(building: BuildingState) -> String:
	var values := building.inputs.map(func(n: Variant) -> String: return str(n))
	if values.size() == 2 and INFIX.has(building.def.operation):
		return "%s %s %s ✕" % [values[0], INFIX[building.def.operation], values[1]]
	return "%s(%s) ✕" % [building.def.display_name, ", ".join(values)]


# A small triangle on the port edge, pointing out of the building for outputs and into it for inputs.
func draw_port_mark(cell: Vector2i, side: int, outward: bool, alpha: float) -> void:
	var center := Grid.cell_center(cell)
	var direction := Vector2(Ports.direction(side))
	var edge := center + direction * Grid.CELL_SIZE * 0.5
	var across := direction.orthogonal() * Grid.CELL_SIZE * 0.14
	var depth := direction * Grid.CELL_SIZE * 0.16 * (1.0 if outward else -1.0)
	var base := edge - depth * 0.5
	draw_colored_polygon(PackedVector2Array([base + across, base - across, base + depth]), Color(PORT_COLOR, alpha))


func draw_sprite(def: BuildingDef, center: Vector2, rotation: int, color: Color) -> void:
	var footprint := Vector2(def.size * Grid.CELL_SIZE)
	if def.sprite_turns % 2 == 1:
		footprint = Vector2(footprint.y, footprint.x)
	var texture_size := def.sprite.get_size()
	var fit := minf(footprint.x / texture_size.x, footprint.y / texture_size.y)
	draw_turned_texture(def.sprite, center, texture_size * fit, rotation + def.sprite_turns, color)


func draw_turned_texture(texture: Texture2D, center: Vector2, size: Vector2, quarter_turns: int, color: Color) -> void:
	draw_set_transform(center, quarter_turns * PI / 2.0)
	draw_texture_rect(texture, Rect2(-size / 2.0, size), false, color)
	draw_set_transform(Vector2.ZERO)


func draw_conveyor(cell: Vector2i, input_side: int, front_side: int, alpha: float, tint := Color.WHITE) -> void:
	var texture := BELT_STRAIGHT
	var art_front := PortDef.Side.UP
	match posmod(input_side - front_side, 4):
		1:
			texture = BELT_TURN_RIGHT
			art_front = PortDef.Side.RIGHT
		3:
			texture = BELT_TURN_LEFT
			art_front = PortDef.Side.LEFT
	var size := Vector2.ONE * Grid.CELL_SIZE
	draw_turned_texture(texture, Grid.cell_center(cell), size, front_side - art_front, Color(tint, alpha))


# The mothership shows the one number it asks for now, big, with how many of it have arrived.
func draw_mothership_goal(mothership: BuildingState) -> void:
	var rect := Grid.cells_rect(mothership.origin, mothership.size()).grow(-4)
	draw_rect(rect, FILL_COLOR)
	draw_rect(rect, BORDER_COLOR, false, 3.0)
	var goal := sim.tracker.current_goal()
	var center := rect.get_center() - Vector2(0, rect.size.y * 0.1)
	var radius := GOAL_RADIUS * Grid.CELL_SIZE
	draw_circle(center, radius + 3.0, Color(0, 0, 0, 0.55))
	draw_circle(center, radius, ItemView.number_color(goal))
	var font := FONT
	var text := str(goal)
	var font_size := GOAL_FONT_SIZE
	var max_width := radius * 1.75
	var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if text_width > max_width:
		font_size = int(font_size * max_width / text_width)
	draw_string(font, center + Vector2(-radius, font_size * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, font_size, SYMBOL_COLOR)
	var progress := "%d / %d" % [sim.tracker.progress(goal), sim.tracker.goals[goal]]
	var progress_baseline := Vector2(rect.position.x, rect.end.y - rect.size.y * 0.1)
	draw_string(font, progress_baseline, progress, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, GOAL_PROGRESS_FONT_SIZE, SYMBOL_COLOR)
