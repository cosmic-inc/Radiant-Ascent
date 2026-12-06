class_name LevelBase
extends Node3D
## Base level controller: manages Player spawn, Checkpoint saves, CameraRig, HUD, and Chunk culling.

@export var total_checkpoints: int = 12
@export var chunk_cull_distance: float = 46.0

@onready var player: CharacterBody3D = $Player
@onready var camera_rig: Node3D = $CameraRig
@onready var hud: CanvasLayer = $GameHUD
@onready var chunks_root: Node3D = $Chunks

var _cull_timer: float = 0.0
var _chunks: Array[ChunkZone] = []


func _ready() -> void:
	_build_level()
	_collect_chunks()

	player.camera_rig = camera_rig
	if GameManager.resume_from_checkpoint and GameManager.last_checkpoint_id > 0:
		player.global_position = GameManager.last_checkpoint_pos
	else:
		GameManager.last_checkpoint_pos = player.global_position

	camera_rig.set_target(player)
	hud.bind_player(player)
	hud.update_checkpoint_count(GameManager.last_checkpoint_id, total_checkpoints)
	hud.restart_checkpoint_requested.connect(_respawn_at_checkpoint)
	player.died.connect(_respawn_at_checkpoint)

	_update_chunk_culling()


func _process(delta: float) -> void:
	_cull_timer += delta
	if _cull_timer >= 0.25:
		_cull_timer = 0.0
		_update_chunk_culling()


## Override in subclasses (e.g. Level1.gd) to populate chunks, platforms, enemies, and checkpoints.
func _build_level() -> void:
	pass


func _collect_chunks() -> void:
	_chunks.clear()
	for child in chunks_root.get_children():
		if child is ChunkZone:
			_chunks.append(child)


func _update_chunk_culling() -> void:
	if not is_instance_valid(player):
		return
	var px := player.global_position.x
	for chunk in _chunks:
		var active := absf(chunk.center_x - px) <= chunk_cull_distance
		chunk.set_chunk_active(active)


func register_checkpoint(cp: Node) -> void:
	if cp.has_signal("checkpoint_reached"):
		cp.checkpoint_reached.connect(_on_checkpoint_reached)


func _on_checkpoint_reached(cp_id: int) -> void:
	hud.update_checkpoint_count(cp_id, total_checkpoints)
	if cp_id >= total_checkpoints:
		hud.show_toast("ALL %d SHRINES AWAKENED!" % total_checkpoints)
		await get_tree().create_timer(1.2).timeout
		hud.show_victory()
	else:
		hud.show_toast("CHECKPOINT %d / %d SAVED" % [cp_id, total_checkpoints])


func _respawn_at_checkpoint() -> void:
	player.velocity = Vector3.ZERO
	player.global_position = GameManager.last_checkpoint_pos
	player.heal_full()
	hud.show_toast("RETURNED TO SHRINE")
