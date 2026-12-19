class_name PartyScreen
extends Control

signal closed

var roster: PartyRoster
var selection: PartySelection
var _draft: Array[String]
var _selected_slot := 0
var _slots: Array[Button] = []
var _entries: Array[Button] = []
var _slot_portraits: Array[TextureRect] = []
var _discard: ConfirmationDialog
var _save_error: AcceptDialog

func _ready() -> void:
 _draft = selection.confirmed_ids()
 var root := GameUI.screen(self)
 root.add_child(GameUI.heading("Manage Party"))
 var content := HBoxContainer.new()
 content.add_theme_constant_override("separation", 20)
 content.size_flags_vertical = Control.SIZE_EXPAND_FILL
 root.add_child(content)

 var slots := VBoxContainer.new()
 var slot_panel := GameUI.panel(Color("173d46"), Color("6eb49f"))
 slot_panel.custom_minimum_size.x = 340
 content.add_child(slot_panel)
 slot_panel.add_child(slots)
 slots.add_theme_constant_override("separation", 6)
 slots.add_child(GameUI.heading("Your Companions", 24))
 slots.add_child(GameUI.label("Select a slot to swap a companion.", 15))
 for i in range(PartyRoster.PARTY_SIZE):
  var slot := _row(_select_slot.bind(i))
  slots.add_child(slot)
  _slots.append(slot)
  _slot_portraits.append(_add_portrait(slot))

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
  var entry := _row(_choose_companion.bind(member.id))
  roster_list.add_child(entry)
  _entries.append(entry)
  _add_portrait(entry).texture = member.portrait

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

func _row(action: Callable) -> Button:
 var row := Button.new()
 row.pressed.connect(action)
 for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
  row.add_theme_color_override(state, GameUI.CREAM)
 row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 row.custom_minimum_size.y = 68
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

func _tint_row(row: Button, color: Color, accent: Color) -> void:
 GameUI.tint_button(row, color, accent)
 for state in ["normal", "hover", "pressed", "focus", "disabled"]:
  row.get_theme_stylebox(state).set_content_margin(SIDE_LEFT, 74)

func _select_slot(index: int) -> void:
 _selected_slot = index
 _refresh()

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
  _slot_portraits[i].texture = member.portrait
  _tint_row(_slots[i], Color("276c5b") if active else Color("254b53"), GameUI.GOLD if active else Color("508781"))
  _slots[i].text = "%s%s · %s\n%d HP · %.1f DPS" % ["▶ " if i == _selected_slot else "", member.companion_name, member.role, member.max_hp, member.damage_per_second]
 for i in range(_entries.size()):
  var member := roster.members[i]
  var in_party := _draft.has(member.id)
  var accent := Color("78d0d5") if member.role == "Tank" else Color("eeb77b")
  _tint_row(_entries[i], Color("285e56") if in_party else Color("244652"), accent.darkened(0.25))
  _entries[i].text = "%s%s · %s · %d HP · %.1f DPS\n%s" % ["✓ " if _draft.has(member.id) else "", member.companion_name, member.role, member.max_hp, member.damage_per_second, member.description]

func _confirm() -> void:
 if selection.confirm(_draft):
  closed.emit()
 else:
  _save_error.popup_centered()

func _back() -> void:
 if _draft == selection.confirmed_ids():
  closed.emit()
 else:
  _discard.popup_centered()
