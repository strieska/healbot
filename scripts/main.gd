extends Control

const ROSTER: PartyRoster = preload("res://companions/roster.tres")
const ENCOUNTER: EncounterConfig = preload("res://encounters/training_ground.tres")
const PARTY_SCREEN := preload("res://scenes/party_screen.tscn")

var _selection: PartySelection
var _screen: Control

func _ready() -> void:
 var errors := ROSTER.validate()
 for error in Combat.HEALER_ATTRIBUTES.validate():
  errors.append("Healer: " + error)
 if not errors.is_empty():
  _show_errors("Invalid party configuration", errors, func(): get_tree().quit(), "Exit")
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

func _new_screen(shade := 0.78) -> VBoxContainer:
 var screen := Control.new()
 _mount(screen)
 return GameUI.screen(screen, true, shade)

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
 var title := GameUI.heading("Select Encounter")
 title.add_theme_color_override("font_color", Color("f4cd7b"))
 root.add_child(title)
 root.add_spacer(false)
 var card := GameUI.panel(Color("163b40"), GameUI.GOLD, 18)
 card.custom_minimum_size.x = 334
 card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
 var encounter_info := VBoxContainer.new()
 encounter_info.add_theme_constant_override("separation", 10)
 card.add_child(encounter_info)
 encounter_info.add_child(GameUI.button(ENCOUNTER.encounter_name, _start_encounter, MenuButtonTrim.Icon.ENCOUNTER))
 var affinity := ElementBadge.affinity_badge(ENCOUNTER.boss_affinity)
 affinity.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
 encounter_info.add_child(affinity)
 root.add_child(card)
 root.add_spacer(false)
 root.add_child(GameUI.button("Back", _show_menu, MenuButtonTrim.Icon.BACK))

func _start_encounter() -> void:
 var errors := ENCOUNTER.validate()
 if not errors.is_empty():
  _show_errors("Invalid encounter configuration", errors, _show_levels)
  return
 var screen := FightScreen.new()
 screen.encounter = ENCOUNTER
 screen.companions = ROSTER.resolve(_selection.confirmed_ids())
 screen.combat = Combat.new(ENCOUNTER, screen.companions)
 screen.finished.connect(_show_result)
 screen.left.connect(_show_levels)
 _mount(screen)

func _show_result(won: bool) -> void:
 var root := _new_screen()
 root.add_spacer(false)
 var title := GameUI.heading("Victory!" if won else "Defeat", 59)
 title.add_theme_color_override("font_color", Color("80dca0") if won else Color("f18a83"))
 root.add_child(title)
 root.add_child(GameUI.label("Your party defeated the boss!" if won else "A party member fell.", 22))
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
