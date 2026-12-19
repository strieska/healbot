class_name GameUI
extends RefCounted

static func screen(parent: Control) -> VBoxContainer:
 var bg := ColorRect.new()
 bg.color = Color("203b4b")
 bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
 parent.add_child(bg)
 var margin := MarginContainer.new()
 margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 for side in ["left", "right", "top", "bottom"]:
  margin.add_theme_constant_override("margin_" + side, 24)
 parent.add_child(margin)
 var scene_root := VBoxContainer.new()
 scene_root.add_theme_constant_override("separation", 12)
 margin.add_child(scene_root)
 return scene_root

static func label(text: String, size := 24) -> Label:
 var l := Label.new()
 l.text = text
 l.add_theme_font_size_override("font_size", size)
 l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 l.add_theme_color_override("font_color", Color("e8f1ed"))
 return l

static func button(text: String, action: Callable) -> Button:
 var b := Button.new()
 b.text = text
 b.custom_minimum_size = Vector2(0, 54)
 b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
 b.add_theme_font_size_override("font_size", 22)
 b.add_theme_color_override("font_color", Color("f6f4e8"))
 tint_button(b, Color("325e75"))
 b.pressed.connect(action)
 return b

static func panel_style(color: Color, border: Color) -> StyleBoxFlat:
 var style := StyleBoxFlat.new()
 style.bg_color = color
 style.border_color = border
 style.set_border_width_all(2)
 style.set_corner_radius_all(8)
 style.set_content_margin_all(8)
 return style

static func tint_button(b: Button, color: Color) -> void:
 b.add_theme_stylebox_override("normal", panel_style(color, color.lightened(0.25)))
 b.add_theme_stylebox_override("hover", panel_style(color.lightened(0.12), color.lightened(0.4)))
 b.add_theme_stylebox_override("pressed", panel_style(color.darkened(0.2), color.lightened(0.5)))
 b.add_theme_stylebox_override("focus", panel_style(Color(0, 0, 0, 0), Color("f6d88c")))

static func color_bar(bar: ProgressBar, color: Color) -> void:
 bar.add_theme_stylebox_override("background", panel_style(Color("101b29"), Color("3b5267")))
 bar.add_theme_stylebox_override("fill", panel_style(color, color.lightened(0.2)))

static func progress(max_value: float) -> ProgressBar:
 var p := ProgressBar.new()
 p.max_value = max_value
 p.value = max_value
 p.show_percentage = false
 p.custom_minimum_size.y = 25
 return p

