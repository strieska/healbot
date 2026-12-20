extends Control

const ROSTER: PartyRoster = preload("res://companions/roster.tres")
const VICTORY_ART := preload("res://assets/art/result_victory.jpg")
const DEFEAT_ART := preload("res://assets/art/result_defeat.jpg")
var _encounter: EncounterConfig = EncounterCatalog.ALL[0]
var _encounter_index := -1
const PARTY_SCREEN := preload("res://scenes/party_screen.tscn")

var _selection: PartySelection
var _progress: EncounterProgress
var _characters: CharacterProgress
var _reward_rng := RandomNumberGenerator.new()
var _screen: Control

func _ready() -> void:
 var errors := ROSTER.validate()
 for error in Combat.HEALER_ATTRIBUTES.validate():
  errors.append("Healer: " + error)
 if not errors.is_empty():
  _show_errors("Invalid party configuration", errors, func(): get_tree().quit(), "Exit")
  return
 _selection = PartySelection.new(ROSTER)
 _progress = EncounterProgress.new(EncounterCatalog.ALL.size())
 _characters = CharacterProgress.new()
 _show_menu()

func _mount(screen: Control) -> void:
 if is_instance_valid(_screen):
  remove_child(_screen)
  _screen.queue_free()
 _screen = screen
 screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(screen)

func _new_screen(shade := 0.78, art_texture: Texture2D = GameUI.COVER) -> VBoxContainer:
 var screen := Control.new()
 _mount(screen)
 return GameUI.screen(screen, true, shade, art_texture)

func _show_menu() -> void:
 var root := _new_screen(0.08)
 root.add_spacer(false)
 var menu := GameUI.panel(Color("122f37eb"), Color("f9bb70"), 23)
 menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
 menu.custom_minimum_size.x = 322
 root.add_child(menu)
 var stack := VBoxContainer.new()
 stack.add_theme_constant_override("separation", 12)
 menu.add_child(stack)
 var title := GameUI.heading("HEALBOT", 59)
 title.add_theme_color_override("font_color", GameUI.GOLD)
 stack.add_child(title)
 var tag := GameUI.label("Keep your party alive.", 17)
 tag.add_theme_color_override("font_color", Color("a9ddd3"))
 stack.add_child(tag)
 stack.add_child(GameUI.button("Encounters", _show_levels, MenuButtonTrim.Icon.ENCOUNTER))
 stack.add_child(GameUI.button("Party", _open_party, MenuButtonTrim.Icon.PARTY))
 stack.add_child(GameUI.button("Exit", func(): get_tree().quit(), MenuButtonTrim.Icon.EXIT))
 root.add_spacer(false)

func _open_party(return_to: Callable = _show_menu) -> void:
 var screen := PARTY_SCREEN.instantiate() as PartyScreen
 screen.roster = ROSTER
 screen.selection = _selection
 screen.characters = _characters
 screen.closed.connect(return_to)
 _mount(screen)

func _show_levels() -> void:
 var root := _new_screen()
 var title := GameUI.heading("Journey Map")
 title.add_theme_color_override("font_color", GameUI.GOLD)
 root.add_child(title)
 var map := EncounterMap.new()
 map.selected_index = _encounter_index
 map.unlocked_count = _progress.unlocked_count()
 map.encounter_selected.connect(_select_encounter)
 root.add_child(map)
 root.add_child(GameUI.button("Back", _show_menu, MenuButtonTrim.Icon.BACK))

func _select_encounter(index: int) -> void:
 if not _progress.is_unlocked(index):
  return
 _encounter_index = index
 _encounter = EncounterCatalog.ALL[index]
 var errors := _encounter.validate()
 if not errors.is_empty():
  _show_errors("Invalid encounter configuration", errors, _show_levels)
  return
 var root := _new_screen()
 root.add_spacer(false)
 root.add_child(GameUI.heading("1-%d · %s" % [index + 1, _encounter.boss_name], 36))
 root.add_child(GameUI.label("%s affinity" % Elements.display_name(_encounter.boss_affinity), 21))
 var abilities := PackedStringArray()
 for ability in _encounter.abilities:
  if ability:
   abilities.append(ability.ability_name)
 if not abilities.is_empty():
  root.add_child(GameUI.label("Boss abilities · " + ", ".join(abilities), 20))
 var rewards := PackedStringArray()
 for id in _encounter.loot:
  rewards.append(EncounterRewards.item_label(id))
 root.add_child(GameUI.heading("Possible Rewards", 23))
 var loot := GameUI.label("\n".join(rewards), 19)
 root.add_child(loot)
 var actions := HBoxContainer.new()
 actions.alignment = BoxContainer.ALIGNMENT_CENTER
 actions.add_theme_constant_override("separation", 14)
 root.add_child(actions)
 actions.add_child(GameUI.button("Fight", _start_encounter, MenuButtonTrim.Icon.ENCOUNTER))
 actions.add_child(GameUI.button("Party", _open_party.bind(_select_encounter.bind(index)), MenuButtonTrim.Icon.PARTY))
 actions.add_child(GameUI.button("Back", _show_levels, MenuButtonTrim.Icon.BACK))
 root.add_spacer(false)

func _start_encounter() -> void:
 var errors := _encounter.validate()
 if not errors.is_empty():
  _show_errors("Invalid encounter configuration", errors, _show_levels)
  return
 var screen := FightScreen.new()
 screen.encounter = _encounter
 screen.stage_number = _encounter_index + 1
 var lineup := _selection.confirmed_ids()
 for member in ROSTER.resolve(lineup):
  var stats := _characters.combat_stats(member.id, member.max_hp, member.damage_per_second, member.attributes)
  var equipped := member.duplicate() as Companion
  equipped.max_hp = stats.hp
  equipped.damage_per_second = stats.dps
  equipped.attributes = stats.attributes
  screen.companions.append(equipped)
 var healer := _characters.combat_stats(CharacterProgress.HEALER, Combat.HEALER_MAX_HP, 0.0, Combat.HEALER_ATTRIBUTES)
 screen.combat = Combat.new(_encounter, screen.companions, null, healer.attributes, healer.hp)
 screen.finished.connect(_show_result)
 screen.left.connect(_show_levels)
 _mount(screen)

func _show_result(won: bool) -> void:
 var earned_xp := _encounter.reward_xp(won)
 var drops: Array[String] = []
 if won:
  drops = _encounter.roll_loot(_reward_rng)
 var reward_error := _characters.record_fight(_selection.confirmed_ids(), earned_xp, drops)
 var save_error := OK
 if won and reward_error == OK:
  save_error = _progress.record_victory(_encounter_index)
 var result_art := VICTORY_ART if won else DEFEAT_ART
 var root := _new_screen(0.19, result_art)
 root.add_spacer(false)
 var title := GameUI.heading("Victory!" if won else "Defeat", 59)
 title.add_theme_color_override("font_color", Color("80dca0") if won else Color("f18a83"))
 root.add_child(title)
 var message := "Your party defeated the boss!" if won else "A party member fell."
 if won and _encounter_index == EncounterCatalog.ALL.size() - 1:
  message = "You cleared the final encounter!"
 root.add_child(GameUI.label(message, 22))
 if reward_error == OK:
  root.add_child(GameUI.label("+%d XP per active character%s" % [earned_xp, "   ·   +100g" if won else ""], 18))
  if won:
   var names := PackedStringArray()
   for id in drops:
    names.append(EncounterRewards.item_label(id))
   var loot := GameUI.label("Gear found · " + ", ".join(names) if not names.is_empty() else "No gear dropped", 18)
   loot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
   root.add_child(loot)
 else:
  root.add_child(GameUI.label("Could not save XP and gear rewards.", 18))
 if save_error != OK:
  root.add_child(GameUI.label("Could not save your encounter progress.", 18))
 var actions := HBoxContainer.new()
 actions.alignment = BoxContainer.ALIGNMENT_CENTER
 actions.add_theme_constant_override("separation", 14)
 root.add_child(actions)
 if won:
  var next_index := _encounter_index + 1
  if _encounter_index >= 0 and _progress.is_unlocked(next_index):
   var next_button := GameUI.button("Next · 1-%d" % (next_index + 1), _select_encounter.bind(next_index), MenuButtonTrim.Icon.ENCOUNTER)
   actions.add_child(next_button)
  actions.add_child(GameUI.button("Replay", _start_encounter, MenuButtonTrim.Icon.RETRY))
 else:
  actions.add_child(GameUI.button("Retry", _start_encounter, MenuButtonTrim.Icon.RETRY))
 actions.add_child(GameUI.button("Party", _open_party.bind(_show_levels), MenuButtonTrim.Icon.PARTY))
 actions.add_child(GameUI.button("Journey Map", _show_levels, MenuButtonTrim.Icon.BACK))
 root.add_spacer(false)

func _show_errors(title: String, errors: PackedStringArray, back: Callable, back_text := "Back") -> void:
 var root := _new_screen()
 root.add_child(GameUI.label(title, 26))
 for error in errors:
  root.add_child(GameUI.label(error, 18))
  push_error(error)
 var icon := MenuButtonTrim.Icon.EXIT if back_text == "Exit" else MenuButtonTrim.Icon.BACK
 root.add_child(GameUI.button(back_text, back, icon))
