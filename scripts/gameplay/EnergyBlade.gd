extends Area3D
## Ranged Energy Blade projectile (shared by player and ranged shadow wisps).

@export var speed: float = 20.0
@export var damage: int = 25
@export var lifetime: float = 1.6

var direction: int = 1
var is_enemy_projectile: bool = false
var _timer: float = 0.0


func setup(dir: int, from_enemy: bool = false, dmg: int = 25) -> void:
	direction = dir
	is_enemy_projectile = from_enemy
	damage = dmg
	if from_enemy:
		collision_mask = 1 | 2 # World + Player
		scale = Vector3(0.75, 0.75, 0.75)
	else:
		collision_mask = 1 | 4 # World + Enemy
	rotation.y = 0.0 if direction > 0 else PI


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position.x += float(direction) * speed * delta
	_timer += delta
	if _timer >= lifetime:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(damage, Vector3(float(direction), 0.2, 0.0) * 6.0)
	queue_free()
