class_name FightScreen
extends Control

signal finished(won: bool)
signal left

const DRAG_THRESHOLD := 18.0

var encounter: EncounterConfig
var combat: Combat
var companions: Array[Companion]
var _selected_spell := 0
var _feedback := ""
var frames: Array[Button] = []
var bars: Array[ProgressBar] = []
var spell_buttons: Array[SpellButton] = []
var hp_labels: Array[Label] = []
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
 var scene_root := GameUI.screen(self, true, 0.9)
 var header := HBoxContainer.new()
 scene_root.add_child(header)
 var title := GameUI.heading(encounter.encounter_name, 32)
 title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
 title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 header.add_child(title)
 _pause_button = GameUI.button("Pause", _pause, MenuButtonTrim.Icon.PAUSE)
 header.add_child(_pause_button)

 var columns := HBoxContainer.new()
 columns.add_theme_constant_override("separation", 13)
 columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
 scene_root.add_child(columns)
 _build_party_panel(columns)
 _build_stage(columns)
 _build_spell_panel(columns)
 drag_feedback = preload("res://scripts/drag_feedback.gd").new()
 drag_feedback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 drag_feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(drag_feedback)
 _update_display()

func _build_party_panel(columns: HBoxContainer) -> void:
 var panel := GameUI.panel(Color("173b44"), Color("3b7072"), 11)
 columns.add_child(panel)
 var content := VBoxContainer.new()
 content.add_theme_constant_override("separation", 12)
 panel.add_child(content)
 content.add_child(GameUI.heading("Party", 21))
 var grid := GridContainer.new()
 grid.columns = 2
 grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
 grid.add_theme_constant_override("h_separation", 8)
 grid.add_theme_constant_override("v_separation", 8)
 content.add_child(grid)

 for i in range(combat.party.size()):
  var member := combat.party[i]
  var identity := member.display_name.split(" · ", true, 1)
  var role := identity[1] if identity.size() == 2 else "Damage"
  var accent := GameUI.GREEN if role == "Healer" else (Color("79dcdd") if role == "Tank" else Color("ffc575"))
  var frame := Button.new()
  frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
  frame.custom_minimum_size = Vector2(139, 103)
  GameUI.tint_button(frame, Color("244f56"), accent.darkened(0.35))
  frame.pressed.connect(_select_target.bind(i))
  frame.tooltip_text = member.display_name
  grid.add_child(frame)
  frames.append(frame)

  var info := VBoxContainer.new()
  info.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  info.offset_left = 9
  info.offset_right = -9
  info.alignment = BoxContainer.ALIGNMENT_CENTER
  info.mouse_filter = Control.MOUSE_FILTER_IGNORE
  frame.add_child(info)
  var badge := GameUI.panel(Color("173b44"), accent, 3)
  badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
  badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
  badge.custom_minimum_size = Vector2(63, 63)
  info.add_child(badge)
  if i > 0 and companions[i - 1].portrait != null:
   var portrait := TextureRect.new()
   portrait.texture = companions[i - 1].portrait
   portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
   portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
   portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
   badge.add_child(portrait)
  else:
   var mark := GameUI.heading("✚" if i == 0 else "◆", 32)
   mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
   mark.add_theme_color_override("font_color", accent)
   mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
   badge.add_child(mark)
  var name_label := GameUI.heading(identity[0], 21)
  name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
  var role_label := GameUI.label(role.to_upper(), 12)
  role_label.add_theme_color_override("font_color", accent)
  var bar := GameUI.progress(member.max_hp)
  GameUI.color_bar(bar, accent)
  var health := GameUI.label("", 13)
  for control in [name_label, role_label, bar, health]:
   control.mouse_filter = Control.MOUSE_FILTER_IGNORE
   info.add_child(control)
  bars.append(bar)
  hp_labels.append(health)

func _build_stage(columns: HBoxContainer) -> void:
 var panel := GameUI.panel(Color("163840"), Color("5e9d8e"), 10)
 panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 columns.add_child(panel)
 var center := VBoxContainer.new()
 center.add_theme_constant_override("separation", 6)
 panel.add_child(center)
 var banner := HBoxContainer.new()
 banner.add_theme_constant_override("separation", 14)
 center.add_child(banner)
 var boss_name := GameUI.heading(encounter.boss_name, 21)
 banner.add_child(boss_name)
 boss_bar = GameUI.progress(encounter.boss_health)
 boss_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 boss_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
 GameUI.color_bar(boss_bar, GameUI.CORAL)
 banner.add_child(boss_bar)

 battlefield = preload("res://scripts/battlefield.gd").new()
 battlefield.combat = combat
 battlefield.companions = companions
 battlefield.size_flags_vertical = Control.SIZE_EXPAND_FILL
 battlefield.custom_minimum_size.y = 175
 battlefield.mouse_filter = Control.MOUSE_FILTER_IGNORE
 center.add_child(battlefield)

 var mana_row := HBoxContainer.new()
 mana_row.add_theme_constant_override("separation", 12)
 center.add_child(mana_row)
 mana_label = GameUI.label("Mana", 15)
 mana_label.custom_minimum_size.x = 125
 mana_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
 mana_row.add_child(mana_label)
 mana_bar = GameUI.progress(Combat.MAX_MANA)
 mana_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 mana_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
 GameUI.color_bar(mana_bar, Color("66cfee"))
 mana_row.add_child(mana_bar)

 cast_label = GameUI.label("", 15)
 cast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 cast_label.custom_minimum_size.y = 39
 center.add_child(cast_label)
 cast_bar = GameUI.progress(1.0)
 cast_bar.custom_minimum_size.y = 9
 GameUI.color_bar(cast_bar, GameUI.GOLD)
 cast_bar.value = 0
 center.add_child(cast_bar)

func _build_spell_panel(columns: HBoxContainer) -> void:
 var rail := GameUI.panel(Color("183741"), Color("53787b"), 11)
 columns.add_child(rail)
 var stack := VBoxContainer.new()
 stack.alignment = BoxContainer.ALIGNMENT_CENTER
 stack.add_theme_constant_override("separation", 13)
 rail.add_child(stack)
 stack.add_child(GameUI.heading("Spells", 20))
 for i in range(Combat.SPELLS.size()):
  var spell_button := SpellButton.new(i, Combat.SPELLS[i])
  spell_button.pressed.connect(_choose_spell.bind(i))
  stack.add_child(spell_button)
  spell_buttons.append(spell_button)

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
 box.add_child(GameUI.heading("Paused", 36))
 var resume := GameUI.button("Resume", _resume, MenuButtonTrim.Icon.RESUME)
 box.add_child(resume)
 box.add_child(GameUI.button("Back to level select", func(): left.emit(), MenuButtonTrim.Icon.BACK))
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
  hp_labels[i].text = "%d / %d HP" % [ceili(member.hp), ceili(member.max_hp)]
  if member.impact_until > combat.time:
   frames[i].modulate = Color("ff8181")
  elif member.heal_until > combat.time:
   frames[i].modulate = Color("91ffb5")
  else:
   frames[i].modulate = Color("fff0a8") if i == combat.target else Color.WHITE
 mana_bar.value = combat.mana
 mana_label.text = "Mana %d / %d" % [int(combat.mana), int(Combat.MAX_MANA)]
 for i in range(spell_buttons.size()):
  spell_buttons[i].set_selected(i == _selected_spell)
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
   cast_label.text = "Tap the selected spell or a party member to cast again"
  else:
   cast_label.text = "Tap a party member to heal"
