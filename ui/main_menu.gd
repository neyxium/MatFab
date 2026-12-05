extends Control

@onready var continue_button: Button = %ContinueButton
@onready var play_button: Button = %PlayButton
@onready var daily_button: Button = %DailyButton
@onready var daily_label: Label = %DailyButton/Content/Label
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton
@onready var title: Label = %Title
@onready var world_view: WorldView = $DemoViewport/SubViewport/WorldView

var demo_sim: Simulation
var demo_clock: SimClock
var demo_home := Vector2.ZERO
var demo_elapsed := 0.0


func _ready() -> void:
	_breathe(title)
	var last := Game.continue_level()
	continue_button.visible = last != null
	if last != null:
		continue_button.pressed.connect(Game.open_level.bind(last))
	settings_button.disabled = not Game.SCREENS.has(&"settings")
	play_button.pressed.connect(Game.open.bind(&"level_select"))
	daily_button.pressed.connect(Game.open_daily)
	var today := DailyChallenge.today_id()
	if Game.best_stars.has(today):
		daily_label.text += "\n" + LevelRating.star_text(Game.best_stars[today])
	settings_button.pressed.connect(Game.open.bind(&"settings"))
	quit_button.pressed.connect(get_tree().quit)
	_setup_demo_factory()


func _process(delta: float) -> void:
	if demo_sim == null or demo_clock == null:
		return
	demo_elapsed += delta
	for i in demo_clock.advance(delta):
		demo_sim.step()
	world_view.camera_rig.position = demo_home + Vector2(cos(demo_elapsed * 0.25) * 48.0, sin(demo_elapsed * 0.2) * 32.0)


func _setup_demo_factory() -> void:
	demo_sim = Simulation.from_level(Registry.levels[&"r0_02"], Registry.buildings)
	var stored: Variant = SaveStore.read("res://data/demo_factory.sav")
	if stored is Dictionary:
		for entry in stored.get("buildings", []):
			var def_id: StringName = entry[0]
			if not demo_sim.defs.has(def_id) or not demo_sim.place(def_id, entry[1], entry[2]):
				continue
			var building := demo_sim.building_at(entry[1])
			building.inputs = SaveStore.resized(entry[3], building.inputs.size())
			building.outputs = SaveStore.resized(entry[4], building.outputs.size())
			building.timer = entry[5]
	demo_clock = SimClock.new()
	world_view.show_sim(demo_sim, demo_clock, [])
	world_view.ghost_view.visible = false
	world_view.build_tool.set_process_shortcut_input(false)
	world_view.get_node("TouchGestures").process_mode = Node.PROCESS_MODE_DISABLED
	world_view.camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	world_view.camera_rig.zoom = Vector2(0.85, 0.85)
	demo_home = world_view.camera_rig.home


func _breathe(label: Label) -> void:
	label.resized.connect(func() -> void: label.pivot_offset = label.size / 2.0)
	var tween := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(label, "scale", Vector2(1.06, 1.06), 1.2)
	tween.tween_property(label, "scale", Vector2.ONE, 1.2)
