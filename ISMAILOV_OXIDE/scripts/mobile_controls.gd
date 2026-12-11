extends Control

signal move_vector_changed(vec: Vector2)
signal look_delta_received(delta: Vector2)
signal action_pressed(action_name: String)
signal sprint_toggled(active: bool)

@export var joystick_radius: float = 72.0

var joystick_touch_index: int = -1
var joystick_origin: Vector2 = Vector2.ZERO
var current_move_vec: Vector2 = Vector2.ZERO

var look_touch_index: int = -1
var last_look_pos: Vector2 = Vector2.ZERO

@onready var joy_base: Panel = $JoystickBase
@onready var joy_knob: Panel = $JoystickBase/JoystickKnob
@onready var btn_attack: Button = $BtnAttack
@onready var btn_jump: Button = $BtnJump
@onready var btn_sprint: Button = $BtnSprint
@onready var btn_switch: Button = $BtnSwitch
@onready var btn_craft: Button = $BtnCraft
@onready var btn_eat: Button = $BtnEat
@onready var btn_pause: Button = $BtnPause

func _ready() -> void:
	if btn_attack != null:
		btn_attack.pressed.connect(func() -> void: action_pressed.emit("attack"))
	if btn_jump != null:
		btn_jump.pressed.connect(func() -> void: action_pressed.emit("jump"))
	if btn_sprint != null:
		btn_sprint.toggled.connect(func(on: bool) -> void: sprint_toggled.emit(on))
	if btn_switch != null:
		btn_switch.pressed.connect(func() -> void: action_pressed.emit("switch_weapon"))
	if btn_craft != null:
		btn_craft.pressed.connect(func() -> void: action_pressed.emit("craft_ammo"))
	if btn_eat != null:
		btn_eat.pressed.connect(func() -> void: action_pressed.emit("eat_meat"))
	if btn_pause != null:
		btn_pause.pressed.connect(func() -> void: action_pressed.emit("pause"))

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var screen_w: float = get_viewport_rect().size.x
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			if touch.position.x < screen_w * 0.45 and joystick_touch_index == -1:
				joystick_touch_index = touch.index
				joystick_origin = touch.position
				if joy_base != null:
					joy_base.global_position = joystick_origin - joy_base.size * 0.5
				_update_joystick(touch.position)
			elif touch.position.x >= screen_w * 0.45 and look_touch_index == -1:
				if not _is_point_on_button(touch.position):
					look_touch_index = touch.index
					last_look_pos = touch.position
		else:
			if touch.index == joystick_touch_index:
				joystick_touch_index = -1
				current_move_vec = Vector2.ZERO
				if joy_knob != null and joy_base != null:
					joy_knob.position = (joy_base.size - joy_knob.size) * 0.5
				move_vector_changed.emit(Vector2.ZERO)
			elif touch.index == look_touch_index:
				look_touch_index = -1
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == joystick_touch_index:
			_update_joystick(drag.position)
		elif drag.index == look_touch_index:
			var delta: Vector2 = drag.position - last_look_pos
			last_look_pos = drag.position
			look_delta_received.emit(delta)

func _update_joystick(pos: Vector2) -> void:
	var offset: Vector2 = pos - joystick_origin
	if offset.length() > joystick_radius:
		offset = offset.normalized() * joystick_radius
	if joy_knob != null and joy_base != null:
		joy_knob.position = (joy_base.size - joy_knob.size) * 0.5 + offset
	current_move_vec = offset / joystick_radius
	move_vector_changed.emit(current_move_vec)

func _is_point_on_button(pt: Vector2) -> bool:
	for b in [btn_attack, btn_jump, btn_sprint, btn_switch, btn_craft, btn_eat, btn_pause]:
		if b != null and b.visible and b.get_global_rect().has_point(pt):
			return true
	return false
