extends Area3D
## Glowing Checkpoint Shrine that saves progress locally on contact.

signal checkpoint_reached(checkpoint_id: int)

@export var checkpoint_id: int = 1

@onready var glow_light: OmniLight3D = $GlowLight
@onready var burst_particles: CPUParticles3D = $BurstParticles

var _activated: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if GameManager.last_checkpoint_id >= checkpoint_id and GameManager.has_save():
		_set_lit_state()


func _on_body_entered(body: Node3D) -> void:
	if _activated or not body.is_in_group("player"):
		return
	_set_lit_state()
	burst_particles.emitting = true
	AudioManager.play_sfx("checkpoint")
	GameManager.save_checkpoint(checkpoint_id, global_position + Vector3(0.0, 0.8, 0.0))
	if body.has_method("heal_full"):
		body.heal_full()
	checkpoint_reached.emit(checkpoint_id)


func _set_lit_state() -> void:
	_activated = true
	glow_light.light_color = Color(0.25, 0.96, 1.0, 1.0)
	glow_light.light_energy = 3.2
