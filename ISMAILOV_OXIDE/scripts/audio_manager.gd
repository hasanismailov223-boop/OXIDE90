extends Node

@onready var ambient_wind_player: AudioStreamPlayer = AudioStreamPlayer.new()
@onready var ambient_birds_player: AudioStreamPlayer = AudioStreamPlayer.new()
@onready var sfx_player: AudioStreamPlayer = AudioStreamPlayer.new()

var step_grass_stream: AudioStream = preload("res://assets/sounds/step_grass.wav")
var step_dirt_stream: AudioStream = preload("res://assets/sounds/step_dirt.wav")
var step_rock_stream: AudioStream = preload("res://assets/sounds/step_rock.wav")
var hit_wood_stream: AudioStream = preload("res://assets/sounds/hit_wood.wav")
var hit_rock_stream: AudioStream = preload("res://assets/sounds/hit_rock.wav")
var ak_shot_stream: AudioStream = preload("res://assets/sounds/ak_shot.wav")
var pickup_stream: AudioStream = preload("res://assets/sounds/pickup.wav")
var jump_stream: AudioStream = preload("res://assets/sounds/jump.wav")
var land_stream: AudioStream = preload("res://assets/sounds/land.wav")
var animal_stream: AudioStream = preload("res://assets/sounds/animal_call.wav")

func _ready() -> void:
	ambient_wind_player.stream = preload("res://assets/sounds/wind_forest.wav")
	ambient_birds_player.stream = preload("res://assets/sounds/birds_forest.wav")
	add_child(ambient_wind_player)
	add_child(ambient_birds_player)
	add_child(sfx_player)
	update_volumes()
	ambient_wind_player.play()
	ambient_birds_player.play()
	if not ambient_wind_player.finished.is_connected(_on_wind_finished):
		ambient_wind_player.finished.connect(_on_wind_finished)
	if not ambient_birds_player.finished.is_connected(_on_birds_finished):
		ambient_birds_player.finished.connect(_on_birds_finished)

func _on_wind_finished() -> void:
	ambient_wind_player.play()

func _on_birds_finished() -> void:
	ambient_birds_player.play()

func update_volumes() -> void:
	var settings_node := get_node_or_null("/root/Main/SettingsManager")
	var muted := false
	var sfx_v := 0.85
	var amb_v := 0.70
	if settings_node != null:
		muted = bool(settings_node.muted)
		sfx_v = float(settings_node.sfx_volume)
		amb_v = float(settings_node.ambient_volume)
	var amb_db := -80.0 if muted or amb_v <= 0.001 else linear_to_db(amb_v)
	var sfx_db := -80.0 if muted or sfx_v <= 0.001 else linear_to_db(sfx_v)
	ambient_wind_player.volume_db = amb_db
	ambient_birds_player.volume_db = amb_db - 3.0
	sfx_player.volume_db = sfx_db

func play_step(surface: String) -> void:
	match surface:
		"rock":
			sfx_player.stream = step_rock_stream
		"dirt":
			sfx_player.stream = step_dirt_stream
		_:
			sfx_player.stream = step_grass_stream
	sfx_player.pitch_scale = randf_range(0.93, 1.07)
	sfx_player.play()

func play_hit_wood() -> void:
	sfx_player.stream = hit_wood_stream
	sfx_player.pitch_scale = randf_range(0.94, 1.06)
	sfx_player.play()

func play_hit_rock() -> void:
	sfx_player.stream = hit_rock_stream
	sfx_player.pitch_scale = randf_range(0.94, 1.06)
	sfx_player.play()

func play_ak_shot() -> void:
	sfx_player.stream = ak_shot_stream
	sfx_player.pitch_scale = randf_range(0.96, 1.04)
	sfx_player.play()

func play_pickup() -> void:
	sfx_player.stream = pickup_stream
	sfx_player.pitch_scale = randf_range(0.96, 1.05)
	sfx_player.play()

func play_jump() -> void:
	sfx_player.stream = jump_stream
	sfx_player.pitch_scale = 1.0
	sfx_player.play()

func play_land() -> void:
	sfx_player.stream = land_stream
	sfx_player.pitch_scale = 1.0
	sfx_player.play()

func play_animal() -> void:
	sfx_player.stream = animal_stream
	sfx_player.pitch_scale = randf_range(0.88, 1.12)
	sfx_player.play()
