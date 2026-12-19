extends Control

const MAX_HP := 100.0
const MAX_MANA := 100.0
const MANA_REGEN := 3.0
const SPELLS := [
 {"name": "Greater Heal", "time": 2.5, "heal": 65.0, "cost": 18.0, "group": false},
 {"name": "Quick Heal", "time": 1.0, "heal": 35.0, "cost": 25.0, "group": false},
 {"name": "Group Heal", "time": 2.0, "heal": 25.0, "cost": 30.0, "group": true},
]
const ENCOUNTER: EncounterConfig = preload("res://encounters/training_ground.tres")
var mana := MAX_MANA
var selected_spell := 0
var casting_spell := -1
var hp := [100.0, 100.0, 100.0, 100.0]
var names := ["You · Healer", "Ari · Tank", "Bryn · Fighter", "Cleo · Mage"]
var boss_hp := 0.0
var ability_timers: Array[float] = []
var active_ability := -1
var ability_cast_remaining := 0.0
var autoattack_timer := 0.0
var impact_flash := [0.0, 0.0, 0.0, 0.0]
var heal_flash := [0.0, 0.0, 0.0, 0.0]
var attack_timer := 0.0
var cast_timer := 0.0
var target := -1
var state := "menu"
var paused := false
var frames: Array[Button] = []
var bars: Array[ProgressBar] = []
var boss_bar: ProgressBar
var cast_bar: ProgressBar
var cast_label: Label
var mana_bar: ProgressBar
var mana_label: Label
var spell_buttons: Array[Button] = []
var feedback := ""
var scene_root: VBoxContainer
var battlefield: Control
var time := 0.0
var drag_spell := -1
var drag_origin := Vector2.ZERO
var drag_position := Vector2.ZERO
var dragging := false
var drag_feedback: Control
const DRAG_THRESHOLD := 18.0

func _ready() -> void:
 show_menu()

func clear_screen() -> void:
 for child in get_children():
  child.queue_free()
 drag_spell = -1
 dragging = false
 queue_redraw()
 frames.clear()
 bars.clear()
 spell_buttons.clear()
 var bg := ColorRect.new()
 bg.color = Color("203b4b")
 bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(bg)
 var margin := MarginContainer.new()
 margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 for side in ["left", "right", "top", "bottom"]:
  margin.add_theme_constant_override("margin_" + side, 24)
 add_child(margin)
 scene_root = VBoxContainer.new()
 scene_root.add_theme_constant_override("separation", 12)
 margin.add_child(scene_root)

func label(text: String, size := 24) -> Label:
 var l := Label.new()
 l.text = text
 l.add_theme_font_size_override("font_size", size)
 l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 l.add_theme_color_override("font_color", Color("e8f1ed"))
 return l

func button(text: String, action: Callable) -> Button:
 var b := Button.new()
 b.text = text
 b.custom_minimum_size = Vector2(0, 54)
 b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
 b.add_theme_font_size_override("font_size", 22)
 b.add_theme_color_override("font_color", Color("f6f4e8"))
 tint_button(b, Color("325e75"))
 b.pressed.connect(action)
 return b

func show_menu() -> void:
 state = "menu"
 clear_screen()
 scene_root.add_spacer(false)
 var title := label("HEALBOT", 52)
 title.add_theme_color_override("font_color", Color("f4cd7b"))
 scene_root.add_child(title)
 scene_root.add_child(label("Keep your party alive.", 22))
 scene_root.add_child(button("New game", show_levels))
 scene_root.add_child(button("Exit", func(): get_tree().quit()))
 scene_root.add_spacer(false)

func show_levels() -> void:
 state = "levels"
 clear_screen()
 var title := label("SELECT ENCOUNTER", 34)
 title.add_theme_color_override("font_color", Color("f4cd7b"))
 scene_root.add_child(title)
 scene_root.add_spacer(false)
 scene_root.add_child(button(ENCOUNTER.encounter_name, start_encounter))
 scene_root.add_spacer(false)
 scene_root.add_child(button("Back", show_menu))

func panel_style(color: Color, border: Color) -> StyleBoxFlat:
 var style := StyleBoxFlat.new()
 style.bg_color = color
 style.border_color = border
 style.set_border_width_all(2)
 style.set_corner_radius_all(8)
 style.set_content_margin_all(8)
 return style

func tint_button(b: Button, color: Color) -> void:
 b.add_theme_stylebox_override("normal", panel_style(color, color.lightened(0.25)))
 b.add_theme_stylebox_override("hover", panel_style(color.lightened(0.12), color.lightened(0.4)))
 b.add_theme_stylebox_override("pressed", panel_style(color.darkened(0.2), color.lightened(0.5)))
 b.add_theme_stylebox_override("focus", panel_style(Color(0, 0, 0, 0), Color("f6d88c")))

func color_bar(bar: ProgressBar, color: Color) -> void:
 bar.add_theme_stylebox_override("background", panel_style(Color("101b29"), Color("3b5267")))
 bar.add_theme_stylebox_override("fill", panel_style(color, color.lightened(0.2)))

func progress(max_value: float) -> ProgressBar:
 var p := ProgressBar.new()
 p.max_value = max_value
 p.value = max_value
 p.show_percentage = false
 p.custom_minimum_size.y = 25
 return p

func start_encounter() -> void:
 var errors := ENCOUNTER.validate()
 if not errors.is_empty():
  state = "error"
  clear_screen()
  scene_root.add_child(label("Invalid encounter configuration", 26))
  for error in errors:
   scene_root.add_child(label(error, 18))
   push_error(error)
  scene_root.add_child(button("Back", show_levels))
  return
 hp = [100.0, 100.0, 100.0, 100.0]
 boss_hp = ENCOUNTER.boss_health
 mana = MAX_MANA
 selected_spell = 0
 casting_spell = -1
 feedback = ""
 ability_timers.clear()
 for ability in ENCOUNTER.abilities:
  ability_timers.append(ability.first_use)
 active_ability = -1
 ability_cast_remaining = 0.0
 autoattack_timer = 0.0
 impact_flash = [0.0, 0.0, 0.0, 0.0]
 heal_flash = [0.0, 0.0, 0.0, 0.0]
 attack_timer = 0.0
 cast_timer = 0.0
 target = -1
 paused = false
 state = "fight"
 clear_screen()
 var header := HBoxContainer.new()
 scene_root.add_child(header)
 var title := label(ENCOUNTER.encounter_name.to_upper(), 24)
 title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 header.add_child(title)
 header.add_child(button("Pause", toggle_pause))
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
 for i in range(4):
  var frame := Button.new()
  frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
  frame.custom_minimum_size = Vector2(150, 100)
  tint_button(frame, Color("254f4a"))
  frame.pressed.connect(select_target.bind(i))
  party_grid.add_child(frame)
  var box := VBoxContainer.new()
  box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  box.alignment = BoxContainer.ALIGNMENT_CENTER
  box.mouse_filter = Control.MOUSE_FILTER_IGNORE
  frame.add_child(box)
  var name_label := label(names[i], 18)
  name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
  box.add_child(name_label)
  var bar := progress(MAX_HP)
  color_bar(bar, Color("53ba80"))
  bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
  box.add_child(bar)
  var hint := label("Tap to heal", 14)
  hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
  box.add_child(hint)
  frames.append(frame)
  bars.append(bar)

 var center := VBoxContainer.new()
 center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 center.size_flags_stretch_ratio = 1.0
 center.add_theme_constant_override("separation", 10)
 columns.add_child(center)
 center.add_child(label(ENCOUNTER.boss_name.to_upper(), 18))
 boss_bar = progress(ENCOUNTER.boss_health)
 color_bar(boss_bar, Color("d46769"))
 center.add_child(boss_bar)
 battlefield = Control.new()
 battlefield.set_script(load("res://scripts/battlefield.gd"))
 battlefield.size_flags_vertical = Control.SIZE_EXPAND_FILL
 battlefield.custom_minimum_size.y = 145
 battlefield.mouse_filter = Control.MOUSE_FILTER_IGNORE
 center.add_child(battlefield)
 mana_label = label("Mana", 16)
 center.add_child(mana_label)
 mana_bar = progress(MAX_MANA)
 color_bar(mana_bar, Color("539bdd"))
 center.add_child(mana_bar)
 cast_label = label("Tap a party member to heal", 16)
 cast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 cast_label.custom_minimum_size.y = 42
 center.add_child(cast_label)
 cast_bar = progress(1.0)
 color_bar(cast_bar, Color("e8b75b"))
 cast_bar.value = 0
 center.add_child(cast_bar)

 # Spell choices sit beneath the right thumb.
 var spells_column := VBoxContainer.new()
 spells_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 spells_column.size_flags_stretch_ratio = 0.9
 spells_column.add_theme_constant_override("separation", 10)
 columns.add_child(spells_column)
 for i in range(SPELLS.size()):
  var spell: Dictionary = SPELLS[i]
  var spell_button := Button.new()
  spell_button.text = "%s\n%d mana · %.1fs" % [spell.name, spell.cost, spell.time]
  spell_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
  spell_button.custom_minimum_size = Vector2(210, 75)
  spell_button.add_theme_font_size_override("font_size", 18)
  var spell_colors := [Color("4d6f9c"), Color("9c6657"), Color("80639b")]
  tint_button(spell_button, spell_colors[i])
  spell_button.pressed.connect(choose_spell.bind(i))
  spells_column.add_child(spell_button)
  spell_buttons.append(spell_button)
 drag_feedback = Control.new()
 drag_feedback.set_script(load("res://scripts/drag_feedback.gd"))
 drag_feedback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 drag_feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(drag_feedback)
 update_display()

func _input(event: InputEvent) -> void:
 if state != "fight" or paused:
  return
 if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
  if event.pressed:
   for i in range(spell_buttons.size()):
    if not SPELLS[i].group and spell_buttons[i].get_global_rect().has_point(event.position):
     drag_spell = i
     drag_origin = event.position
     drag_position = event.position
     dragging = false
     drag_feedback.points.clear()
     drag_feedback.points.append(drag_origin)
     drag_feedback.target_rect = Rect2()
     drag_feedback.queue_redraw()
     break
  elif drag_spell >= 0:
   if dragging:
    for i in range(frames.size()):
     if frames[i].get_global_rect().has_point(event.position):
      selected_spell = drag_spell
      if casting_spell != drag_spell or target != i:
       start_cast(drag_spell, i)
      else:
       update_display()
      break
   drag_spell = -1
   dragging = false
   drag_feedback.points.clear()
   drag_feedback.target_rect = Rect2()
   drag_feedback.queue_redraw()
 elif event is InputEventMouseMotion and drag_spell >= 0:
  drag_position = event.position
  if drag_position.distance_to(drag_origin) >= DRAG_THRESHOLD:
   dragging = true
  drag_feedback.points.append(drag_position)
  if drag_feedback.points.size() > 18:
   drag_feedback.points.pop_front()
  drag_feedback.target_rect = Rect2()
  if dragging:
   for frame in frames:
    if frame.get_global_rect().has_point(drag_position):
     drag_feedback.target_rect = frame.get_global_rect()
     break
  drag_feedback.queue_redraw()

func choose_spell(index: int) -> void:
 if state != "fight" or paused:
  return
 selected_spell = index
 feedback = ""
 if SPELLS[index].group:
  if casting_spell == index:
   return
  start_cast(index, -1)
 else:
  # Switching spells cancels a cast; choosing the same spell preserves it.
  if casting_spell != index:
   casting_spell = -1
   target = -1
   cast_timer = 0.0
  update_display()

func select_target(index: int) -> void:
 if state != "fight" or paused:
  return
 if SPELLS[selected_spell].group:
  feedback = "Select a single-target heal first"
  update_display()
  return
 if casting_spell == selected_spell and target == index:
  return
 start_cast(selected_spell, index)

func start_cast(spell_index: int, party_index: int) -> void:
 if mana < SPELLS[spell_index].cost:
  feedback = "Not enough mana"
  update_display()
  return
 casting_spell = spell_index
 target = party_index
 cast_timer = 0.0
 feedback = ""
 update_display()

func toggle_pause() -> void:
 if state != "fight":
  return
 paused = true
 battlefield.set_process(false)
 var overlay := ColorRect.new()
 overlay.color = Color(0, 0, 0, 0.8)
 overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(overlay)
 var box := VBoxContainer.new()
 box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 box.offset_left = -150
 box.offset_right = 150
 box.offset_top = -110
 box.offset_bottom = 110
 box.add_theme_constant_override("separation", 12)
 overlay.add_child(box)
 box.add_child(label("PAUSED", 32))
 box.add_child(button("Resume", func(): paused = false; battlefield.set_process(true); overlay.queue_free()))
 box.add_child(button("Back to level select", show_levels))

func _process(delta: float) -> void:
 if state != "fight" or paused:
  return
 time += delta
 autoattack_timer += delta
 for i in range(ability_timers.size()):
  ability_timers[i] -= delta
 for i in range(4):
  impact_flash[i] = maxf(0.0, impact_flash[i] - delta)
  heal_flash[i] = maxf(0.0, heal_flash[i] - delta)
 attack_timer += delta
 mana = minf(MAX_MANA, mana + MANA_REGEN * delta)
 if casting_spell >= 0:
  cast_timer += delta
  var spell: Dictionary = SPELLS[casting_spell]
  if cast_timer >= spell.time:
   mana -= spell.cost
   if spell.group:
    for i in range(4):
     hp[i] = minf(MAX_HP, hp[i] + spell.heal)
     heal_flash[i] = 0.45
   else:
    hp[target] = minf(MAX_HP, hp[target] + spell.heal)
    heal_flash[target] = 0.45
   casting_spell = -1
   target = -1
   cast_timer = 0.0
 if autoattack_timer >= ENCOUNTER.autoattack_interval:
  autoattack_timer = fmod(autoattack_timer, ENCOUNTER.autoattack_interval)
  deal_damage(ENCOUNTER.autoattack_damage, ENCOUNTER.autoattack_target)
  if state != "fight": return
 if active_ability >= 0:
  ability_cast_remaining -= delta
  if ability_cast_remaining <= 0.0:
   var ability := ENCOUNTER.abilities[active_ability]
   deal_damage(ability.damage, ability.target)
   active_ability = -1
   if state != "fight": return
 if active_ability < 0:
  var next := -1
  for i in range(ability_timers.size()):
   if ability_timers[i] <= 0.0 and (next < 0 or ability_timers[i] < ability_timers[next]):
    next = i
  if next >= 0:
   active_ability = next
   var ability := ENCOUNTER.abilities[next]
   ability_timers[next] = ability.interval
   ability_cast_remaining = ability.cast_time
   if ability_cast_remaining <= 0.0:
    deal_damage(ability.damage, ability.target)
    active_ability = -1
    if state != "fight": return
 if attack_timer >= 1.0:
  attack_timer -= 1.0
  boss_hp = maxf(0.0, boss_hp - ENCOUNTER.party_damage_per_second)
  if boss_hp <= 0:
   finish(true)
   return
 update_display()

func deal_damage(amount: float, target_type: int) -> void:
 var victims: Array[int] = []
 match target_type:
  EncounterAbility.Target.TANK: victims = [1]
  EncounterAbility.Target.HEALER: victims = [0]
  EncounterAbility.Target.RANDOM_PARTY: victims = [randi_range(0, 3)]
  EncounterAbility.Target.RANDOM_NON_TANK:
   var options := [0, 2, 3]
   victims = [options[randi_range(0, options.size() - 1)]]
  EncounterAbility.Target.PARTY: victims = [0, 1, 2, 3]
 for i in victims:
  hp[i] = maxf(0.0, hp[i] - amount)
  impact_flash[i] = 0.55
 if hp.any(func(value): return value <= 0.0):
  finish(false)

func update_display() -> void:
 boss_bar.value = boss_hp
 for i in range(4):
  bars[i].value = hp[i]
  if impact_flash[i] > 0:
   frames[i].modulate = Color("ff8181")
  elif heal_flash[i] > 0:
   frames[i].modulate = Color("91ffb5")
  else:
   frames[i].modulate = Color("fff0a8") if i == target else Color.WHITE
 mana_bar.value = mana
 mana_label.text = "Mana %d / %d" % [int(mana), int(MAX_MANA)]
 for i in range(spell_buttons.size()):
  spell_buttons[i].modulate = Color("fff0a8") if i == selected_spell else Color(0.78, 0.78, 0.78)
 cast_bar.max_value = SPELLS[casting_spell].time if casting_spell >= 0 else 1.0
 cast_bar.value = cast_timer
 if not feedback.is_empty():
  cast_label.text = feedback
 elif casting_spell >= 0:
  cast_label.text = "Casting %s%s" % [SPELLS[casting_spell].name, " on " + names[target] if target >= 0 else " on party"]
 else:
  cast_label.text = "Tap a party member to heal" if not SPELLS[selected_spell].group else "Tap Group Heal to cast"

func finish(won: bool) -> void:
 state = "result"
 clear_screen()
 scene_root.add_spacer(false)
 var title := label("VICTORY" if won else "DEFEAT", 48)
 title.add_theme_color_override("font_color", Color("80dca0") if won else Color("f18a83"))
 scene_root.add_child(title)
 scene_root.add_child(label("Your party defeated the boss!" if won else "A party member fell.", 22))
 scene_root.add_child(button("Retry", start_encounter))
 scene_root.add_child(button("Back to level select", show_levels))
 scene_root.add_spacer(false)
