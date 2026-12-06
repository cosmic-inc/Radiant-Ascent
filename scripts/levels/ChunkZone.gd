class_name ChunkZone
extends Node3D
## Distance-culled level chunk for 1GB-2GB RAM Android optimization.

@export var center_x: float = 0.0
@export var active_radius: float = 44.0

var _is_active: bool = true


func set_chunk_active(active: bool) -> void:
	if _is_active == active:
		return
	_is_active = active
	visible = active
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
