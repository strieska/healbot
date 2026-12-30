class_name PartyScreen
extends Control

signal closed

const EQUIPMENT_SCREEN := preload("res://scripts/equipment_screen.gd")
const PartyCard := preload("res://scripts/party_card.gd")
const HOLD_SECONDS := 0.30
const HOLD_SLOP := 12.0

var roster: PartyRoster
var selection: PartySelection
var characters: CharacterProgress
var _root: VBoxContainer
var _equipment: Control
var _draft: Array[String]
var _slots: Array[PartyCard] = []
var _entries: Array[PartyCard] = []
var _roster_scroll: ScrollContainer
var _roster_scrolling := false
var _equipment_scroll_position := 0
var _discard: ConfirmationDialog
var _save_error: AcceptDialog

var _hold: Timer
var _pressed_card: PartyCard
var _pressed_with_touch := false
var _press_position: Vector2
var _pointer_position: Vector2
var _drag_portrait: PartyCard.FramedPortrait
var _drop_slot := -1

func _ready() -> void:
	_draft = selection.confirmed_ids()
	_root = GameUI.screen(self)
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(content)
	_build_lineup(content)
	_build_roster(content)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	_root.add_child(actions)
	actions.add_child(GameUI.button("Confirm", _confirm, MenuButtonTrim.Icon.CONFIRM))
	actions.add_child(GameUI.button("Back", _back, MenuButtonTrim.Icon.BACK))
	_build_dialogs()

	_hold = Timer.new()
	_hold.one_shot = true
	_hold.wait_time = HOLD_SECONDS
	_hold.timeout.connect(_pick_up_card)
	add_child(_hold)
	_drag_portrait = PartyCard.FramedPortrait.new(72)
	_drag_portrait.modulate.a = 0.92
	_drag_portrait.hide()
	add_child(_drag_portrait)
	get_window().focus_exited.connect(_clear_pointer)
	_refresh()

func _build_lineup(parent: HBoxContainer) -> void:
	var panel := GameUI.panel(Color("17363e"), Color("987a51"), 12)
	panel.custom_minimum_size.x = 316
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 0.45
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	column.add_child(_section_title("Active Lineup"))
	for i in range(PartyRoster.PARTY_SIZE):
		var card := _make_card(true)
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_slots.append(card)
		column.add_child(card)

func _build_roster(parent: HBoxContainer) -> void:
	var panel := GameUI.panel(Color("15333d"), Color("477d81"), 12)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)

	column.add_child(_section_title("Roster"))

	_roster_scroll = ScrollContainer.new()
	_roster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_roster_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_roster_scroll.scroll_deadzone = int(HOLD_SLOP)
	_roster_scroll.follow_focus = true
	_roster_scroll.scroll_started.connect(func(): _roster_scrolling = true)
	_roster_scroll.scroll_ended.connect(func(): _roster_scrolling = false)
	column.add_child(_roster_scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_roster_scroll.add_child(grid)
	for member in roster.members:
		var card := _make_card(false)
		_entries.append(card)
		grid.add_child(card)

func _section_title(title: String) -> Label:
	var heading := GameUI.heading(title, 24)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.add_theme_color_override("font_color", GameUI.GOLD)
	return heading

func _make_card(is_slot: bool) -> PartyCard:
	var card := PartyCard.new(is_slot)
	card.pressed.connect(func(): _show_equipment(card.member_id))
	return card

func _build_dialogs() -> void:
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
	add_child(_save_error)
	GameUI.decorate_menu_button(_save_error.get_ok_button(), MenuButtonTrim.Icon.CONFIRM)

func _input(event: InputEvent) -> void:
	if not _root.visible or _discard.visible or _save_error.visible:
		return
	var from_touch := event.device == InputEvent.DEVICE_ID_EMULATION
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# Godot 4.7 scrolls from the mouse events emulated by touch. Pass the
		# press and release through so the scroller can start and end its gesture.
		if _handle_pointer_button(event, from_touch) and not from_touch:
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _pressed_card != null and _pressed_with_touch == from_touch:
		_move_pointer(event.position)
		if _drag_portrait.visible or not from_touch:
			get_viewport().set_input_as_handled()

func _handle_pointer_button(event: InputEventMouseButton, from_touch: bool) -> bool:
	var point := event.position
	if event.pressed:
		if _pressed_card != null:
			return false
		var card := _card_at(point)
		if card == null or (from_touch and _roster_scrolling and _entries.has(card)):
			return false
		_pressed_card = card
		_pressed_with_touch = from_touch
		_press_position = point
		_pointer_position = point
		_hold.start()
		return true

	if _pressed_card == null or _pressed_with_touch != from_touch:
		return false
	var id := _pressed_card.member_id
	var drop := _slot_at(point) if _drag_portrait.visible else -1
	var tapped := not _hold.is_stopped() and _pressed_card == _card_at(point) and point.distance_to(_press_position) <= HOLD_SLOP
	_clear_pointer()
	if not event.is_canceled():
		if drop >= 0:
			_place_companion(id, drop)
		elif tapped:
			_show_equipment.call_deferred(id)
	return true

func _move_pointer(point: Vector2) -> void:
	_pointer_position = point
	if _drag_portrait.visible:
		_move_drag_portrait()
	elif point.distance_to(_press_position) > HOLD_SLOP:
		_hold.stop()

func _pick_up_card() -> void:
	_pressed_card.modulate.a = 0.55
	_drag_portrait.image.texture = roster.find_member(_pressed_card.member_id).portrait
	_drag_portrait.show()
	_move_drag_portrait()

func _move_drag_portrait() -> void:
	var point := get_global_transform().affine_inverse() * _pointer_position
	var preview_position := point - Vector2(_drag_portrait.size.x * 0.5, _drag_portrait.size.y + 8.0)
	_drag_portrait.position = preview_position.clamp(Vector2.ZERO, (size - _drag_portrait.size).max(Vector2.ZERO))
	_highlight_slot(_slot_at(_pointer_position))

func _highlight_slot(index: int) -> void:
	if _drop_slot == index:
		return
	if _drop_slot >= 0:
		_slots[_drop_slot].highlight_drop(false)
	_drop_slot = index
	if _drop_slot >= 0:
		_slots[_drop_slot].highlight_drop(true)

func _clear_pointer() -> void:
	_hold.stop()
	if _pressed_card != null:
		_pressed_card.modulate.a = 1.0
	_pressed_card = null
	_drag_portrait.hide()
	_highlight_slot(-1)

func _slot_at(point: Vector2) -> int:
	for i in range(_slots.size()):
		if _slots[i].get_global_rect().has_point(point):
			return i
	return -1

func _card_at(point: Vector2) -> PartyCard:
	var index := _slot_at(point)
	if index >= 0:
		return _slots[index]
	if _roster_scroll.get_global_rect().has_point(point):
		for entry in _entries:
			if entry.get_global_rect().has_point(point):
				return entry
	return null

func _place_companion(id: String, slot: int) -> void:
	var previous_slot := _draft.find(id)
	if previous_slot == slot:
		return
	if previous_slot >= 0:
		_draft[previous_slot] = _draft[slot]
	_draft[slot] = id
	_refresh()

func _show_equipment(id: String) -> void:
	if _equipment != null:
		return
	_clear_pointer()
	_equipment_scroll_position = _roster_scroll.scroll_vertical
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
	_roster_scroll.set_deferred("scroll_vertical", _equipment_scroll_position)

func _show_equipment_save_error() -> void:
	_save_error.dialog_text = "Could not save your equipment. Please try again."
	_save_error.popup_centered()

func _refresh() -> void:
	for i in range(_slots.size()):
		var card := _slots[i]
		card.show_member(roster.find_member(_draft[i]), characters, true)
		card.accessibility_name = "Lineup slot %d · %s" % [i + 1, card.accessibility_name]
	for i in range(_entries.size()):
		var member := roster.members[i]
		_entries[i].show_member(member, characters, _draft.has(member.id))

func _confirm() -> void:
	_clear_pointer()
	if selection.confirm(_draft):
		closed.emit()
	else:
		_save_error.dialog_text = "Could not save your party. Please try again."
		_save_error.popup_centered()

func _back() -> void:
	_clear_pointer()
	if _draft == selection.confirmed_ids():
		closed.emit()
	else:
		_discard.popup_centered()
