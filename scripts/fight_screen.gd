class_name FightScreen
extends Control

signal finished(won: bool)
signal left

const DRAG_THRESHOLD := 18.0

var encounter: EncounterConfig
var combat: Combat
var _selected_spell := 0
var _feedback := ""
var frames: Array[Button] = []
var bars: Array[ProgressBar] = []
var spell_buttons: Array[Button] = []
var boss_bar: ProgressBar
var cast_bar: ProgressBar
var cast_label: Label
var mana_bar: ProgressBar
var mana_label: Label
var battlefield: Control
var drag_feedback: Control
var _drag_spell := -1
var _drag_origin := Vector2.ZERO
var _dragging := false
var _pause_button: Button
var _pause_overlay: ColorRect

func _ready() -> void:
 var scene_root := GameUI.screen(self)
 var header := HBoxContainer.new()
 scene_root.add_child(header)
 var title := GameUI.label(encounter.encounter_name.to_upper(), 24)
 title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 header.add_child(title)
 _pause_button = GameUI.button("Pause", _pause)
 header.add_child(_pause_button)
 var columns := HBoxContainer.new()
 columns.add_theme_constant_override("separation", 14)
 columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
 scene_root.add_child(columns)

 # Party targets sit under the left thumb in a two-by-two grid.
 var party_grid := GridContainer.new()
 party_grid.columns = 2
 party_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 party_grid.size_flags_stretch_ratio = 1.15
 party_grid.add_theme_constant_override("h_separation", 10)
 party_grid.add_theme_constant_override("v_separation", 10)
 columns.add_child(party_grid)
 for i in range(combat.party.size()):
  var frame := Button.new()
  frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
  frame.custom_minimum_size = Vector2(150, 100)
  GameUI.tint_button(frame, Color("254f4a"))
  frame.pressed.connect(_select_target.bind(i))
  party_grid.add_child(frame)
  var box := VBoxContainer.new()
  box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  box.alignment = BoxContainer.ALIGNMENT_CENTER
  box.mouse_filter = Control.MOUSE_FILTER_IGNORE
  frame.add_child(box)
  var name_label := GameUI.label(combat.party[i].display_name, 18)
  name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
  box.add_child(name_label)
  var bar := GameUI.progress(combat.party[i].max_hp)
  GameUI.color_bar(bar, Color("53ba80"))
  bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
  box.add_child(bar)
  var hint := GameUI.label("Tap to heal", 14)
  hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
  box.add_child(hint)
  frames.append(frame)
  bars.append(bar)

 var center := VBoxContainer.new()
 center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 center.size_flags_stretch_ratio = 1.0
 center.add_theme_constant_override("separation", 10)
 columns.add_child(center)
 center.add_child(GameUI.label(encounter.boss_name.to_upper(), 18))
 boss_bar = GameUI.progress(encounter.boss_health)
 GameUI.color_bar(boss_bar, Color("d46769"))
 center.add_child(boss_bar)
 battlefield = preload("res://scripts/battlefield.gd").new()
 battlefield.size_flags_vertical = Control.SIZE_EXPAND_FILL
 battlefield.custom_minimum_size.y = 145
 battlefield.mouse_filter = Control.MOUSE_FILTER_IGNORE
 center.add_child(battlefield)
 mana_label = GameUI.label("Mana", 16)
 center.add_child(mana_label)
 mana_bar = GameUI.progress(Combat.MAX_MANA)
 GameUI.color_bar(mana_bar, Color("539bdd"))
 center.add_child(mana_bar)
 cast_label = GameUI.label("Tap a party member to heal", 16)
 cast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 cast_label.custom_minimum_size.y = 42
 center.add_child(cast_label)
 cast_bar = GameUI.progress(1.0)
 GameUI.color_bar(cast_bar, Color("e8b75b"))
 cast_bar.value = 0
 center.add_child(cast_bar)

 # Spell choices sit beneath the right thumb.
 var spells_column := VBoxContainer.new()
 spells_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 spells_column.size_flags_stretch_ratio = 0.9
 spells_column.add_theme_constant_override("separation", 10)
 columns.add_child(spells_column)
 for i in range(Combat.SPELLS.size()):
  var spell: Dictionary = Combat.SPELLS[i]
  var spell_button := Button.new()
  spell_button.text = "%s\n%d mana · %.1fs" % [spell.name, spell.cost, spell.time]
  spell_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
  spell_button.custom_minimum_size = Vector2(210, 75)
  spell_button.add_theme_font_size_override("font_size", 18)
  var spell_colors := [Color("4d6f9c"), Color("9c6657"), Color("80639b")]
  GameUI.tint_button(spell_button, spell_colors[i])
  spell_button.pressed.connect(_choose_spell.bind(i))
  spells_column.add_child(spell_button)
  spell_buttons.append(spell_button)
 drag_feedback = preload("res://scripts/drag_feedback.gd").new()
 drag_feedback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 drag_feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(drag_feedback)
 _update_display()

func _input(event: InputEvent) -> void:
 if _pause_overlay != null or combat.outcome != Combat.Outcome.ACTIVE:
  return
 if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
  if event.pressed:
   for i in range(spell_buttons.size()):
    if not Combat.SPELLS[i].group and spell_buttons[i].get_global_rect().has_point(event.position):
     _drag_spell = i
     _drag_origin = event.position
     _dragging = false
     drag_feedback.points.assign([event.position])
     drag_feedback.target_rect = Rect2()
     drag_feedback.queue_redraw()
     break
  elif _drag_spell >= 0:
   if _dragging:
    for i in range(frames.size()):
     if frames[i].get_global_rect().has_point(event.position):
      _request_cast(_drag_spell, i)
      break
   _clear_drag()
 elif event is InputEventMouseMotion and _drag_spell >= 0:
  if event.position.distance_to(_drag_origin) >= DRAG_THRESHOLD:
   _dragging = true
  drag_feedback.points.append(event.position)
  if drag_feedback.points.size() > 18:
   drag_feedback.points.pop_front()
  drag_feedback.target_rect = Rect2()
  if _dragging:
   for frame in frames:
    if frame.get_global_rect().has_point(event.position):
     drag_feedback.target_rect = frame.get_global_rect()
     break
  drag_feedback.queue_redraw()

func _clear_drag() -> void:
 _drag_spell = -1
 _dragging = false
 drag_feedback.points.clear()
 drag_feedback.target_rect = Rect2()
 drag_feedback.queue_redraw()

func _choose_spell(index: int) -> void:
 if _pause_overlay != null:
  return
 if Combat.SPELLS[index].group:
  _request_cast(index, -1)
  return
 if combat.casting_spell != index:
  combat.cancel_cast()
 _selected_spell = index
 _feedback = ""
 _update_display()

func _select_target(index: int) -> void:
 if _pause_overlay == null:
  _request_cast(_selected_spell, index)

func _request_cast(spell_index: int, party_index: int) -> void:
 if combat.try_cast(spell_index, party_index):
  _selected_spell = spell_index
  _feedback = ""
 else:
  _feedback = "Not enough mana for " + Combat.SPELLS[spell_index].name
 _update_display()

func _pause() -> void:
 if _pause_overlay != null:
  return
 _clear_drag()
 _pause_button.disabled = true
 battlefield.set_process(false)
 _pause_overlay = ColorRect.new()
 _pause_overlay.color = Color(0, 0, 0, 0.8)
 _pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(_pause_overlay)

 var box := VBoxContainer.new()
 box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 box.offset_left = -150
 box.offset_right = 150
 box.offset_top = -110
 box.offset_bottom = 110
 box.add_theme_constant_override("separation", 12)
 _pause_overlay.add_child(box)
 box.add_child(GameUI.label("PAUSED", 32))
 var resume := GameUI.button("Resume", _resume)
 box.add_child(resume)
 box.add_child(GameUI.button("Back to level select", func(): left.emit()))
 resume.grab_focus()

func _resume() -> void:
 if _pause_overlay == null:
  return
 remove_child(_pause_overlay)
 _pause_overlay.queue_free()
 _pause_overlay = null
 _pause_button.disabled = false
 _pause_button.grab_focus()
 battlefield.set_process(true)

func _process(delta: float) -> void:
 if _pause_overlay != null:
  return
 combat.advance(delta)
 if combat.outcome != Combat.Outcome.ACTIVE:
  finished.emit(combat.outcome == Combat.Outcome.VICTORY)
  return
 _update_display()

func _update_display() -> void:
 boss_bar.value = combat.boss_hp
 for i in range(combat.party.size()):
  var member := combat.party[i]
  bars[i].value = member.hp
  if member.impact_until > combat.time:
   frames[i].modulate = Color("ff8181")
  elif member.heal_until > combat.time:
   frames[i].modulate = Color("91ffb5")
  else:
   frames[i].modulate = Color("fff0a8") if i == combat.target else Color.WHITE
 mana_bar.value = combat.mana
 mana_label.text = "Mana %d / %d" % [int(combat.mana), int(Combat.MAX_MANA)]
 for i in range(spell_buttons.size()):
  spell_buttons[i].modulate = Color("fff0a8") if i == _selected_spell else Color(0.78, 0.78, 0.78)
 if combat.casting_spell >= 0:
  var spell: Dictionary = Combat.SPELLS[combat.casting_spell]
  cast_bar.max_value = spell.time
  cast_bar.value = combat.time - combat.cast_started_at
  var recipient := combat.party[combat.target].display_name if combat.target >= 0 else "party"
  cast_label.text = "Casting %s on %s" % [spell.name, recipient]
  if not _feedback.is_empty():
   cast_label.text += "\n" + _feedback
 else:
  cast_bar.value = 0.0
  if not _feedback.is_empty():
   cast_label.text = _feedback
  elif Combat.SPELLS[_selected_spell].group:
   cast_label.text = "Tap a party member or Group Heal to cast"
  else:
   cast_label.text = "Tap a party member to heal"
