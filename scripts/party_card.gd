extends Button

const BRASS := Color("bd965f")
const MUTED := Color("b4d2cc")
const TANK := Color("94d9de")
const NON_TANK := Color("edbd8a")
const PADDING := 8

var member_id: String
var _portrait: FramedPortrait
var _name: Label
var _membership: Label
var _level: Label
var _vitals: Label
var _defenses: Label
var _affinity_row: HBoxContainer
var _affinity: ElementBadge
var _drop_outline: Panel
var _is_slot: bool

func _init(is_slot: bool) -> void:
 _is_slot = is_slot
 # The Party screen handles pointer gestures. The button still supports focus and activation.
 button_mask = 0
 mouse_filter = Control.MOUSE_FILTER_PASS
 size_flags_horizontal = Control.SIZE_EXPAND_FILL
 custom_minimum_size.y = 90 if is_slot else 108

 var body := HBoxContainer.new()
 body.mouse_filter = Control.MOUSE_FILTER_IGNORE
 body.add_theme_constant_override("separation", 10)
 add_child(body)
 body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, PADDING)

 _portrait = FramedPortrait.new(68 if is_slot else 92)
 body.add_child(_portrait)
 var info := VBoxContainer.new()
 info.mouse_filter = Control.MOUSE_FILTER_IGNORE
 info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 info.alignment = BoxContainer.ALIGNMENT_CENTER
 info.add_theme_constant_override("separation", 2)
 body.add_child(info)

 var heading := _line(info)
 _name = _label(18, GameUI.CREAM)
 _name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
 _name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 heading.add_child(_name)
 if not is_slot:
  _membership = _label(13, GameUI.GREEN)
  _membership.text = "In party"
  heading.add_child(_membership)

 var identity := _line(info)
 _level = _label(14, GameUI.GOLD)
 identity.add_child(_level)
 if not is_slot:
  _affinity_row = identity

 var vitals := _line(info)
 _vitals = _label(15, GameUI.CREAM)
 vitals.add_child(_vitals)
 if is_slot:
  _affinity_row = vitals
  _drop_outline = Panel.new()
  _drop_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
  var rim := GameUI.surface(Color("ffd48119"), GameUI.GOLD, 13, 0, false)
  rim.set_border_width_all(3)
  _drop_outline.add_theme_stylebox_override("panel", rim)
  add_child(_drop_outline)
  _drop_outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  _drop_outline.hide()
 else:
  _defenses = _label(13, MUTED)
  info.add_child(_defenses)

func show_member(member: Companion, characters: CharacterProgress, in_party: bool) -> void:
 member_id = member.id
 _portrait.image.texture = member.portrait
 _name.text = member.companion_name
 _level.text = "Lv. %d · %s" % [characters.level(member.id), Companion.role_label(member.role)]
 _level.add_theme_color_override("font_color", TANK if member.role == Companion.Role.TANK else NON_TANK)
 var stats := characters.combat_stats(member.id, member.max_hp, member.attack_damage, member.attributes, member.attack_interval)
 var attributes: CombatAttributes = stats.attributes
 var dps := attributes.boosted_output(stats.damage) / member.attack_interval * (1.0 + member.critical_chance / 100.0 * Combat.CRITICAL_BONUS)
 _vitals.text = "%d HP · %.2f DPS" % [stats.hp, dps]
 if _affinity != null:
  _affinity_row.remove_child(_affinity)
  _affinity.queue_free()
 var affinity := Elements.display_name(attributes.affinity)
 _affinity = ElementBadge.new(attributes.affinity)
 _affinity.mouse_filter = Control.MOUSE_FILTER_IGNORE
 _affinity_row.add_child(_affinity)

 if not _is_slot:
  _membership.visible = in_party
  _defenses.text = GameUI.attributes_summary(attributes)
 var fill := Color("25494c") if _is_slot or in_party else Color("203e48")
 var rim := BRASS if _is_slot else (Color("70a688") if in_party else Color("486c71"))
 GameUI.tint_button(self, fill, rim)

 tooltip_text = "%s\n%s affinity · %.1f%% base crit\n%s" % [
  _name.text, affinity, member.critical_chance, GameUI.attributes_tooltip(attributes),
 ]
 accessibility_name = "%s · %s · %s · %s affinity · %s" % [
  _name.text, _level.text, _vitals.text, affinity, GameUI.attributes_summary(attributes),
 ]
 if in_party:
  accessibility_name += " · In party"

func highlight_drop(enabled: bool) -> void:
 _drop_outline.visible = enabled

func _line(parent: VBoxContainer) -> HBoxContainer:
 var line := HBoxContainer.new()
 line.mouse_filter = Control.MOUSE_FILTER_IGNORE
 line.add_theme_constant_override("separation", 7)
 parent.add_child(line)
 return line

func _label(caption_size: int, ink: Color) -> Label:
 var caption := GameUI.label("", caption_size)
 caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
 caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
 caption.add_theme_color_override("font_color", ink)
 caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
 return caption

class FramedPortrait extends PanelContainer:
 var image := TextureRect.new()

 func _init(dimension: int) -> void:
  custom_minimum_size = Vector2.ONE * dimension
  size_flags_vertical = Control.SIZE_SHRINK_CENTER
  mouse_filter = Control.MOUSE_FILTER_IGNORE
  var style := GameUI.surface(Color("11282e"), BRASS, 6, 3, false)
  style.set_border_width(SIDE_BOTTOM, 3)
  add_theme_stylebox_override("panel", style)
  image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
  image.mouse_filter = Control.MOUSE_FILTER_IGNORE
  add_child(image)
