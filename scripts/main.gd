extends Control

const ROSTER: PartyRoster = preload("res://companions/roster.tres")
const ENCOUNTER: EncounterConfig = preload("res://encounters/training_ground.tres")
const PARTY_SCREEN := preload("res://scenes/party_screen.tscn")

var _selection: PartySelection
var _screen: Control

func _ready() -> void:
 var errors := ROSTER.validate()
 if not errors.is_empty():
  _show_errors("Invalid companion roster", errors, func(): get_tree().quit(), "Exit")
  return
 _selection = PartySelection.new(ROSTER)
 _show_menu()

func _mount(screen: Control) -> void:
 if is_instance_valid(_screen):
  remove_child(_screen)
  _screen.queue_free()
 _screen = screen
 screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(screen)

func _new_screen() -> VBoxContainer:
 var screen := Control.new()
 _mount(screen)
 return GameUI.screen(screen)

func _show_menu() -> void:
 var root := _new_screen()
 root.add_spacer(false)
 var title := GameUI.label("HEALBOT", 52)
 title.add_theme_color_override("font_color", Color("f4cd7b"))
 root.add_child(title)
 root.add_child(GameUI.label("Keep your party alive.", 22))
 root.add_child(GameUI.button("Encounters", _show_levels))
 root.add_child(GameUI.button("Party", _open_party))
 root.add_child(GameUI.button("Exit", func(): get_tree().quit()))
 root.add_spacer(false)

func _open_party() -> void:
 var screen := PARTY_SCREEN.instantiate() as PartyScreen
 screen.roster = ROSTER
 screen.selection = _selection
 screen.closed.connect(_show_menu)
 _mount(screen)

func _show_levels() -> void:
 var root := _new_screen()
 var title := GameUI.label("SELECT ENCOUNTER", 34)
 title.add_theme_color_override("font_color", Color("f4cd7b"))
 root.add_child(title)
 root.add_spacer(false)
 root.add_child(GameUI.button(ENCOUNTER.encounter_name, _start_encounter))
 root.add_spacer(false)
 root.add_child(GameUI.button("Back", _show_menu))

func _start_encounter() -> void:
 var errors := ENCOUNTER.validate()
 if not errors.is_empty():
  _show_errors("Invalid encounter configuration", errors, _show_levels)
  return
 var screen := FightScreen.new()
 screen.encounter = ENCOUNTER
 screen.combat = Combat.new(ENCOUNTER, ROSTER.resolve(_selection.confirmed_ids()))
 screen.finished.connect(_show_result)
 screen.left.connect(_show_levels)
 _mount(screen)

func _show_result(won: bool) -> void:
 var root := _new_screen()
 root.add_spacer(false)
 var title := GameUI.label("VICTORY" if won else "DEFEAT", 48)
 title.add_theme_color_override("font_color", Color("80dca0") if won else Color("f18a83"))
 root.add_child(title)
 root.add_child(GameUI.label("Your party defeated the boss!" if won else "A party member fell.", 22))
 root.add_child(GameUI.button("Retry", _start_encounter))
 root.add_child(GameUI.button("Back to level select", _show_levels))
 root.add_spacer(false)

func _show_errors(title: String, errors: PackedStringArray, back: Callable, back_text := "Back") -> void:
 var root := _new_screen()
 root.add_child(GameUI.label(title, 26))
 for error in errors:
  root.add_child(GameUI.label(error, 18))
  push_error(error)
 root.add_child(GameUI.button(back_text, back))
