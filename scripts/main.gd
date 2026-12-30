extends Control

const ROSTER: PartyRoster = preload("res://companions/roster.tres")
const VICTORY_ART := preload("res://assets/art/result_victory.jpg")
const DEFEAT_ART := preload("res://assets/art/result_defeat.jpg")
const RESULT_DELAY := 2.5
const BATTLE_STATS := preload("res://scripts/battle_stats_view.gd")
const TALENT_TREE := preload("res://scripts/talent_tree_view.gd")
var _encounter: EncounterConfig = EncounterCatalog.ALL[0]
var _encounter_index := -1
const PARTY_SCREEN := preload("res://scenes/party_screen.tscn")

@export var healer_role: Companion.Role = Combat.DEFAULT_HEALER_ROLE
@export var healer_class: HealerClass = Combat.DEFAULT_HEALER_CLASS

var _selection: PartySelection
var _progress: EncounterProgress
var _characters: CharacterProgress
var _reward_rng := RandomNumberGenerator.new()
var _screen: Control
var _talent_draft: Array[String] = []
var _talent_return: Callable
var _talent_view: TALENT_TREE

func _ready() -> void:
	var errors := ROSTER.validate()
	if healer_role not in Companion.Role.values():
		errors.append("Healer: Invalid role.")
	for error in Combat.HEALER_ATTRIBUTES.validate():
		errors.append("Healer: " + error)
	if healer_class == null:
		errors.append("Select a healer class.")
	else:
		errors.append_array(healer_class.validate())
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
	stack.add_child(GameUI.button("Encounters", _show_levels, MenuButtonTrim.Icon.ENCOUNTER))
	stack.add_child(GameUI.button("Party", _open_party, MenuButtonTrim.Icon.PARTY))
	stack.add_child(GameUI.button("Talent Tree", _open_talent_tree, MenuButtonTrim.Icon.TALENTS))
	stack.add_child(GameUI.button("Exit", func(): get_tree().quit(), MenuButtonTrim.Icon.EXIT))
	root.add_spacer(false)

func _open_party(return_to: Callable = _show_menu) -> void:
	var screen := PARTY_SCREEN.instantiate() as PartyScreen
	screen.roster = ROSTER
	screen.selection = _selection
	screen.characters = _characters
	screen.closed.connect(return_to)
	_mount(screen)

func _open_talent_tree(return_to: Callable = _show_menu, message := "") -> void:
	_talent_draft.clear()
	_talent_return = return_to
	_talent_view = null
	_show_talent_tree(message)

func _show_talent_tree(message := "") -> void:
	var offset := _talent_view.scroll_offset() if is_instance_valid(_talent_view) else Vector2i.ZERO
	var root := _new_screen()
	var level := _characters.level(CharacterProgress.HEALER)
	var learned := _characters.learned_talents(healer_class)
	_talent_view = TALENT_TREE.new(healer_class, level, learned, _talent_draft, _characters.level_label(CharacterProgress.HEALER))
	_talent_view.talent_chosen.connect(_toggle_talent)
	root.add_child(_talent_view)
	_talent_view.restore_scroll_offset(offset)
	if not message.is_empty():
		root.add_child(GameUI.label(message, 16))
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 14)
	root.add_child(actions)
	var talent_button := GameUI.button("Reset Talents", _reset_talents, MenuButtonTrim.Icon.TALENTS)
	talent_button.disabled = learned.is_empty() and _talent_draft.is_empty()
	actions.add_child(talent_button)
	var confirm := GameUI.button("Confirm Talents", _confirm_talents, MenuButtonTrim.Icon.CONFIRM)
	confirm.disabled = _talent_draft.is_empty()
	actions.add_child(confirm)
	actions.add_child(GameUI.button("Back", _close_talent_tree, MenuButtonTrim.Icon.BACK))

func _close_talent_tree() -> void:
	_talent_draft.clear()
	_talent_view = null
	_talent_return.call()

func _reset_talents() -> void:
	if _characters.reset_talents(healer_class) != OK:
		_show_talent_tree("Could not save your talent settings.")
		return
	_talent_draft.clear()
	_show_talent_tree()

func _toggle_talent(talent_id: String) -> void:
	var level := _characters.level(CharacterProgress.HEALER)
	var learned := _characters.learned_talents(healer_class)
	if talent_id in _talent_draft:
		_talent_draft.erase(talent_id)
		var remaining := _talent_draft.duplicate()
		_talent_draft.clear()
		for id in remaining:
			var dependent := healer_class.find_talent(id)
			if healer_class.talent_reason(dependent, level, learned).is_empty():
				learned.append(id)
				_talent_draft.append(id)
	else:
		var talent := healer_class.find_talent(talent_id)
		var selected: Array[String] = learned + _talent_draft
		if talent != null and healer_class.talent_reason(talent, level, selected).is_empty():
			_talent_draft.append(talent_id)
	_show_talent_tree()

func _confirm_talents() -> void:
	if _characters.confirm_talents(healer_class, _talent_draft) != OK:
		_show_talent_tree("Could not confirm your talents.")
		return
	_talent_draft.clear()
	_show_talent_tree()

func _show_levels() -> void:
	var screen := Control.new()
	_mount(screen)
	var map := EncounterMap.new()
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map.selected_index = _encounter_index
	map.unlocked_count = _progress.unlocked_count()
	map.encounter_selected.connect(_select_encounter)
	screen.add_child(map)
	var back := GameUI.button("Back", _show_menu, MenuButtonTrim.Icon.BACK)
	back.custom_minimum_size.x = 144
	back.position = Vector2(22, 18)
	screen.add_child(back)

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
	root.add_child(GameUI.heading("Possible Rewards", 23))
	root.add_child(_item_list(_encounter.loot.keys(), 19))
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 14)
	root.add_child(actions)
	actions.add_child(GameUI.button("Fight", _start_encounter, MenuButtonTrim.Icon.ENCOUNTER))
	actions.add_child(GameUI.button("Party", _open_party.bind(_select_encounter.bind(index)), MenuButtonTrim.Icon.PARTY))
	actions.add_child(GameUI.button("Back", _show_levels, MenuButtonTrim.Icon.BACK))
	root.add_spacer(false)

func _start_encounter() -> void:
	if not _progress.is_unlocked(_encounter_index):
		return
	var errors := _encounter.validate()
	if not errors.is_empty():
		_show_errors("Invalid encounter configuration", errors, _show_levels)
		return
	var loadout := healer_class.loadout_for_talents(_characters.learned_talents(healer_class))
	if loadout.spells.is_empty():
		_open_talent_tree(_select_encounter.bind(_encounter_index), "Confirm a healing spell before starting the fight.")
		return
	var screen := FightScreen.new()
	screen.encounter = _encounter
	screen.stage_number = _encounter_index + 1
	var lineup := _selection.confirmed_ids()
	for member in ROSTER.resolve(lineup):
		var stats := _characters.combat_stats(member.id, member.max_hp, member.attack_damage, member.attributes, member.attack_interval)
		var equipped := member.duplicate() as Companion
		equipped.max_hp = stats.hp
		equipped.attack_damage = stats.damage
		equipped.attributes = stats.attributes
		screen.companions.append(equipped)
	var healer := _characters.combat_stats(CharacterProgress.HEALER, Combat.HEALER_MAX_HP, 0.0, Combat.HEALER_ATTRIBUTES)
	screen.combat = Combat.new(_encounter, screen.companions, null, healer.attributes, healer.hp, healer_role, loadout)
	screen.finished.connect(_show_result)
	screen.left.connect(_show_levels)
	_mount(screen)

func _show_result(combat: Combat) -> void:
	var fight_screen := _screen
	var won := combat.outcome == Combat.Outcome.VICTORY
	var earned_xp := _encounter.reward_xp(won)
	var drops: Array[String] = []
	if won:
		drops = _encounter.roll_loot(_reward_rng)
	var reward_error := _characters.record_fight(_selection.confirmed_ids(), earned_xp, drops)
	var save_error := OK
	if won and reward_error == OK:
		save_error = _progress.record_victory(_encounter_index)
	await get_tree().create_timer(RESULT_DELAY).timeout
	if _screen != fight_screen:
		return
	var result_art := VICTORY_ART if won else DEFEAT_ART
	var root := _new_screen(0.19, result_art)
	var title := GameUI.heading("Victory!" if won else "Defeat", 59)
	title.add_theme_color_override("font_color", Color("80dca0") if won else Color("f18a83"))
	root.add_child(title)
	_add_result_pages(root, combat, drops, reward_error, save_error)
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

func _add_result_pages(root: VBoxContainer, combat: Combat, drops: Array[String], reward_error: Error, save_error: Error) -> void:
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 10)
	root.add_child(tabs)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(pages)

	var rewards := VBoxContainer.new()
	rewards.alignment = BoxContainer.ALIGNMENT_CENTER
	rewards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rewards.add_theme_constant_override("separation", 8)
	pages.add_child(rewards)
	rewards.add_child(GameUI.label("100 Gold" if combat.outcome == Combat.Outcome.VICTORY else "0 Gold", 24))
	if reward_error != OK:
		rewards.add_child(GameUI.label("Could not save XP and item rewards.", 18))
	elif drops.is_empty():
		rewards.add_child(GameUI.label("No items dropped", 18))
	else:
		rewards.add_child(_item_list(drops, 18))
	if save_error != OK:
		rewards.add_child(GameUI.label("Could not save your encounter progress.", 18))

	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	stats.add_child(GameUI.label("Battle time · %.1f s" % combat.time, 18))
	stats.add_child(BATTLE_STATS.new(combat))
	stats.hide()
	pages.add_child(stats)
	var group := ButtonGroup.new()
	for page in [rewards, stats]:
		var button := Button.new()
		button.text = "Rewards" if page == rewards else "Battle Stats"
		button.custom_minimum_size = Vector2(148, 38)
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = page == rewards
		GameUI.tint_button(button, Color("294c51"), GameUI.GOLD)
		var show_rewards: bool = page == rewards
		button.pressed.connect(func():
			rewards.visible = show_rewards
			stats.visible = not show_rewards
			scroll.scroll_vertical = 0
		)
		tabs.add_child(button)

func _item_list(ids: Array, font_size: int) -> VBoxContainer:
	var items := VBoxContainer.new()
	items.add_theme_constant_override("separation", 2)
	for id in ids:
		var item := GameUI.item_label(id, font_size)
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		items.add_child(item)
	return items

func _show_errors(title: String, errors: PackedStringArray, back: Callable, back_text := "Back") -> void:
	var root := _new_screen()
	root.add_child(GameUI.label(title, 26))
	for error in errors:
		root.add_child(GameUI.label(error, 18))
		push_error(error)
	var icon := MenuButtonTrim.Icon.EXIT if back_text == "Exit" else MenuButtonTrim.Icon.BACK
	root.add_child(GameUI.button(back_text, back, icon))
