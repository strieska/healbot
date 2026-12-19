class_name PartyScreen
extends Control

signal closed

var roster: PartyRoster
var selection: PartySelection
var _draft: Array[String]
var _selected_slot := 0
var _slots: Array[Button] = []
var _entries: Array[Button] = []
var _discard: ConfirmationDialog
var _save_error: AcceptDialog

func _ready() -> void:
 _draft = selection.confirmed_ids()
 var root := GameUI.screen(self)
 root.add_child(GameUI.label("MANAGE PARTY", 30))
 var content := HBoxContainer.new()
 content.add_theme_constant_override("separation", 20)
 content.size_flags_vertical = Control.SIZE_EXPAND_FILL
 root.add_child(content)

 var slots := VBoxContainer.new()
 slots.custom_minimum_size.x = 330
 slots.add_theme_constant_override("separation", 6)
 content.add_child(slots)
 slots.add_child(GameUI.label("Select a slot", 20))
 for i in range(PartyRoster.PARTY_SIZE):
  var slot := _row(_select_slot.bind(i))
  slots.add_child(slot)
  _slots.append(slot)

 var roster_column := VBoxContainer.new()
 roster_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 content.add_child(roster_column)
 roster_column.add_child(GameUI.label("Choose a companion", 20))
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

 var actions := HBoxContainer.new()
 actions.alignment = BoxContainer.ALIGNMENT_CENTER
 actions.add_theme_constant_override("separation", 16)
 root.add_child(actions)
 actions.add_child(GameUI.button("Confirm", _confirm))
 actions.add_child(GameUI.button("Back", _back))

 _discard = ConfirmationDialog.new()
 _discard.dialog_text = "Discard your unconfirmed party changes?"
 _discard.ok_button_text = "Discard"
 _discard.confirmed.connect(func(): closed.emit())
 add_child(_discard)
 _save_error = AcceptDialog.new()
 _save_error.dialog_text = "Could not save your party. Please try again."
 add_child(_save_error)
 _refresh()

func _row(action: Callable) -> Button:
 var row := GameUI.button("", action)
 row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 row.add_theme_font_size_override("font_size", 16)
 return row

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
  _slots[i].text = "%s%s · %s\n%d HP · %.1f DPS" % ["▶ " if i == _selected_slot else "", member.companion_name, member.role, member.max_hp, member.damage_per_second]
 for i in range(_entries.size()):
  var member := roster.members[i]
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
