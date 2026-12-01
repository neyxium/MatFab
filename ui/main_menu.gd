extends Control

@onready var continue_button: Button = %ContinueButton
@onready var play_button: Button = %PlayButton
@onready var daily_button: Button = %DailyButton
@onready var daily_label: Label = %DailyButton/Content/Label
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton
@onready var title: Label = %Title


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


func _breathe(label: Label) -> void:
	label.resized.connect(func() -> void: label.pivot_offset = label.size / 2.0)
	var tween := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(label, "scale", Vector2(1.06, 1.06), 1.2)
	tween.tween_property(label, "scale", Vector2.ONE, 1.2)
