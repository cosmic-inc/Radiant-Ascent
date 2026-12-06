extends Control
## 3-second pitch-black studio splash screen for cosmic.inc.

@onready var logo_container: CenterContainer = $CenterContainer


func _ready() -> void:
	logo_container.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(logo_container, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(1.4)
	tween.tween_property(logo_container, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(_finish)


func _finish() -> void:
	GameManager.go_to_scene_via_loading("res://scenes/MainMenu.tscn")
