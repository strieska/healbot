class_name PartyScreen
extends Control

signal closed

const EQUIPMENT_SCREEN := preload("res://scripts/equipment_screen.gd")

var roster: PartyRoster
var selection: PartySelection
var characters: CharacterProgress
var _root: VBoxContainer
var _equipment: Control
var _draft: Array[String]
var _selected_slot := 0
var _slots: Array[Button] = []
var _entries: Array[Button] = []
var _slot_portraits: Array[TextureRect] = []
var _slot_details: Array[HBoxContainer] = []
var _discard: ConfirmationDialog
var _save_error: AcceptDialog

func _ready() -> void:
 _draft = selection.confirmed_ids()
 _root = GameUI.screen(self)
 var root := _root
 _build_header(root)
 var content := HBoxContainer.new()
 content.add_theme_constant_override("separation", 20)
 content.size_flags_vertical = Control.SIZE_EXPAND_FILL
 root.add_child(content)

 var slots := VBoxContainer.new()
 var slot_panel := GameUI.panel(Color("173d46"), Color("6eb49f"))
 slot_panel.custom_minimum_size.x = 250
 slot_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
 content.add_child(slot_panel)
 slot_panel.add_child(slots)
 slots.add_theme_constant_override("separation", 6)
 var slot_title := GameUI.heading("Party", 24)
 slot_title.mouse_filter = Control.MOUSE_FILTER_PASS
 slot_title.tooltip_text = "Select a companion slot, then choose a replacement from the roster."
 slots.add_child(slot_title)
 for i in range(PartyRoster.PARTY_SIZE):
  var slot := _row(_select_slot.bind(i), 80)
  slots.add_child(slot)
  _slots.append(slot)
  _slot_portraits.append(_add_portrait(slot))
  _slot_details.append(_add_badge_row(slot))

 var roster_column := VBoxContainer.new()
 roster_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 var roster_panel := GameUI.panel(Color("163944"), Color("477d81"))
 roster_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 roster_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
 content.add_child(roster_panel)
 roster_panel.add_child(roster_column)
 roster_column.add_child(GameUI.heading("Roster", 24))
 var scroll := ScrollContainer.new()
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 scroll.follow_focus = true
 roster_column.add_child(scroll)
 var roster_list := VBoxContainer.new()
 roster_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.add_child(roster_list)
 for member in roster.members:
  var line := HBoxContainer.new()
  roster_list.add_child(line)
  var entry := _row(_choose_companion.bind(member.id), 130)
  line.add_child(entry)
  var level_badge := GameUI.panel(Color("17343c"), Color("947951"), 8)
  level_badge.custom_minimum_size.x = 90
  level_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
  var level := GameUI.label("Level %d" % characters.level(member.id), 16)
  level.add_theme_color_override("font_color", GameUI.GOLD)
  level_badge.add_child(level)
  line.add_child(level_badge)
  var edit := GameUI.button("Equipment for " + member.companion_name, _show_equipment.bind(member.id), MenuButtonTrim.Icon.EQUIPMENT, true)
  line.add_child(edit)
  _entries.append(entry)
  _add_portrait(entry).texture = member.portrait
  _show_member_badges(_add_badge_row(entry), member)

 var actions := HBoxContainer.new()
 actions.alignment = BoxContainer.ALIGNMENT_CENTER
 actions.add_theme_constant_override("separation", 16)
 root.add_child(actions)
 actions.add_child(GameUI.button("Confirm", _confirm, MenuButtonTrim.Icon.CONFIRM))
 actions.add_child(GameUI.button("Back", _back, MenuButtonTrim.Icon.BACK))

 var dialog_theme := Theme.new()
 dialog_theme.set_constant("buttons_min_width", "AcceptDialog", int(GameUI.MENU_BUTTON_SIZE.x))
 dialog_theme.set_constant("buttons_min_height", "AcceptDialog", int(GameUI.MENU_BUTTON_SIZE.y))
 _discard = ConfirmationDialog.new()
 _discard.theme = dialog_theme
 _discard.dialog_text = "Discard your unconfirmed party changes?"
 _discard.ok_button_text = "Discard"
 _discard.confirmed.connect(func(): closed.emit())
 add_child(_discard)
 GameUI.decorate_menu_button(_discard.get_ok_button(), MenuButtonTrim.Icon.CONFIRM)
 GameUI.decorate_menu_button(_discard.get_cancel_button(), MenuButtonTrim.Icon.BACK)
 _save_error = AcceptDialog.new()
 _save_error.theme = dialog_theme
 _save_error.dialog_text = "Could not save your party. Please try again."
 add_child(_save_error)
 GameUI.decorate_menu_button(_save_error.get_ok_button(), MenuButtonTrim.Icon.CONFIRM)
 _refresh()

func _build_header(root: VBoxContainer) -> void:
 var header := HBoxContainer.new()
 header.add_theme_constant_override("separation", 12)
 root.add_child(header)
 var title := GameUI.heading("Manage Party")
 title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
 title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 header.add_child(title)
 header.add_child(GameUI.button("Healer Equipment", _show_equipment.bind(CharacterProgress.HEALER), MenuButtonTrim.Icon.PARTY))
 header.add_child(ElementBadge.affinity_badge(Combat.HEALER_ATTRIBUTES.affinity))
 header.add_child(ElementBadge.healing_badge())

func _row(action: Callable, height: int) -> Button:
 var row := Button.new()
 row.pressed.connect(action)
 for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
  row.add_theme_color_override(state, GameUI.CREAM)
 row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 row.custom_minimum_size.y = height
 row.alignment = HORIZONTAL_ALIGNMENT_LEFT
 row.clip_text = true
 row.add_theme_font_size_override("font_size", 16)
 return row

func _add_portrait(row: Button) -> TextureRect:
 var portrait := TextureRect.new()
 portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
 portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
 portrait.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
 portrait.offset_left = 8
 portrait.offset_top = -27
 portrait.offset_right = 62
 portrait.offset_bottom = 27
 row.add_child(portrait)
 return portrait

func _add_badge_row(row: Button) -> HBoxContainer:
 var badges := HBoxContainer.new()
 badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
 badges.add_theme_constant_override("separation", 7)
 badges.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
 badges.offset_left = 74
 badges.offset_right = -9
 badges.offset_top = -31
 badges.offset_bottom = -7
 row.add_child(badges)
 return badges

func _show_member_badges(row: HBoxContainer, member: Companion) -> void:
 var affinity := ElementBadge.affinity_badge(member.attributes.affinity)
 var attack := ElementBadge.attack_badge(member.attack_type, member.attributes.affinity)
 for badge in [affinity, attack]:
  badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
  row.add_child(badge)

func _show_slot_details(row: HBoxContainer, member: Companion, hp: float, dps: float) -> void:
 for child in row.get_children():
  row.remove_child(child)
  child.queue_free()
 row.add_child(_stat_pictogram(ElementBadge.Mark.HEALING, Color("a6e76b"), String.num(hp, 0)))
 row.add_child(_stat_pictogram(ElementBadge.Mark.PHYSICAL_ATTACK, Color("f4d0a1"), String.num(dps, 1)))
 var affinity := ElementBadge.affinity_badge(member.attributes.affinity, false)
 affinity.mouse_filter = Control.MOUSE_FILTER_IGNORE
 row.add_child(affinity)

func _stat_pictogram(mark: ElementBadge.Mark, ink: Color, value: String) -> HBoxContainer:
 var pair := HBoxContainer.new()
 pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
 pair.add_theme_constant_override("separation", 3)
 pair.add_child(ElementBadge.Symbol.new(Elements.Affinity.NEUTRAL, mark, ink))
 var label := GameUI.label(value, 14)
 label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 pair.add_child(label)
 return pair

func _tint_row(row: Button, color: Color, accent: Color) -> void:
 GameUI.tint_button(row, color, accent)
 for state in ["normal", "hover", "pressed", "focus", "disabled"]:
  var style := row.get_theme_stylebox(state)
  style.set_content_margin(SIDE_LEFT, 74)
  style.set_content_margin(SIDE_BOTTOM, 31)

func _select_slot(index: int) -> void:
 _selected_slot = index
 _refresh()

func _show_equipment(id: String) -> void:
 _root.hide()
 var screen := EQUIPMENT_SCREEN.new()
 screen.characters = characters
 screen.character_id = id
 screen.member = roster.find_member(id)
 screen.closed.connect(_close_equipment)
 screen.save_failed.connect(_show_equipment_save_error)
 _equipment = screen
 screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(screen)

func _close_equipment() -> void:
 remove_child(_equipment)
 _equipment.queue_free()
 _equipment = null
 _root.show()
 _refresh()

func _show_equipment_save_error() -> void:
 _save_error.dialog_text = "Could not save your equipment. Please try again."
 _save_error.popup_centered()

func _choose_companion(id: String) -> void:
 var other := _draft.find(id)
 if other >= 0:
  _draft[other] = _draft[_selected_slot]
 _draft[_selected_slot] = id
 _refresh()

func _refresh() -> void:
 for i in range(_slots.size()):
  var member := roster.find_member(_draft[i])
  var active := i == _selected_slot
  var stats := characters.combat_stats(member.id, member.max_hp, member.damage_per_second, member.attributes)
  var attributes: CombatAttributes = stats.attributes
  var dps := attributes.boosted_output(stats.dps)
  _slot_portraits[i].texture = member.portrait
  _tint_row(_slots[i], Color("276c5b") if active else Color("254b53"), GameUI.GOLD if active else Color("508781"))
  _slots[i].text = member.companion_name
  _slots[i].tooltip_text = "%s · %s\n%d HP · %.1f DPS · %s affinity" % [
   member.companion_name, member.role, stats.hp, dps, Elements.display_name(attributes.affinity),
  ]
  _slots[i].accessibility_name = "%s party slot %d: %s" % ["Selected" if active else "Choose", i + 1, _slots[i].tooltip_text]
  _show_slot_details(_slot_details[i], member, stats.hp, dps)
 for i in range(_entries.size()):
  var member := roster.members[i]
  var in_party := _draft.has(member.id)
  var accent := Color("78d0d5") if member.role == "Tank" else Color("eeb77b")
  _tint_row(_entries[i], Color("285e56") if in_party else Color("244652"), accent.darkened(0.25))
  _entries[i].text = "%s%s · %s\n%s\n%s" % ["✓ " if in_party else "", member.companion_name, member.role, _stats(member), member.description]
  _entries[i].tooltip_text = GameUI.attributes_tooltip(member.attributes)

func _stats(member: Companion) -> String:
 var stats := characters.combat_stats(member.id, member.max_hp, member.damage_per_second, member.attributes)
 var attributes: CombatAttributes = stats.attributes
 return "%d HP · %.2f DPS\n%s" % [
  stats.hp, attributes.boosted_output(stats.dps), GameUI.attributes_summary(attributes),
 ]

func _confirm() -> void:
 if selection.confirm(_draft):
  closed.emit()
 else:
  _save_error.dialog_text = "Could not save your party. Please try again."
  _save_error.popup_centered()

func _back() -> void:
 if _draft == selection.confirmed_ids():
  closed.emit()
 else:
  _discard.popup_centered()
