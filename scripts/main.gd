extends Control

const ROSTER: PartyRoster = preload("res://companions/roster.tres")
const VICTORY_ART := preload("res://assets/art/result_victory.jpg")
const DEFEAT_ART := preload("res://assets/art/result_defeat.jpg")
var _encounter: EncounterConfig = EncounterCatalog.ALL[0]
var _encounter_index := -1
const PARTY_SCREEN := preload("res://scenes/party_screen.tscn")

var _selection: PartySelection
var _progress: EncounterProgress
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

func _open_party() -> void:
 var screen := PARTY_SCREEN.instantiate() as PartyScreen
 screen.roster = ROSTER
 screen.selection = _selection
 screen.closed.connect(_show_menu)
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
 _start_encounter()

func _start_encounter() -> void:
 var errors := _encounter.validate()
 if not errors.is_empty():
  _show_errors("Invalid encounter configuration", errors, _show_levels)
  return
 var screen := FightScreen.new()
 screen.encounter = _encounter
 screen.companions = ROSTER.resolve(_selection.confirmed_ids())
 screen.combat = Combat.new(_encounter, screen.companions)
 screen.finished.connect(_show_result)
 screen.left.connect(_show_levels)
 _mount(screen)

func _show_result(won: bool) -> void:
 var save_error := OK
 if won and _encounter_index >= 0:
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
 if save_error != OK:
  root.add_child(GameUI.label("Could not save your encounter progress.", 18))
 if won:
  var next_index := _encounter_index + 1
  if _encounter_index >= 0 and _progress.is_unlocked(next_index):
   var next_button := GameUI.button("Next · 1-%d" % (next_index + 1), _select_encounter.bind(next_index), MenuButtonTrim.Icon.ENCOUNTER)
   root.add_child(next_button)
 else:
  root.add_child(GameUI.button("Retry", _start_encounter, MenuButtonTrim.Icon.RETRY))
 root.add_child(GameUI.button("Back to level select", _show_levels, MenuButtonTrim.Icon.BACK))
 root.add_spacer(false)

func _show_errors(title: String, errors: PackedStringArray, back: Callable, back_text := "Back") -> void:
 var root := _new_screen()
 root.add_child(GameUI.label(title, 26))
 for error in errors:
  root.add_child(GameUI.label(error, 18))
  push_error(error)
 var icon := MenuButtonTrim.Icon.EXIT if back_text == "Exit" else MenuButtonTrim.Icon.BACK
 root.add_child(GameUI.button(back_text, back, icon))
