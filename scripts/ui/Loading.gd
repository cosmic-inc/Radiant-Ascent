extends Control
## Mystical dark-forest loading screen with fireflies and thin glowing progress bar.

@onready var progress_bar: ProgressBar = $BottomPanel/VBox/ProgressBar
@onready var status_label: Label = $BottomPanel/VBox/StatusLabel

var _target: String = ""
var _progress := [0.0]
var _min_wait: float = 0.65
var _elapsed: float = 0.0
var _done: bool = false


func _ready() -> void:
	_target = GameManager.target_scene_path
	if _target.is_empty():
		_target = "res://scenes/MainMenu.tscn"

	# Style thin glowing golden/cyan progress bar
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.07, 0.10, 0.9)
	bg.border_color = Color(0.75, 0.58, 0.24, 0.7)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(3)

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.24, 0.90, 0.96, 1.0)
	fill.border_color = Color(0.92, 0.76, 0.36, 1.0)
	fill.border_width_right = 3
	fill.set_corner_radius_all(3)

	progress_bar.add_theme_stylebox_override("background", bg)
	progress_bar.add_theme_stylebox_override("fill", fill)
	progress_bar.value = 0.0

	ResourceLoader.load_threaded_request(_target)


func _process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta
	var status := ResourceLoader.load_threaded_get_status(_target, _progress)
	var pct := clampf(float(_progress[0]) * 100.0, 0.0, 100.0)
	var visual_pct := minf(pct, (_elapsed / _min_wait) * 100.0)
	progress_bar.value = lerpf(progress_bar.value, visual_pct, delta * 10.0)

	if status == ResourceLoader.THREAD_LOAD_LOADED and _elapsed >= _min_wait:
		_done = true
		progress_bar.value = 100.0
		status_label.text = "ENTERING THE WILDS..."
		var packed := ResourceLoader.load_threaded_get(_target) as PackedScene
		if packed:
			get_tree().change_scene_to_packed(packed)
		else:
			get_tree().change_scene_to_file(_target)
	elif status == ResourceLoader.THREAD_LOAD_FAILED:
		_done = true
		status_label.text = "LOADING FAILED"
