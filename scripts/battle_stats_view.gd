extends HBoxContainer

const RESISTED := Color("7acbfa")
const ARMORED := Color("ffd481")

func _init(combat: Combat) -> void:
 add_theme_constant_override("separation", 14)
 _show_healing(combat)
 _show_damage_done(combat)
 _show_damage_taken(combat.party)

func _show_healing(combat: Combat) -> void:
 var chart := _chart("Healing")
 var total := combat.total_healing()
 _metric(chart, "Healing done", total, total, GameUI.GOLD)
 _metric(chart, "Effective healing", combat.effective_healing, total, GameUI.GREEN)
 _metric(chart, "Overheal", combat.overhealing, total, GameUI.CORAL)
 chart.add_child(GameUI.label("Effective HPS   %.1f" % combat.healing_per_second(), 16))

func _show_damage_done(combat: Combat) -> void:
 var chart := _chart("Damage dealt")
 var scale_hp := 0.0
 for member in combat.party:
  scale_hp = maxf(scale_hp, member.damage_done)
 for member in combat.party:
  var dps := member.damage_done / combat.time if combat.time > 0.0 else 0.0
  var row := _row(chart)
  _name(row, member.display_name)
  _value(row, "%.1f HP · %.1f DPS" % [member.damage_done, dps], GameUI.GOLD)
  _bar(chart, member.damage_done, scale_hp, GameUI.GOLD)

func _show_damage_taken(party: Array[Combat.Combatant]) -> void:
 var chart := _chart("Damage taken")
 var ranked: Array[Combat.Combatant] = party.duplicate()
 ranked.sort_custom(func(a: Combat.Combatant, b: Combat.Combatant) -> bool: return a.damage_taken > b.damage_taken)
 var scale_hp := 0.0
 for member in ranked:
  var total := member.damage_taken + member.damage_prevented_by_armor + member.damage_prevented_by_resistance
  scale_hp = maxf(scale_hp, total)
 var legend := _row(chart)
 legend.add_spacer(false)
 _defense_value(legend, "HP lost", GameUI.CORAL)
 _defense_value(legend, "Armor", ARMORED).tooltip_text = "Physical damage prevented by Armor."
 _defense_value(legend, "Resistance", RESISTED).tooltip_text = "Elemental damage prevented by Resistance."
 for member in ranked:
  var entry := VBoxContainer.new()
  entry.add_theme_constant_override("separation", 3)
  chart.add_child(entry)
  var row := _row(entry)
  _name(row, member.display_name)
  _defense_value(row, "%.1f" % member.damage_taken, GameUI.CORAL)
  _defense_value(row, "%.1f" % member.damage_prevented_by_armor, ARMORED)
  _defense_value(row, "%.1f" % member.damage_prevented_by_resistance, RESISTED)
  _damage_taken_bar(entry, member, scale_hp)

func _damage_taken_bar(entry: VBoxContainer, member: Combat.Combatant, scale_hp: float) -> void:
 var bar := HBoxContainer.new()
 bar.custom_minimum_size.y = 8
 bar.add_theme_constant_override("separation", 0)
 bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
 entry.add_child(bar)
 var total := member.damage_taken + member.damage_prevented_by_armor + member.damage_prevented_by_resistance
 var scale := scale_hp if scale_hp > 0.0 else 1.0
 _bar_segment(bar, member.damage_taken / scale, GameUI.CORAL)
 _bar_segment(bar, member.damage_prevented_by_armor / scale, ARMORED)
 _bar_segment(bar, member.damage_prevented_by_resistance / scale, RESISTED)
 _bar_segment(bar, (scale - total) / scale, Color("102b34"))

func _bar_segment(bar: HBoxContainer, ratio: float, color: Color) -> void:
 if ratio <= 0.0:
  return
 var segment := ColorRect.new()
 segment.color = color
 segment.mouse_filter = Control.MOUSE_FILTER_IGNORE
 segment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 segment.size_flags_stretch_ratio = ratio
 bar.add_child(segment)

func _chart(title: String) -> VBoxContainer:
 var panel := GameUI.panel(Color("173b44f2"), Color("5e9d8e"), 12)
 panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 add_child(panel)
 var chart := VBoxContainer.new()
 chart.add_theme_constant_override("separation", 7)
 panel.add_child(chart)
 chart.add_child(GameUI.heading(title, 21))
 return chart

func _metric(chart: VBoxContainer, title: String, hp: float, scale_hp: float, color: Color) -> void:
 var row := _row(chart)
 _name(row, title)
 _value(row, "%.1f HP" % hp, color)
 _bar(chart, hp, scale_hp, color)

func _row(parent: VBoxContainer) -> HBoxContainer:
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation", 10)
 parent.add_child(row)
 return row

func _name(row: HBoxContainer, title: String) -> void:
 var label := GameUI.label(title, 16)
 label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
 label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
 row.add_child(label)

func _value(row: HBoxContainer, text: String, color: Color) -> Label:
 var label := GameUI.label(text, 16)
 label.add_theme_color_override("font_color", color)
 row.add_child(label)
 return label

func _defense_value(row: HBoxContainer, text: String, color: Color) -> Label:
 var label := _value(row, text, color)
 label.custom_minimum_size.x = 82
 label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
 return label

func _bar(chart: VBoxContainer, value: float, scale_hp: float, color: Color) -> void:
 var bar := GameUI.progress(scale_hp if scale_hp > 0.0 else 1.0)
 bar.custom_minimum_size.y = 8
 bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
 bar.step = 0.0
 bar.value = value
 GameUI.color_bar(bar, color)
 chart.add_child(bar)
