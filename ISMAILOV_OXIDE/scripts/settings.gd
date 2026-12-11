extends Node

signal settings_changed

var graphics_quality: int = 1
var shadows_enabled: bool = true
var camera_sensitivity: float = 0.22
var sfx_volume: float = 0.85
var ambient_volume: float = 0.70
var music_volume: float = 0.50
var muted: bool = false
var show_fps: bool = true

const SAVE_PATH := "user://ismailov_oxide_settings.cfg"

func _ready() -> void:
	load_settings()
	apply_settings()

func apply_settings() -> void:
	var vp := get_viewport()
	if vp != null:
		match graphics_quality:
			0:
				vp.scaling_3d_scale = 0.72
				vp.msaa_3d = Viewport.MSAA_DISABLED
			1:
				vp.scaling_3d_scale = 0.88
				vp.msaa_3d = Viewport.MSAA_DISABLED
			2:
				vp.scaling_3d_scale = 1.0
				vp.msaa_3d = Viewport.MSAA_2X
	settings_changed.emit()

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "graphics_quality", graphics_quality)
	cfg.set_value("video", "shadows_enabled", shadows_enabled)
	cfg.set_value("video", "show_fps", show_fps)
	cfg.set_value("controls", "camera_sensitivity", camera_sensitivity)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "ambient_volume", ambient_volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "muted", muted)
	cfg.save(SAVE_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	graphics_quality = int(cfg.get_value("video", "graphics_quality", 1))
	shadows_enabled = bool(cfg.get_value("video", "shadows_enabled", true))
	show_fps = bool(cfg.get_value("video", "show_fps", true))
	camera_sensitivity = float(cfg.get_value("controls", "camera_sensitivity", 0.22))
	sfx_volume = float(cfg.get_value("audio", "sfx_volume", 0.85))
	ambient_volume = float(cfg.get_value("audio", "ambient_volume", 0.70))
	music_volume = float(cfg.get_value("audio", "music_volume", 0.50))
	muted = bool(cfg.get_value("audio", "muted", false))
