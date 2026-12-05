class_name BuildingThroughputPopup extends PanelContainer

const MARGIN := 10.0
const VIEWPORT_PAD := 8.0

var sim: Simulation
var camera_rig: CameraRig
var building: BuildingState

@onready var title_label: Label = $Rows/TitleLabel
@onready var rate_label: Label = $Rows/RateLabel


func _ready() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.06, 0.08, 0.80)
	box.border_color = Color(0.28, 0.28, 0.28, 0.92)
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	box.corner_detail = 1
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	add_theme_stylebox_override("panel", box)


func setup(simulation: Simulation, rig: CameraRig) -> void:
	sim = simulation
	camera_rig = rig


func show_building(target: BuildingState) -> void:
	building = target
	if building == null:
		hide()
		return
	title_label.text = building.def.display_name
	_refresh()
	show()
	reset_size()
	_update_position()


func _process(_delta: float) -> void:
	if not visible:
		return
	if building == null or sim == null or not sim.buildings.has(building):
		building = null
		hide()
		return
	_refresh()
	_update_position()


func _refresh() -> void:
	var rate := building.throughput_per_second(sim.tick_count)
	var prefix := "Prihod" if building.def.behavior == BuildingDef.Behavior.MOTHERSHIP else "Izhod"
	rate_label.text = "%s: %s št./s" % [prefix, _format_rate(rate)]


func _update_position() -> void:
	if camera_rig == null or building == null:
		return
	var rect := Grid.cells_rect(building.origin, building.size())
	var anchor := camera_rig.world_to_screen(Vector2(rect.end.x, rect.get_center().y))
	var pos := anchor + Vector2(MARGIN, -size.y * 0.5)
	var viewport_size := get_viewport_rect().size
	if pos.x + size.x > viewport_size.x - VIEWPORT_PAD:
		var left_anchor := camera_rig.world_to_screen(Vector2(rect.position.x, rect.get_center().y))
		pos.x = left_anchor.x - size.x - MARGIN
	pos.x = clampf(pos.x, VIEWPORT_PAD, maxf(VIEWPORT_PAD, viewport_size.x - size.x - VIEWPORT_PAD))
	pos.y = clampf(pos.y, VIEWPORT_PAD, maxf(VIEWPORT_PAD, viewport_size.y - size.y - VIEWPORT_PAD))
	position = pos


func _format_rate(rate: float) -> String:
	var rounded := snappedf(rate, 0.1)
	if is_equal_approx(rounded, roundf(rounded)):
		return str(int(roundf(rounded)))
	return "%.1f" % rounded
