extends StaticBody3D

@export var max_hp: float = 60.0
@export var drop_item: String = "wood"
@export var drop_amount: int = 4
@export var is_rock: bool = false

var hp: float = 60.0

func _ready() -> void:
	hp = max_hp

func take_damage(amount: float, weapon_id: int) -> void:
	var mult: float = 1.0
	if is_rock and weapon_id == 0:
		mult = 0.65
	elif not is_rock and weapon_id == 0:
		mult = 1.35
	hp -= amount * mult
	var am := get_node_or_null("/root/Main/AudioManager")
	if am != null:
		if is_rock:
			am.play_hit_rock()
		else:
			am.play_hit_wood()
	position.x += randf_range(-0.05, 0.05)
	if hp <= 0.0:
		var inv := get_node_or_null("/root/Main/InventoryManager")
		if inv != null:
			inv.add_item(drop_item, drop_amount)
			if is_rock:
				inv.add_item("scrap", 2)
		if am != null:
			am.play_pickup()
		queue_free()
