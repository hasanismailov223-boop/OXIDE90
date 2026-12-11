extends Node3D

@onready var player: CharacterBody3D = $World/Player
@onready var mobile_controls: Control = $UI/MobileControls
@onready var hud_label: Label = $UI/HUDPanel/StatsLabel
@onready var inv_label: Label = $UI/HUDPanel/InventoryLabel
@onready var fps_label: Label = $UI/HUDPanel/FpsLabel
@onready var pause_panel: Panel = $UI/PausePanel
@onready var settings_panel: Panel = $UI/SettingsPanel
@onready var settings_mgr: Node = $SettingsManager
@onready var audio_mgr: Node = $AudioManager
@onready var inv_mgr: Node = $InventoryManager

func _ready() -> void:
	if pause_panel != null:
		pause_panel.visible = false
	if settings_panel != null:
		settings_panel.visible = false

	if mobile_controls != null and player != null:
		mobile_controls.move_vector_changed.connect(player.set_move_vector)
		mobile_controls.look_delta_received.connect(player.apply_look_delta)
		mobile_controls.sprint_toggled.connect(player.set_sprint_active)
		mobile_controls.action_pressed.connect(_on_mobile_action)

	if player != null:
		player.stats_changed.connect(_on_player_stats_changed)

	if inv_mgr != null:
		inv_mgr.inventory_changed.connect(_refresh_inventory_ui)

	_connect_pause_and_settings_buttons()
	_refresh_inventory_ui()

func _process(_delta: float) -> void:
	if fps_label != null:
		var show_f: bool = true if settings_mgr == null else bool(settings_mgr.show_fps)
		fps_label.visible = show_f
		if show_f:
			fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

func _on_mobile_action(action_name: String) -> void:
	if action_name == "pause":
		_toggle_pause()
		return
	if player != null and not get_tree().paused:
		player.trigger_action(action_name)

func _toggle_pause() -> void:
	var next_paused: bool = not get_tree().paused
	get_tree().paused = next_paused
	if pause_panel != null:
		pause_panel.visible = next_paused
	if settings_panel != null and not next_paused:
		settings_panel.visible = false

func _on_player_stats_changed(hp: float, stam: float, hunger: float, thirst: float, weapon_name: String, ammo_count: int) -> void:
	if hud_label != null:
		hud_label.text = "HP: %d | Вын: %d | Голод: %d | Жажда: %d | Оружие: %s | Патроны: %d" % [
			int(hp), int(stam), int(hunger), int(thirst), weapon_name, ammo_count
		]

func _refresh_inventory_ui() -> void:
	if inv_label == null or inv_mgr == null:
		return
	inv_label.text = "Дерево: %d | Камень: %d | Металл: %d | Мясо: %d | Патроны: %d" % [
		int(inv_mgr.items.get("wood", 0)),
		int(inv_mgr.items.get("stone", 0)),
		int(inv_mgr.items.get("scrap", 0)),
		int(inv_mgr.items.get("meat", 0)),
		int(inv_mgr.items.get("ammo", 0))
	]

func _connect_pause_and_settings_buttons() -> void:
	var btn_resume := get_node_or_null("UI/PausePanel/BtnResume") as Button
	var btn_open_settings := get_node_or_null("UI/PausePanel/BtnOpenSettings") as Button
	var btn_save := get_node_or_null("UI/PausePanel/BtnSave") as Button
	var btn_load := get_node_or_null("UI/PausePanel/BtnLoad") as Button
	var btn_close_settings := get_node_or_null("UI/SettingsPanel/BtnCloseSettings") as Button
	var btn_toggle_shadows := get_node_or_null("UI/SettingsPanel/BtnToggleShadows") as Button
	var btn_cycle_quality := get_node_or_null("UI/SettingsPanel/BtnCycleQuality") as Button
	var btn_toggle_mute := get_node_or_null("UI/SettingsPanel/BtnToggleMute") as Button

	if btn_resume != null:
		btn_resume.pressed.connect(_toggle_pause)
	if btn_open_settings != null:
		btn_open_settings.pressed.connect(func() -> void:
			if settings_panel != null:
				settings_panel.visible = true
		)
	if btn_close_settings != null:
		btn_close_settings.pressed.connect(func() -> void:
			if settings_mgr != null:
				settings_mgr.save_settings()
			if settings_panel != null:
				settings_panel.visible = false
		)
	if btn_toggle_shadows != null and settings_mgr != null:
		btn_toggle_shadows.pressed.connect(func() -> void:
			settings_mgr.shadows_enabled = not settings_mgr.shadows_enabled
			settings_mgr.apply_settings()
		)
	if btn_cycle_quality != null and settings_mgr != null:
		btn_cycle_quality.pressed.connect(func() -> void:
			settings_mgr.graphics_quality = (settings_mgr.graphics_quality + 1) % 3
			settings_mgr.apply_settings()
		)
	if btn_toggle_mute != null and settings_mgr != null and audio_mgr != null:
		btn_toggle_mute.pressed.connect(func() -> void:
			settings_mgr.muted = not settings_mgr.muted
			audio_mgr.update_volumes()
		)
	if btn_save != null and inv_mgr != null and player != null:
		btn_save.pressed.connect(func() -> void:
			inv_mgr.save_progress(player.position, player.health, player.hunger, player.thirst)
		)
	if btn_load != null and inv_mgr != null and player != null:
		btn_load.pressed.connect(func() -> void:
			var data: Dictionary = inv_mgr.load_progress()
			if bool(data.get("has_save", false)):
				player.position = data["pos"]
				player.health = float(data["health"])
				player.hunger = float(data["hunger"])
				player.thirst = float(data["thirst"])
				player._emit_stats()
		)
