extends Node

signal inventory_changed

var items: Dictionary = {
	"wood": 12,
	"stone": 10,
	"scrap": 8,
	"meat": 2,
	"ammo": 45
}

const SAVE_PATH := "user://ismailov_oxide_save.cfg"

func add_item(item_id: String, amount: int) -> void:
	if amount <= 0:
		return
	var current: int = int(items.get(item_id, 0))
	items[item_id] = current + amount
	inventory_changed.emit()

func consume_item(item_id: String, amount: int) -> bool:
	var current: int = int(items.get(item_id, 0))
	if current < amount:
		return false
	items[item_id] = current - amount
	inventory_changed.emit()
	return true

func craft_ammo() -> bool:
	if consume_item("scrap", 2) and consume_item("stone", 1):
		add_item("ammo", 15)
		return true
	return false

func eat_meat() -> bool:
	return consume_item("meat", 1)

func save_progress(player_pos: Vector3, health: float, hunger: float, thirst: float) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("inventory", "items", items)
	cfg.set_value("player", "pos_x", player_pos.x)
	cfg.set_value("player", "pos_y", player_pos.y)
	cfg.set_value("player", "pos_z", player_pos.z)
	cfg.set_value("player", "health", health)
	cfg.set_value("player", "hunger", hunger)
	cfg.set_value("player", "thirst", thirst)
	cfg.save(SAVE_PATH)

func load_progress() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return {}
	var loaded_items: Variant = cfg.get_value("inventory", "items", items)
	if loaded_items is Dictionary:
		items = loaded_items.duplicate()
		inventory_changed.emit()
	return {
		"has_save": true,
		"pos": Vector3(
			float(cfg.get_value("player", "pos_x", 0.0)),
			float(cfg.get_value("player", "pos_y", 2.5)),
			float(cfg.get_value("player", "pos_z", 12.0))
		),
		"health": float(cfg.get_value("player", "health", 100.0)),
		"hunger": float(cfg.get_value("player", "hunger", 100.0)),
		"thirst": float(cfg.get_value("player", "thirst", 100.0))
	}
