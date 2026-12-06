extends Node3D
## Live 2.5D forest main menu with swaying mystical trees, fireflies, and textured dark-fantasy UI.

@onready var cam: Camera3D = $Camera3D
@onready var tree_group: Node3D = $Trees
@onready var play_btn: Button = $UILayer/MenuRoot/ButtonsBox/PlayBtn
@onready var continue_btn: Button = $UILayer/MenuRoot/ButtonsBox/ContinueBtn
@onready var settings_btn: Button = $UILayer/MenuRoot/ButtonsBox/SettingsBtn
@onready var settings_panel: PanelContainer = $UILayer/SettingsModal
@onready var sfx_slider: HSlider = $UILayer/SettingsModal/VBox/SfxRow/SfxSlider
@onready var opacity_slider: HSlider = $UILayer/SettingsModal/VBox/OpacityRow/OpacitySlider
@onready var particles_check: CheckButton = $UILayer/SettingsModal/VBox/ParticlesCheck
@onready var close_settings_btn: Button = $UILayer/SettingsModal/VBox/CloseBtn

var _time: float = 0.0
var _base_cam_pos: Vector3


func _ready() -> void:
	_base_cam_pos = cam.position
	UIStyleHelper.apply_button_style(play_btn, true)
	UIStyleHelper.apply_button_style(continue_btn, false)
	UIStyleHelper.apply_button_style(settings_btn, false)
	UIStyleHelper.apply_button_style(close_settings_btn, false)
	settings_panel.add_theme_stylebox_override("panel", UIStyleHelper.make_panel_style())

	continue_btn.disabled = not GameManager.has_save()
	settings_panel.visible = false

	sfx_slider.value = float(GameManager.settings.get("sfx_volume", 0.85))
	opacity_slider.value = float(GameManager.settings.get("touch_opacity", 0.85))
	particles_check.button_pressed = bool(GameManager.settings.get("particles_enabled", true))

	play_btn.pressed.connect(_on_play_pressed)
	continue_btn.pressed.connect(_on_continue_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	close_settings_btn.pressed.connect(_on_close_settings)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	opacity_slider.value_changed.connect(_on_opacity_changed)
	particles_check.toggled.connect(_on_particles_toggled)

	play_btn.grab_focus()


func _process(delta: float) -> void:
	_time += delta
	cam.position.x = _base_cam_pos.x + sin(_time * 0.35) * 0.55
	cam.position.y = _base_cam_pos.y + cos(_time * 0.28) * 0.18

	var idx := 0
	for child in tree_group.get_children():
		if child is Node3D:
			child.rotation.z = sin(_time * 1.1 + idx * 1.3) * 0.028
			idx += 1


func _on_play_pressed() -> void:
	AudioManager.play_sfx("checkpoint")
	GameManager.start_new_game()


func _on_continue_pressed() -> void:
	AudioManager.play_sfx("checkpoint")
	GameManager.continue_game()


func _on_settings_pressed() -> void:
	AudioManager.play_sfx("slash1")
	settings_panel.visible = true


func _on_close_settings() -> void:
	AudioManager.play_sfx("slash2")
	GameManager.save_settings()
	settings_panel.visible = false


func _on_sfx_changed(val: float) -> void:
	GameManager.settings["sfx_volume"] = val


func _on_opacity_changed(val: float) -> void:
	GameManager.settings["touch_opacity"] = val


func _on_particles_toggled(pressed: bool) -> void:
	GameManager.settings["particles_enabled"] = pressed
	$Fireflies.emitting = pressed
