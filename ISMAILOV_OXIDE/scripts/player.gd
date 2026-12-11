extends CharacterBody3D

signal stats_changed(hp: float, stam: float, hunger: float, thirst: float, weapon_name: String, ammo_count: int)

@export var walk_speed: float = 5.6
@export var sprint_speed: float = 9.4
@export var jump_velocity: float = 6.5
@export var gravity: float = 15.0

var health: float = 100.0
var stamina: float = 100.0
var hunger: float = 100.0
var thirst: float = 100.0

var move_input: Vector2 = Vector2.ZERO
var sprint_held: bool = false
var yaw: float = 0.0
var pitch: float = 0.0
var bob_timer: float = 0.0
var step_timer: float = 0.0
var was_on_floor: bool = true
var anim_timer: float = 0.0
var fire_cooldown: float = 0.0
var active_weapon: int = 1

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var raycast: RayCast3D = $Head/Camera3D/RayCast3D
@onready var weapon_holder: Node3D = $Head/Camera3D/WeaponHolder
@onready var axe_rig: Node3D = $Head/Camera3D/WeaponHolder/AxeRig
@onready var ak_rig: Node3D = $Head/Camera3D/WeaponHolder/AKRig
@onready var muzzle_flash: MeshInstance3D = $Head/Camera3D/WeaponHolder/AKRig/MuzzleFlash

func _ready() -> void:
	_update_weapon_visibility()
	_emit_stats()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var sens: float = _get_sensitivity()
		apply_look_delta(event.relative * sens)

func apply_look_delta(delta: Vector2) -> void:
	var sens: float = _get_sensitivity()
	yaw -= delta.x * sens
	pitch = clampf(pitch - delta.y * sens, deg_to_rad(-82.0), deg_to_rad(82.0))
	rotation.y = yaw
	if head != null:
		head.rotation.x = pitch

func _get_sensitivity() -> float:
	var sm := get_node_or_null("/root/Main/SettingsManager")
	if sm != null:
		return float(sm.camera_sensitivity) * 0.012
	return 0.003

func set_move_vector(vec: Vector2) -> void:
	move_input = vec

func set_sprint_active(active: bool) -> void:
	sprint_held = active

func trigger_action(action_name: String) -> void:
	match action_name:
		"jump":
			if is_on_floor():
				velocity.y = jump_velocity
				var am := get_node_or_null("/root/Main/AudioManager")
				if am != null:
					am.play_jump()
		"attack":
			perform_primary_action()
		"switch_weapon":
			active_weapon = 1 if active_weapon == 0 else 0
			_update_weapon_visibility()
			_emit_stats()
		"craft_ammo":
			var inv := get_node_or_null("/root/Main/InventoryManager")
			if inv != null and inv.craft_ammo():
				var am := get_node_or_null("/root/Main/AudioManager")
				if am != null:
					am.play_pickup()
				_emit_stats()
		"eat_meat":
			var inv := get_node_or_null("/root/Main/InventoryManager")
			if inv != null and inv.eat_meat():
				hunger = minf(100.0, hunger + 28.0)
				thirst = minf(100.0, thirst + 12.0)
				health = minf(100.0, health + 15.0)
				var am := get_node_or_null("/root/Main/AudioManager")
				if am != null:
					am.play_pickup()
				_emit_stats()

func _update_weapon_visibility() -> void:
	if axe_rig != null:
		axe_rig.visible = (active_weapon == 0)
	if ak_rig != null:
		ak_rig.visible = (active_weapon == 1)

func perform_primary_action() -> void:
	var am := get_node_or_null("/root/Main/AudioManager")
	var inv := get_node_or_null("/root/Main/InventoryManager")
	if active_weapon == 1:
		if fire_cooldown > 0.0:
			return
		var ammo_left: int = 0
		if inv != null:
			ammo_left = int(inv.items.get("ammo", 0))
		if ammo_left <= 0:
			return
		if inv != null:
			inv.consume_item("ammo", 1)
		fire_cooldown = 0.13
		anim_timer = 0.12
		if muzzle_flash != null:
			muzzle_flash.visible = true
		if am != null:
			am.play_ak_shot()
		_apply_hit_raycast(36.0)
	else:
		if anim_timer > 0.05:
			return
		anim_timer = 0.28
		if am != null:
			am.play_hit_wood()
		_apply_hit_raycast(26.0)
	_emit_stats()

func _apply_hit_raycast(damage: float) -> void:
	if raycast == null:
		return
	raycast.force_raycast_update()
	if not raycast.is_colliding():
		return
	var collider: Object = raycast.get_collider()
	var hit_point: Vector3 = raycast.get_collision_point()
	var world_node := get_node_or_null("/root/Main/World")
	if world_node != null and world_node.has_method("spawn_impact"):
		world_node.spawn_impact(hit_point)
	if collider != null and collider.has_method("take_damage"):
		collider.take_damage(damage, active_weapon)

func _physics_process(delta: float) -> void:
	if fire_cooldown > 0.0:
		fire_cooldown = maxf(0.0, fire_cooldown - delta)
	if muzzle_flash != null and fire_cooldown < 0.06:
		muzzle_flash.visible = false

	var kb_move := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		kb_move.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		kb_move.y += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		kb_move.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		kb_move.x += 1.0
	if Input.is_physical_key_pressed(KEY_SPACE) and is_on_floor():
		velocity.y = jump_velocity

	var dir_2d: Vector2 = move_input if move_input.length() > 0.05 else kb_move
	if dir_2d.length() > 1.0:
		dir_2d = dir_2d.normalized()

	var is_sprinting: bool = (sprint_held or Input.is_physical_key_pressed(KEY_SHIFT)) and dir_2d.length() > 0.2 and stamina > 2.0
	var target_speed: float = sprint_speed if is_sprinting else walk_speed

	var forward: Vector3 = -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right: Vector3 = global_transform.basis.x
	right.y = 0.0
	right = right.normalized()

	var wish_dir: Vector3 = (right * dir_2d.x + forward * (-dir_2d.y))
	if wish_dir.length() > 1.0:
		wish_dir = wish_dir.normalized()

	velocity.x = wish_dir.x * target_speed
	velocity.z = wish_dir.z * target_speed

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif not was_on_floor:
		var am := get_node_or_null("/root/Main/AudioManager")
		if am != null:
			am.play_land()
	was_on_floor = is_on_floor()

	move_and_slide()

	if is_sprinting:
		stamina = maxf(0.0, stamina - 16.0 * delta)
	else:
		stamina = minf(100.0, stamina + 11.0 * delta)
	hunger = maxf(0.0, hunger - 0.32 * delta)
	thirst = maxf(0.0, thirst - 0.45 * delta)
	if hunger <= 0.0 or thirst <= 0.0:
		health = maxf(0.0, health - 1.1 * delta)

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_speed > 0.6:
		bob_timer += delta * (13.0 if is_sprinting else 8.5)
		step_timer += delta * (3.1 if is_sprinting else 2.0)
		if camera != null:
			camera.position.y = sin(bob_timer) * (0.075 if is_sprinting else 0.045)
			camera.position.x = cos(bob_timer * 0.5) * 0.035
		if step_timer >= 1.0:
			step_timer = 0.0
			var am := get_node_or_null("/root/Main/AudioManager")
			if am != null:
				var surf: String = "rock" if absf(position.x) > 42.0 or absf(position.z) > 42.0 else ("dirt" if int(absf(position.x + position.z)) % 4 == 0 else "grass")
				am.play_step(surf)
	else:
		bob_timer = 0.0
		step_timer = 0.75
		if camera != null:
			camera.position = camera.position.lerp(Vector3.ZERO, delta * 10.0)

	if weapon_holder != null:
		if anim_timer > 0.0:
			anim_timer = maxf(0.0, anim_timer - delta)
			if active_weapon == 1:
				weapon_holder.position = Vector3(0.28, -0.23, -0.43)
				weapon_holder.rotation_degrees = Vector3(7.0, 3.5, 0.0)
			else:
				weapon_holder.position = Vector3(0.22, -0.22, -0.55)
				weapon_holder.rotation_degrees = Vector3(-42.0, -14.0, -18.0)
		else:
			weapon_holder.position = weapon_holder.position.lerp(Vector3(0.28, -0.25, -0.51), delta * 14.0)
			weapon_holder.rotation = weapon_holder.rotation.lerp(Vector3.ZERO, delta * 14.0)

	_emit_stats()

func _emit_stats() -> void:
	var inv := get_node_or_null("/root/Main/InventoryManager")
	var ammo_c: int = int(inv.items.get("ammo", 0)) if inv != null else 0
	var w_name: String = "AK-74 (Калаш)" if active_weapon == 1 else "Топор"
	stats_changed.emit(health, stamina, hunger, thirst, w_name, ammo_c)
