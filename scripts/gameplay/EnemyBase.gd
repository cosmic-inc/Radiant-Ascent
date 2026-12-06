extends CharacterBody3D
## Shadow Forest Monster (melee stalker or ranged wisp) with patrol, chase, knockback & hit flash.

enum VariantType { MELEE, RANGED }

@export var variant: VariantType = VariantType.MELEE
@export var max_hp: int = 60
@export var move_speed: float = 3.8
@export var patrol_range: float = 4.5
@export var detect_range: float = 11.0
@export var attack_damage: int = 18
@export var fire_cooldown: float = 2.0

const ENERGY_BLADE_SCENE := preload("res://scenes/gameplay/EnergyBlade.tscn")

@onready var visual: Node3D = $Visual
@onready var hit_area: Area3D = $ContactArea

var _hp: int = 60
var _spawn_pos: Vector3
var _patrol_dir: int = 1
var _fire_timer: float = 1.0
var _flash_timer: float = 0.0
var _player: Node3D = null


func _ready() -> void:
	_hp = max_hp
	_spawn_pos = global_position
	if hit_area:
		hit_area.body_entered.connect(_on_contact_body_entered)


func _physics_process(delta: float) -> void:
	position.z = 0.0

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			visual.scale = Vector3.ONE

	if not is_on_floor() and variant == VariantType.MELEE:
		velocity.y -= 30.0 * delta

	if _player == null or not is_instance_valid(_player):
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			_player = players[0]

	var dist := 999.0
	var dir_to_player := _patrol_dir
	if _player and is_instance_valid(_player):
		dist = absf(_player.global_position.x - global_position.x)
		var dy := absf(_player.global_position.y - global_position.y)
		if dy > 5.0:
			dist = 999.0
		dir_to_player = 1 if _player.global_position.x > global_position.x else -1

	if dist <= detect_range:
		visual.rotation.y = 0.0 if dir_to_player > 0 else PI
		if variant == VariantType.MELEE:
			velocity.x = lerpf(velocity.x, float(dir_to_player) * (move_speed * 1.35), delta * 6.0)
		else:
			velocity.x = lerpf(velocity.x, 0.0, delta * 6.0)
			_fire_timer -= delta
			if _fire_timer <= 0.0:
				_fire_timer = fire_cooldown
				_shoot_at_player(dir_to_player)
	else:
		if absf(global_position.x - _spawn_pos.x) > patrol_range:
			_patrol_dir = -1 if global_position.x > _spawn_pos.x else 1
		visual.rotation.y = 0.0 if _patrol_dir > 0 else PI
		velocity.x = lerpf(velocity.x, float(_patrol_dir) * move_speed, delta * 5.0)

	if variant == VariantType.RANGED:
		velocity.y = sin(Time.get_ticks_msec() * 0.004) * 0.6

	move_and_slide()


func _shoot_at_player(dir: int) -> void:
	var bolt := ENERGY_BLADE_SCENE.instantiate()
	get_parent().add_child(bolt)
	bolt.global_position = global_position + Vector3(float(dir) * 0.9, 1.1, 0.0)
	bolt.setup(dir, true, attack_damage)


func _on_contact_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		var dir := 1.0 if body.global_position.x > global_position.x else -1.0
		body.take_damage(attack_damage, Vector3(dir * 7.5, 5.0, 0.0))


func take_damage(amount: int, knockback: Vector3 = Vector3.ZERO) -> void:
	_hp -= amount
	velocity += knockback
	visual.scale = Vector3(1.22, 0.85, 1.22)
	_flash_timer = 0.12
	if _hp <= 0:
		queue_free()
