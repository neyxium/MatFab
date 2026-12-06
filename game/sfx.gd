extends Node

# Plays short sound effects on the SFX bus, so the Zvočni učinki setting controls them.
# Sounds live in assets/sfx/<id>.wav, .ogg or .mp3; a missing file is skipped quietly, so a sound can be swapped by file name alone.

const FOLDER := "res://assets/sfx"
# Tried in this order when more than one file has the same name.
const EXTENSIONS: Array[String] = ["wav", "ogg", "mp3"]
const IDS: Array[StringName] = [
	&"place", &"remove", &"rotate", &"process", &"deliver",
	&"goal_done", &"level_complete", &"ui_click", &"achievement", &"denied",
]
# The same sound waits at least this long before it plays again, so a busy factory or a long drag does not rattle.
const MIN_INTERVAL_MSEC: Dictionary[StringName, int] = {&"process": 120, &"deliver": 80}
const DEFAULT_INTERVAL_MSEC := 30
# Frequent sounds sit lower in the mix.
const VOLUME_DB: Dictionary[StringName, float] = {&"process": -14.0, &"deliver": -8.0, &"ui_click": -6.0}
const PLAYER_COUNT := 8

var streams: Dictionary[StringName, AudioStream] = {}
var players: Array[AudioStreamPlayer] = []
var last_played: Dictionary[StringName, int] = {}
var _next_player := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in IDS:
		for extension in EXTENSIONS:
			var path := "%s/%s.%s" % [FOLDER, id, extension]
			if ResourceLoader.exists(path):
				streams[id] = load(path)
				break
	for i in PLAYER_COUNT:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		players.append(player)
	# Every button in every screen clicks, without each screen wiring it up. The first screen enters the tree
	# before autoloads are ready, so its buttons are picked up once everything has loaded.
	get_tree().node_added.connect(_on_node_added)
	_add_clicks_below.call_deferred(get_tree().root)


# False when the sound is missing or played too recently.
func play(id: StringName, pitch_jitter := 0.05) -> bool:
	if not streams.has(id):
		return false
	var now := Time.get_ticks_msec()
	if last_played.has(id) and now - last_played[id] < MIN_INTERVAL_MSEC.get(id, DEFAULT_INTERVAL_MSEC):
		return false
	last_played[id] = now
	var player := _free_player()
	player.stream = streams[id]
	player.volume_db = VOLUME_DB.get(id, 0.0)
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()
	return true


# A short buzz on phones; does nothing elsewhere.
func vibrate(msec := 30) -> void:
	Input.vibrate_handheld(msec)


# An idle player, or the oldest one when all are busy.
func _free_player() -> AudioStreamPlayer:
	for player in players:
		if not player.playing:
			return player
	_next_player = (_next_player + 1) % players.size()
	return players[_next_player]


func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button != null and not button.pressed.is_connected(_on_button_pressed):
		button.pressed.connect(_on_button_pressed)


func _add_clicks_below(node: Node) -> void:
	_on_node_added(node)
	for child in node.get_children():
		_add_clicks_below(child)


func _on_button_pressed() -> void:
	play(&"ui_click", 0.0)
