extends LevelBase
## Stage 1 - Level 1: The Luminous Wilds (12 Chunks, 12 Checkpoints, Wall-Jump Shafts & Combat Arenas).

const PLAT_FOREST := preload("res://assets/models/platform_forest.glb")
const PLAT_WIDE := preload("res://assets/models/platform_wide.glb")
const WALL_CLIFF := preload("res://assets/models/wall_cliff.glb")
const TREE_MYSTIC := preload("res://assets/models/tree_mystical.glb")
const MOUNTAIN_BG := preload("res://assets/models/mountain_bg.glb")
const FOLIAGE_FG := preload("res://assets/models/foliage_fg.glb")
const CHECKPOINT_SCENE := preload("res://scenes/gameplay/Checkpoint.tscn")
const ENEMY_MELEE := preload("res://scenes/gameplay/EnemyMelee.tscn")
const ENEMY_RANGED := preload("res://scenes/gameplay/EnemyRanged.tscn")


func _build_level() -> void:
	total_checkpoints = 12
	var cursor_x: float = 0.0
	var cursor_y: float = 0.0

	for zone_idx in range(1, 13):
		var chunk := ChunkZone.new()
		chunk.name = "Chunk_%02d" % zone_idx
		chunks_root.add_child(chunk)

		var zone_start_x := cursor_x

		# Entry wide arena platform
		_add_platform(chunk, Vector3(cursor_x, cursor_y, 0.0), true)
		_add_decor(chunk, cursor_x - 3.5, cursor_y, zone_idx)

		# Mid-zone platforming challenge (varied per zone)
		if zone_idx % 3 == 0:
			# Wall-jump cliff climb section
			var wx := cursor_x + 9.0
			_add_wall(chunk, Vector3(wx, cursor_y + 3.5, 0.0))
			_add_wall(chunk, Vector3(wx + 5.2, cursor_y + 5.5, 0.0))
			_add_platform(chunk, Vector3(wx + 10.5, cursor_y + 3.2, 0.0), false)
			_spawn_enemy(chunk, ENEMY_RANGED, Vector3(wx + 10.5, cursor_y + 3.4, 0.0))
			cursor_x = wx + 18.5
			cursor_y += 2.2
		else:
			# Stepping platforms + melee & ranged encounter
			_add_platform(chunk, Vector3(cursor_x + 9.5, cursor_y + 1.2, 0.0), false)
			_spawn_enemy(chunk, ENEMY_MELEE, Vector3(cursor_x + 9.5, cursor_y + 1.3, 0.0))

			_add_platform(chunk, Vector3(cursor_x + 17.5, cursor_y + 2.0, 0.0), false)
			if zone_idx >= 2:
				_spawn_enemy(chunk, ENEMY_RANGED, Vector3(cursor_x + 18.5, cursor_y + 2.2, 0.0))
			cursor_x += 26.5
			cursor_y += 0.6

		# Shrine arena platform + Checkpoint
		_add_platform(chunk, Vector3(cursor_x, cursor_y, 0.0), true)
		if zone_idx >= 4:
			_spawn_enemy(chunk, ENEMY_MELEE, Vector3(cursor_x - 2.5, cursor_y + 0.2, 0.0))

		var cp := CHECKPOINT_SCENE.instantiate()
		cp.checkpoint_id = zone_idx
		cp.position = Vector3(cursor_x + 2.2, cursor_y, 0.0)
		chunk.add_child(cp)
		register_checkpoint(cp)

		_add_decor(chunk, cursor_x + 3.5, cursor_y, zone_idx + 100)
		chunk.center_x = (zone_start_x + cursor_x) * 0.5
		cursor_x += 12.0


func _add_platform(parent: Node3D, pos: Vector3, wide: bool) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos

	var mesh := (PLAT_WIDE if wide else PLAT_FOREST).instantiate()
	body.add_child(mesh)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	var w := 12.0 if wide else 6.0
	var h := 1.5 if wide else 1.2
	shape.size = Vector3(w, h, 3.2)
	col.shape = shape
	col.position = Vector3(0.0, -h * 0.5, 0.0)
	body.add_child(col)
	parent.add_child(body)


func _add_wall(parent: Node3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.add_child(WALL_CLIFF.instantiate())

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 8.0, 3.0)
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)


func _spawn_enemy(parent: Node3D, scene: PackedScene, pos: Vector3) -> void:
	var e := scene.instantiate()
	e.position = pos
	parent.add_child(e)


func _add_decor(parent: Node3D, x: float, y: float, seed_val: int) -> void:
	var tree := TREE_MYSTIC.instantiate()
	var s := 0.95 + float(seed_val % 4) * 0.14
	tree.position = Vector3(x, y - 0.2, -2.8 - float(seed_val % 3) * 0.8)
	tree.scale = Vector3.ONE * s
	parent.add_child(tree)

	if seed_val % 2 == 0:
		var mtn := MOUNTAIN_BG.instantiate()
		mtn.position = Vector3(x + 4.0, y - 4.5, -18.0)
		mtn.scale = Vector3.ONE * 1.45
		parent.add_child(mtn)

	var fg := FOLIAGE_FG.instantiate()
	fg.position = Vector3(x + 1.8, y - 0.9, 3.1)
	fg.scale = Vector3.ONE * 1.3
	parent.add_child(fg)
