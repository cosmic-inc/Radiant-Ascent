extends Control
## Multi-touch Virtual Joystick (left) + Textured Action Buttons (right).

@export var max_radius: float = 64.0

@onready var joy_zone: Control = $JoystickZone
@onready var joy_base: TextureRect = $JoystickZone/JoyBase
@onready var joy_knob: TextureRect = $JoystickZone/JoyBase/JoyKnob

var player: Node = null
var _joy_finger: int = -1
var _joy_center: Vector2 = Vector2.ZERO


func _ready() -> void:
	modulate.a = float(GameManager.settings.get("touch_opacity", 0.85))
	_reset_knob()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _joy_finger == -1 and joy_zone.get_global_rect().has_point(touch.position):
				_joy_finger = touch.index
				_joy_center = joy_base.global_position + joy_base.size * 0.5
				_update_joy(touch.position)
		else:
			if touch.index == _joy_finger:
				_joy_finger = -1
				_reset_knob()
				if player and "touch_move_x" in player:
					player.touch_move_x = 0.0
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joy_finger:
			_update_joy(drag.position)


func _update_joy(pos: Vector2) -> void:
	var offset := pos - _joy_center
	if offset.length() > max_radius:
		offset = offset.normalized() * max_radius
	var knob_half := joy_knob.size * 0.5
	joy_knob.position = (joy_base.size * 0.5) + offset - knob_half
	if player and "touch_move_x" in player:
		var norm_x := offset.x / max_radius
		player.touch_move_x = 0.0 if absf(norm_x) < 0.15 else norm_x


func _reset_knob() -> void:
	joy_knob.position = (joy_base.size - joy_knob.size) * 0.5
