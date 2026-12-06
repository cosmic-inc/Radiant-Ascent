extends Node3D
## 2.5D side-scrolling camera rig with look-ahead and trauma-based micro screen-shake.

@export var target_path: NodePath
@export var follow_speed: float = 7.5
@export var cam_offset: Vector3 = Vector3(0.0, 3.0, 12.5)
@export var look_ahead_x: float = 1.8

@onready var cam: Camera3D = $Camera3D

var _target: Node3D
var _trauma: float = 0.0
var _shake_decay: float = 3.8
var _max_shake_offset: float = 0.35


func _ready() -> void:
	if not target_path.is_empty():
		_target = get_node_or_null(target_path)


func set_target(node: Node3D) -> void:
	_target = node
	if _target:
		global_position = _target.global_position + cam_offset


func add_shake(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		return

	var facing := 1.0
	if "facing_dir" in _target:
		facing = float(_target.facing_dir)

	var desired := _target.global_position + cam_offset + Vector3(facing * look_ahead_x, 0.0, 0.0)
	global_position = global_position.lerp(desired, 1.0 - exp(-follow_speed * delta))

	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - _shake_decay * delta)
		var shake := _trauma * _trauma
		cam.position.x = randf_range(-1.0, 1.0) * _max_shake_offset * shake
		cam.position.y = randf_range(-1.0, 1.0) * _max_shake_offset * shake
	else:
		cam.position = cam.position.lerp(Vector3.ZERO, 15.0 * delta)
