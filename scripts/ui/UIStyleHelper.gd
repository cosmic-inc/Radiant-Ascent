class_name UIStyleHelper
extends RefCounted
## Builds textured 9-slice StyleBoxes from generated dark-fantasy UI PNGs.


static func make_panel_style() -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/panel_9slice.png")
	sb.texture_margin_left = 24
	sb.texture_margin_top = 24
	sb.texture_margin_right = 24
	sb.texture_margin_bottom = 24
	sb.content_margin_left = 20
	sb.content_margin_top = 18
	sb.content_margin_right = 20
	sb.content_margin_bottom = 18
	return sb


static func apply_button_style(btn: Button, large: bool = true) -> void:
	var norm_path := "res://assets/ui/btn_play_normal.png" if large else "res://assets/ui/btn_small_normal.png"
	var press_path := "res://assets/ui/btn_play_pressed.png" if large else "res://assets/ui/btn_small_pressed.png"

	var sb_norm := StyleBoxTexture.new()
	sb_norm.texture = load(norm_path)
	sb_norm.texture_margin_left = 18
	sb_norm.texture_margin_top = 14
	sb_norm.texture_margin_right = 18
	sb_norm.texture_margin_bottom = 14

	var sb_press := StyleBoxTexture.new()
	sb_press.texture = load(press_path)
	sb_press.texture_margin_left = 18
	sb_press.texture_margin_top = 14
	sb_press.texture_margin_right = 18
	sb_press.texture_margin_bottom = 14

	var sb_hover := sb_norm.duplicate()
	sb_hover.modulate_color = Color(1.12, 1.12, 1.15, 1.0)

	btn.add_theme_stylebox_override("normal", sb_norm)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb_press)
	btn.add_theme_stylebox_override("focus", sb_hover)
	btn.add_theme_color_override("font_color", Color(0.95, 0.85, 0.56, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(0.55, 0.96, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(0.4, 0.9, 0.98, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.42, 0.42, 0.46, 0.7))
