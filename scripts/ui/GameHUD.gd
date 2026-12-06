extends CanvasLayer
## In-game HUD with textured Health/Energy bars, checkpoint toast, and pause/victory modals.

signal restart_checkpoint_requested

@onready var hp_bar: TextureProgressBar = $TopLeft/BarsBox/HPBar
@onready var energy_bar: TextureProgressBar = $TopLeft/BarsBox/EnergyBar
@onready var cp_label: Label = $TopLeft/BarsBox/CheckpointLabel
@onready var toast_label: Label = $ToastLabel
@onready var pause_btn: TextureButton = $TopRight/PauseBtn
@onready var pause_modal: PanelContainer = $PauseModal
@onready var resume_btn: Button = $PauseModal/VBox/ResumeBtn
@onready var restart_btn: Button = $PauseModal/VBox/RestartBtn
@onready var menu_btn: Button = $PauseModal/VBox/MenuBtn
@onready var victory_modal: PanelContainer = $VictoryModal
@onready var victory_menu_btn: Button = $VictoryModal/VBox/MenuBtn
@onready var touch_controls: Control = $TouchControls

var _toast_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pause_modal.visible = false
	victory_modal.visible = false
	toast_label.modulate.a = 0.0

	pause_modal.add_theme_stylebox_override("panel", UIStyleHelper.make_panel_style())
	victory_modal.add_theme_stylebox_override("panel", UIStyleHelper.make_panel_style())
	UIStyleHelper.apply_button_style(resume_btn, false)
	UIStyleHelper.apply_button_style(restart_btn, false)
	UIStyleHelper.apply_button_style(menu_btn, false)
	UIStyleHelper.apply_button_style(victory_menu_btn, false)

	pause_btn.pressed.connect(_toggle_pause)
	resume_btn.pressed.connect(_toggle_pause)
	restart_btn.pressed.connect(_on_restart_pressed)
	menu_btn.pressed.connect(_on_menu_pressed)
	victory_menu_btn.pressed.connect(_on_menu_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not victory_modal.visible:
		_toggle_pause()


func bind_player(player: Node) -> void:
	touch_controls.player = player
	player.health_changed.connect(_on_hp_changed)
	player.energy_changed.connect(_on_energy_changed)


func update_checkpoint_count(cp_id: int, total: int = 12) -> void:
	cp_label.text = "SHRINE  %d / %d" % [cp_id, total]


func show_toast(msg: String) -> void:
	toast_label.text = msg
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	toast_label.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(toast_label, "modulate:a", 1.0, 0.25)
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.45)


func show_victory() -> void:
	get_tree().paused = true
	victory_modal.visible = true


func _on_hp_changed(cur: int, max_v: int) -> void:
	hp_bar.max_value = max_v
	hp_bar.value = cur


func _on_energy_changed(cur: float, max_v: float) -> void:
	energy_bar.max_value = max_v
	energy_bar.value = cur


func _toggle_pause() -> void:
	var next := not get_tree().paused
	get_tree().paused = next
	pause_modal.visible = next


func _on_restart_pressed() -> void:
	get_tree().paused = false
	pause_modal.visible = false
	restart_checkpoint_requested.emit()


func _on_menu_pressed() -> void:
	get_tree().paused = false
	GameManager.go_to_scene_via_loading("res://scenes/MainMenu.tscn")
