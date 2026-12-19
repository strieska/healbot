class_name GameUI
extends RefCounted

const COVER := preload("res://assets/art/hearthwood.jpg")
const INK := Color("102b32")
const CREAM := Color("fff3d4")
const GOLD := Color("ffd481")
const TEAL := Color("20776d")
const GREEN := Color("a6e76b")
const CORAL := Color("f47e68")

static func screen(parent: Control, show_art := true, shade := 0.78) -> VBoxContainer:
 var bg := ColorRect.new()
 bg.color = INK
 bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
 parent.add_child(bg)
 if show_art:
  var art := TextureRect.new()
  art.texture = COVER
  art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
  art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  art.mouse_filter = Control.MOUSE_FILTER_IGNORE
  parent.add_child(art)
  if shade > 0.0:
   var veil := ColorRect.new()
   veil.color = Color(INK, shade)
   veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
   veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
   parent.add_child(veil)
 var margin := MarginContainer.new()
 margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 for side in ["left", "right", "top", "bottom"]:
  margin.add_theme_constant_override("margin_" + side, 22)
 parent.add_child(margin)
 var root := VBoxContainer.new()
 root.add_theme_constant_override("separation", 13)
 margin.add_child(root)
 return root

static func label(text: String, size := 24) -> Label:
 var caption := Label.new()
 caption.text = text
 caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 caption.add_theme_font_size_override("font_size", size)
 caption.add_theme_color_override("font_color", CREAM)
 return caption

static func heading(text: String, size := 38) -> Label:
 var title := label(text, size)
 var font := FontVariation.new()
 font.base_font = title.get_theme_font("font")
 font.variation_embolden = 1.15
 title.add_theme_font_override("font", font)
 title.add_theme_color_override("font_outline_color", Color("153737"))
 title.add_theme_constant_override("outline_size", 5)
 title.add_theme_color_override("font_shadow_color", Color("0d252b"))
 title.add_theme_constant_override("shadow_offset_y", 4)
 return title

const MENU_BUTTON_SIZE := Vector2(248, 56)

static func button(text: String, action: Callable, symbol: MenuButtonTrim.Icon) -> Button:
 var control := Button.new()
 control.text = text
 decorate_menu_button(control, symbol)
 control.pressed.connect(action)
 return control

static func decorate_menu_button(control: Button, symbol: MenuButtonTrim.Icon) -> void:
 var color := Color("294c51")
 if symbol in [MenuButtonTrim.Icon.ENCOUNTER, MenuButtonTrim.Icon.CONFIRM, MenuButtonTrim.Icon.RESUME]:
  color = Color("30614e")
 elif symbol == MenuButtonTrim.Icon.EXIT:
  color = Color("604140")

 control.custom_minimum_size = MENU_BUTTON_SIZE
 control.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
 control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
 control.clip_text = true
 control.add_theme_font_size_override("font_size", 18)
 for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
  control.add_theme_color_override(state, CREAM)
 control.add_theme_color_override("font_disabled_color", CREAM.darkened(0.35))
 control.add_theme_stylebox_override("normal", _menu_style(color, Color("c99159")))
 control.add_theme_stylebox_override("hover", _menu_style(color.lightened(0.14), GOLD))
 control.add_theme_stylebox_override("pressed", _menu_style(color.darkened(0.15), Color("dfaa69")))
 control.add_theme_stylebox_override("focus", _menu_style(Color.TRANSPARENT, GOLD, false))
 control.add_theme_stylebox_override("disabled", _menu_style(color.darkened(0.24), Color("836e55")))
 var trim := MenuButtonTrim.new(symbol)
 trim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 control.add_child(trim)

static func _menu_style(color: Color, rim: Color, shadow := true) -> StyleBoxFlat:
 var style := surface(color, rim, 10, 8, shadow)
 style.set_border_width(SIDE_BOTTOM, 4 if shadow else 2)
 style.set_content_margin(SIDE_LEFT, 49)
 style.set_content_margin(SIDE_RIGHT, 19)
 return style

static func tint_button(button_control: Button, color: Color, accent := Color.TRANSPARENT) -> void:
 var border := color.lightened(0.35) if accent == Color.TRANSPARENT else accent
 button_control.add_theme_stylebox_override("normal", surface(color, border, 13, 9))
 button_control.add_theme_stylebox_override("hover", surface(color.lightened(0.13), border.lightened(0.18), 13, 9))
 button_control.add_theme_stylebox_override("pressed", surface(color.darkened(0.14), border, 13, 9))
 button_control.add_theme_stylebox_override("focus", surface(Color.TRANSPARENT, GOLD, 13, 9, false))
 button_control.add_theme_stylebox_override("disabled", surface(color.darkened(0.28), border.darkened(0.35), 13, 9))

static func surface(color: Color, border: Color, radius: int, margin: int, shadow := true) -> StyleBoxFlat:
 var style := StyleBoxFlat.new()
 style.bg_color = color
 style.border_color = border
 style.set_border_width_all(2)
 style.set_corner_radius_all(radius)
 style.set_content_margin_all(margin)
 if shadow:
  style.shadow_color = Color("091b2488")
  style.shadow_size = 3
  style.shadow_offset = Vector2(0, 3)
 return style

static func panel(color := Color("163f47"), border := Color("39747a"), padding := 14) -> PanelContainer:
 var card := PanelContainer.new()
 card.add_theme_stylebox_override("panel", surface(color, border, 17, padding))
 return card

static func color_bar(bar: ProgressBar, color: Color) -> void:
 bar.add_theme_stylebox_override("background", surface(Color("102b34"), Color("29515a"), 7, 0, false))
 bar.add_theme_stylebox_override("fill", surface(color, color.lightened(0.28), 7, 0, false))

static func progress(max_value: float) -> ProgressBar:
 var bar := ProgressBar.new()
 bar.max_value = max_value
 bar.value = max_value
 bar.show_percentage = false
 bar.custom_minimum_size.y = 14
 return bar
