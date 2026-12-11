extends CharacterBody3D

@export var move_speed: float = 2.8
@export var flee_speed: float = 6.2
@export var max_hp: float = 45.0
@export var animal_kind: String = "deer"

var hp: float = 45.0
var wander_dir: Vector3 = Vector3.FORWARD
var change_timer: float = 2.5
var flee_timer: float = 0.0
var gravity: float = 15.0

func _ready() -> void:
	hp = max_hp
	_pick_new_direction()

func _pick_new_direction() -> void:
	var ang: float = randf() * TAU
	wander_dir = Vector3(cos(ang), 0.0, sin(ang)).normalized()
	change_timer = randf_range(2.2, 5.0)

func take_damage(amount: float, _weapon_id: int) -> void:
	hp -= amount
	flee_timer = 4.0
	var am := get_node_or_null("/root/Main/AudioManager")
	if am != null:
		am.play_animal()
	var player := get_node_or_null("/root/Main/World/Player") as Node3D
	if player != null:
		var away: Vector3 = (global_position - player.global_position)
		away.y = 0.0
		if away.length() > 0.1:
			wander_dir = away.normalized()
	if hp <= 0.0:
		var inv := get_node_or_null("/root/Main/InventoryManager")
		if inv != null:
			inv.add_item("meat", 3)
			inv.add_item("scrap", 1)
		if am != null:
			am.play_pickup()
		queue_free()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	if flee_timer > 0.0:
		flee_timer = maxf(0.0, flee_timer - delta)
	else:
		change_timer -= delta
		if change_timer <= 0.0:
			_pick_new_direction()
		if absf(position.x) > 52.0 or absf(position.z) > 52.0:
			wander_dir = Vector3(-position.x, 0.0, -position.z).normalized()

	var spd: float = flee_speed if flee_timer > 0.0 else move_speed
	velocity.x = wander_dir.x * spd
	velocity.z = wander_dir.z * spd
	if wander_dir.length() > 0.05:
		look_at(global_position + wander_dir, Vector3.UP)
	move_and_slide()
