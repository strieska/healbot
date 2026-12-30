class_name SpellButton
extends Button

const STATE_SHADER := preload("res://assets/art/spell_state.gdshader")
const ICON_SIZE := 84

var _art_material: ShaderMaterial
var _selected := false

func _init(spell: HealerSpell) -> void:
 name = spell.id
 accessibility_name = spell.display_name
 var mana_label := String.num(spell.mana_cost, 2).trim_suffix(".0")
 tooltip_text = "%s\n%s mana · %.1fs cast" % [spell.display_name, mana_label, spell.cast_time]
 custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
 size_flags_horizontal = Control.SIZE_SHRINK_CENTER
 GameUI.tint_button(self, Color("203c47"), Color("678587"))
 if spell.icon == null:
  text = spell.display_name
  autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  return
 _art_material = ShaderMaterial.new()
 _art_material.shader = STATE_SHADER
 var artwork := TextureRect.new()
 artwork.texture = spell.icon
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

func set_selected(selected: bool) -> void:
 if _selected == selected:
  return
 _selected = selected
 if _art_material != null:
  _art_material.set_shader_parameter("selected", selected)
 if selected:
  GameUI.tint_button(self, Color("ad6635"), GameUI.GOLD)
 else:
  GameUI.tint_button(self, Color("203c47"), Color("678587"))
