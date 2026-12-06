class_name BuildTool extends ToolState

const SHORTCUT_PREFIX := "build_"

var _shortcut_calls: Dictionary[StringName, Callable] = {}


# Every Input Map action named build_<function> calls that function; a trailing number becomes its argument.
func _ready() -> void:
	for action in InputMap.get_actions():
		if String(action).begins_with(SHORTCUT_PREFIX):
			_shortcut_calls[action] = _call_for(String(action).trim_prefix(SHORTCUT_PREFIX))


func _shortcut_input(event: InputEvent) -> void:
	if sim == null:
		return
	for action in _shortcut_calls:
		# exact_match: with false, Shift+R also fires build_rotate_cw.
		if event.is_action_pressed(action, false, true):
			get_viewport().set_input_as_handled()
			_shortcut_calls[action].call()
			return


func _call_for(shortcut: String) -> Callable:
	var head_and_number := shortcut.rsplit("_", true, 1)
	var has_number := head_and_number.size() == 2 and head_and_number[1].is_valid_int()
	var function_name := head_and_number[0] if has_number else shortcut
	if not has_method(function_name):
		push_error("Input Map action build_%s has no function %s in build_tool.gd" % [shortcut, function_name])
	var function_call := Callable(self, function_name)
	return function_call.bind(head_and_number[1].to_int()) if has_number else function_call


func pipette() -> void:
	var pointer := get_viewport().get_mouse_position()
	pipette_at(Grid.world_to_cell(camera_rig.screen_to_world(pointer)))


func flip_conveyors() -> void:
	set_toggle(&"conveyors_flipped", not conveyors_flipped)


func show_sim(simulation: Simulation, buildable_defs: Array[BuildingDef]) -> void:
	sim = simulation
	buildable = buildable_defs
	history = EditHistory.new()
	clear_inspection()
	drop_tool()


func select_def(def: BuildingDef) -> void:
	cancel_gesture()
	clear_inspection()
	preview_path_cells.clear()
	tool_def = def
	mode = Mode.BUILD
	preview_cell = view_center_cell()
	state_changed.emit()


func drop_tool() -> void:
	cancel_gesture()
	preview_path_cells.clear()
	tool_def = null
	blueprint = null
	mode = Mode.NONE
	state_changed.emit()


# Drops the tool or the selection; false when there was neither, which lets back open the pause menu.
func cancel() -> bool:
	if has_selection():
		cancel_gesture()
		clear_selection()
		return true
	if mode != Mode.NONE:
		drop_tool()
		return true
	return false


func use_selector() -> void:
	cancel_gesture()
	clear_inspection()
	preview_path_cells.clear()
	tool_def = null
	mode = Mode.SELECT
	state_changed.emit()


func clear_selection() -> void:
	selection = Rect2i()
	state_changed.emit()


func delete_selection() -> void:
	RecordedEdits.remove_all(sim, history, selected_buildings())
	clear_selection()


func copy() -> void:
	if not has_selection():
		return
	var captured := Blueprint.capture(sim, selection)
	if not captured.is_empty():
		clipboard = captured
	state_changed.emit()


func cut() -> void:
	copy()
	delete_selection()


func paste() -> void:
	if clipboard == null:
		return
	cancel_gesture()
	clear_inspection()
	preview_path_cells.clear()
	tool_def = null
	blueprint = clipboard
	mode = Mode.BLUEPRINT
	preview_cell = view_center_cell()
	state_changed.emit()


func use_eraser() -> void:
	cancel_gesture()
	clear_inspection()
	preview_path_cells.clear()
	tool_def = null
	mode = Mode.ERASE
	state_changed.emit()


# Slots count from 1, as on the toolbar; selecting the active slot drops the tool.
func select_slot(slot: int) -> void:
	if slot < 1 or slot > buildable.size():
		return
	var def := buildable[slot - 1]
	if tool_def == def:
		drop_tool()
	else:
		select_def(def)


func run_command(command: StringName) -> void:
	if has_method(command):
		call(command)


func set_toggle(property: StringName, on: bool) -> void:
	set(property, on)
	state_changed.emit()


func rotate_cw() -> void:
	rotate_tool(1)


func rotate_ccw() -> void:
	rotate_tool(3)


func rotate_tool(quarter_turns: int) -> void:
	if mode == Mode.BLUEPRINT:
		for turn in quarter_turns:
			blueprint = blueprint.rotated_cw()
		if gesture_active:
			refresh_ghosts()
		state_changed.emit()
		return
	if not has_tool():
		return
	if is_conveyor_tool() and preview_path_cells.size() > 1:
		conveyors_flipped = not conveyors_flipped
		state_changed.emit()
		return
	rotations[tool_def.id] = posmod(tool_rotation() + quarter_turns, 4)
	if gesture_active:
		refresh_ghosts()
	rotated.emit()
	state_changed.emit()


func center_camera() -> void:
	var mothership := sim.building_at(Vector2i.ZERO)
	camera_rig.home = Grid.cells_rect(mothership.origin, mothership.size()).get_center()
	camera_rig.center_on(camera_rig.home)
	state_changed.emit()


func pipette_at(cell: Vector2i) -> void:
	var picked := Pipette.pick(sim, cell, buildable)
	if picked == null:
		return
	if picked.rotation != Pipette.KEEP_ROTATION:
		rotations[picked.def_id] = picked.rotation
	select_def(sim.defs[picked.def_id])


func press(cell: Vector2i) -> void:
	if mode == Mode.NONE:
		return
	gesture_active = true
	drag_cells = [cell]
	refresh_ghosts()


func drag_to(cell: Vector2i) -> void:
	if not gesture_active or cell == drag_cells.back():
		return
	drag_cells.append_array(DragPath.cells_between(drag_cells.back(), cell))
	refresh_ghosts()


func release() -> void:
	if not gesture_active:
		return
	if mode == Mode.ERASE:
		RecordedEdits.remove_all(sim, history, erase_marks)
		cancel_gesture()
		return
	if mode == Mode.SELECT:
		cancel_gesture()
		state_changed.emit()
		return
	if mode == Mode.BLUEPRINT:
		if drag_cells.size() == 1 and preview_covers(drag_cells[0]):
			cancel_gesture()
			place_preview()
		else:
			preview_cell = drag_cells.back()
			cancel_gesture()
			state_changed.emit()
		return
	if drag_cells.size() == 1:
		release_tap(drag_cells[0])
		return
	if is_conveyor_tool():
		var path := DragPath.lock_to_axis(drag_cells) if keeps_straight_line() else drag_cells.duplicate()
		var placed := placements_for(path)
		if placed.is_empty():
			preview_path_cells.clear()
		else:
			preview_path_cells = path
			preview_cell = placed.back().origin
		cancel_gesture()
		state_changed.emit()
		return
	RecordedEdits.place_all(sim, history, ghosts)
	if ghosts.size() > 0:
		rotations[tool_def.id] = ghosts.back().rotation
		preview_cell = drag_cells.back()
	cancel_gesture()
	if not (places_multiple() or tool_def.keep_selected):
		drop_tool()


# A tap on a block of the tool's def turns it. Otherwise a tap on the preview places it and a tap elsewhere
# moves the preview there (while dragging across cells previews a conveyor line until confirmed).
func release_tap(cell: Vector2i) -> void:
	cancel_gesture()
	if is_same_def_building(cell):
		rotate_building(cell)
	elif preview_covers(cell):
		place_preview()
	else:
		preview_path_cells.clear()
		preview_cell = cell
		state_changed.emit()


# Places the preview when every part of it fits; the tool then drops unless keep_placing is active.
func place_preview() -> void:
	if not has_preview():
		return
	if not preview_fits():
		denied.emit()
		return
	var placed := preview_placements()
	RecordedEdits.place_all(sim, history, placed)
	if is_conveyor_tool() and not placed.is_empty():
		rotations[tool_def.id] = placed.back().rotation
	preview_path_cells.clear()
	if not places_multiple():
		drop_tool()
	else:
		state_changed.emit()


# A tap on a building of the tool's def turns it a quarter clockwise in place, when the turned block fits.
func rotate_building(cell: Vector2i) -> void:
	var building := sim.building_at(cell)
	var before := RecordedEdits.placement_of(building)
	var turned := Placement.new(before.def_id, before.origin, posmod(before.rotation + 1, 4))
	var removed: Array[Placement] = [before]
	sim.set_block_signals(true)
	if building.def.behavior != BuildingDef.Behavior.CONVEYOR:
		sim.remove(cell)
	for existing in sim.replaced_buildings(building.def, turned.origin, turned.rotation):
		if existing != building:
			removed.append(RecordedEdits.placement_of(existing))
	var turned_ok := sim.place(turned.def_id, turned.origin, turned.rotation)
	if not turned_ok:
		sim.place(before.def_id, before.origin, before.rotation)
	sim.set_block_signals(false)
	if not turned_ok:
		denied.emit()
		return
	rotated.emit()
	history.record([turned] as Array[Placement], removed)
	rotations[turned.def_id] = turned.rotation
	state_changed.emit()


func undo() -> void:
	cancel_gesture()
	history.undo(sim)
	state_changed.emit()


func redo() -> void:
	cancel_gesture()
	history.redo(sim)
	state_changed.emit()


func inspect_at(cell: Vector2i) -> void:
	var building := sim.building_at(cell) if sim != null else null
	inspected_building = null if building == inspected_building else building
	building_inspected.emit(inspected_building)


func clear_inspection() -> void:
	if inspected_building == null:
		return
	inspected_building = null
	building_inspected.emit(null)


func cancel_gesture() -> void:
	gesture_active = false
	drag_cells.clear()
	ghosts.clear()
	erase_marks.clear()
