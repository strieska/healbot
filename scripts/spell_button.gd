class_name SpellButton
extends Button

const ART := [
 preload("res://assets/art/greater_heal.png"),
 preload("res://assets/art/quick_heal.png"),
 preload("res://assets/art/group_heal.png"),
]
const STATE_SHADER := preload("res://assets/art/spell_state.gdshader")
const ICON_SIZE := 84

var _art_material: ShaderMaterial
var _selected := false

func _init(index: int, spell: Dictionary) -> void:
 name = spell.name.replace(" ", "")
 tooltip_text = "%s\n%d mana · %.1fs cast" % [spell.name, spell.cost, spell.time]
 custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
 size_flags_horizontal = Control.SIZE_SHRINK_CENTER
 _art_material = ShaderMaterial.new()
 _art_material.shader = STATE_SHADER
 var artwork := TextureRect.new()
 artwork.texture = ART[index]
 artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
 artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
 artwork.material = _art_material
 artwork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 artwork.offset_left = 6
 artwork.offset_top = 6
 artwork.offset_right = -6
 artwork.offset_bottom = -6
 add_child(artwork)
 GameUI.tint_button(self, Color("203c47"), Color("678587"))

func set_selected(selected: bool) -> void:
 if _selected == selected:
  return
 _selected = selected
 _art_material.set_shader_parameter("selected", selected)
 if selected:
  GameUI.tint_button(self, Color("ad6635"), GameUI.GOLD)
 else:
  GameUI.tint_button(self, Color("203c47"), Color("678587"))
