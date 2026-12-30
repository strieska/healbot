class_name FightScreen
extends Control

signal finished(combat: Combat)
signal left

const DRAG_THRESHOLD := 18.0
const PARTY_EDGE := Color("51808a")
const HEALTH_LOW := Color("e3575d")
const HEALTH_MID := Color("f6c465")
const FALLEN_BAR := Color("353c42")
const FALLEN_EDGE := Color("747d84")
const MANA_FLASH := preload("res://assets/art/mana_flash.gdshader")

var encounter: EncounterConfig
var stage_number := 1
var combat: Combat
var companions: Array[Companion] = []
var _selected_spell := 0
var frames: Array[Button] = []
var bars: Array[ProgressBar] = []
var spell_buttons: Array[SpellButton] = []
var hp_labels: Array[Label] = []
var boss_bar: ProgressBar
var cast_bar: ProgressBar
var mana_bar: ProgressBar
var mana_label: Label
var battlefield: Control
var drag_feedback: Control
var _drag_spell := -1
var _drag_origin := Vector2.ZERO
var _dragging := false
var _pause_button: Button
var _pause_overlay: ColorRect
var _mana_flash: ColorRect
var _mana_flash_tween: Tween

func _ready() -> void:
	var scene_root := GameUI.screen(self, true, 0.9)
	var header := HBoxContainer.new()
	scene_root.add_child(header)
	var title := GameUI.heading("1-%d" % stage_number, 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_pause_button = GameUI.button("Pause", _pause, MenuButtonTrim.Icon.PAUSE, true)
	header.add_child(_pause_button)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 13)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scene_root.add_child(columns)
	_build_party_panel(columns)
	_build_stage(columns)
	_build_spell_panel(columns)
	drag_feedback = preload("res://scripts/drag_feedback.gd").new()
	drag_feedback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	drag_feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(drag_feedback)
	_mana_flash = ColorRect.new()
	_mana_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mana_flash.modulate.a = 0.0
	var flash_material := ShaderMaterial.new()
	flash_material.shader = MANA_FLASH
	_mana_flash.material = flash_material
	add_child(_mana_flash)
	_mana_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_update_display()

func _build_party_panel(columns: HBoxContainer) -> void:
	var panel := GameUI.panel(Color("173b44"), Color("3b7072"), 11)
	panel.custom_minimum_size.x = 342
	columns.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)
	content.add_child(GameUI.heading("Party", 21))
	for i in range(combat.party.size()):
		_add_party_frame(content, i)

func _add_party_frame(panel: VBoxContainer, index: int) -> void:
	var member := combat.party[index]
	var role := Companion.role_label(member.role)
	var accent := GameUI.GREEN if index == 0 else (Color("79dcdd") if member.role == Companion.Role.TANK else Color("ffc575"))
	var frame := Button.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.custom_minimum_size.y = 72
	GameUI.tint_button(frame, Color("244f56"), PARTY_EDGE)
	frame.pressed.connect(_select_target.bind(index))
	var attack_info := "Healing only"
	if index > 0:
		var crit := Elements.critical_chance(companions[index - 1].critical_chance, member.attributes.affinity, encounter.boss_affinity)
		attack_info = "%.1f%% crit against this boss" % crit
	frame.tooltip_text = "%s · %s\n%s affinity · %s\n%s" % [
		member.display_name, role, Elements.display_name(member.attributes.affinity), attack_info,
		GameUI.attributes_tooltip(member.attributes),
	]
	panel.add_child(frame)
	frames.append(frame)

	var info := VBoxContainer.new()
	info.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	info.offset_left = 10
	info.offset_right = -10
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 4)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(info)

	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 6)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(heading)
	var name_label := GameUI.heading(member.display_name, 19)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(name_label)
	var role_label := GameUI.label(role.to_upper(), 12)
	role_label.add_theme_color_override("font_color", accent)
	role_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(role_label)
	var affinity := ElementBadge.new(member.attributes.affinity, false)
	affinity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(affinity)

	var bar := GameUI.progress(member.max_hp)
	bar.step = 0.0
	bar.custom_minimum_size.y = 26
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameUI.color_bar(bar, GameUI.GREEN)
	info.add_child(bar)
	bars.append(bar)

	var hp := GameUI.label("", 15)
	hp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp.add_theme_color_override("font_outline_color", GameUI.INK)
	hp.add_theme_constant_override("outline_size", 5)
	hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(hp)
	hp_labels.append(hp)

func _build_stage(columns: HBoxContainer) -> void:
	var panel := GameUI.panel(Color("163840"), Color("5e9d8e"), 10)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(panel)
	var center := VBoxContainer.new()
	center.add_theme_constant_override("separation", 6)
	panel.add_child(center)
	var banner := HBoxContainer.new()
	banner.add_theme_constant_override("separation", 14)
	center.add_child(banner)
	var boss_name := GameUI.heading(encounter.boss_name, 21)
	banner.add_child(boss_name)
	banner.add_child(ElementBadge.new(encounter.boss_affinity, false))
	boss_bar = GameUI.progress(encounter.boss_health)
	boss_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	GameUI.color_bar(boss_bar, GameUI.CORAL)
	banner.add_child(boss_bar)

	battlefield = preload("res://scripts/battlefield.gd").new()
	battlefield.combat = combat
	battlefield.companions = companions
	battlefield.size_flags_vertical = Control.SIZE_EXPAND_FILL
	battlefield.custom_minimum_size.y = 175
	battlefield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(battlefield)

	var mana_row := HBoxContainer.new()
	mana_row.add_theme_constant_override("separation", 12)
	center.add_child(mana_row)
	mana_label = GameUI.label("Mana", 15)
	mana_label.custom_minimum_size.x = 125
	mana_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	mana_row.add_child(mana_label)
	mana_bar = GameUI.progress(Combat.MAX_MANA)
	mana_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mana_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	GameUI.color_bar(mana_bar, Color("66cfee"))
	mana_row.add_child(mana_bar)

	var cast_track := Control.new()
	cast_track.custom_minimum_size.y = 8
	cast_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(cast_track)
	cast_bar = GameUI.progress(1.0)
	cast_bar.step = 0.0
	cast_bar.custom_minimum_size.y = 8
	cast_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameUI.color_bar(cast_bar, GameUI.GOLD)
	cast_bar.value = 0
	cast_track.add_child(cast_bar)
	cast_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	cast_bar.offset_bottom = 8
	cast_track.resized.connect(_size_cast_bar)
	resized.connect(_size_cast_bar)
	_size_cast_bar()

func _size_cast_bar() -> void:
	var available := (cast_bar.get_parent() as Control).size.x
	var half_width := floorf(minf(available, get_viewport_rect().size.x / 3.0) * 0.5)
	cast_bar.offset_left = -half_width
	cast_bar.offset_right = half_width

func _build_spell_panel(columns: HBoxContainer) -> void:
	var rail := GameUI.panel(Color("183741"), Color("53787b"), 11)
	columns.add_child(rail)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 13)
	rail.add_child(stack)
	stack.add_child(GameUI.heading("Spells", 20))
	for i in range(combat.spells.size()):
		var spell_button := SpellButton.new(combat.spells[i])
		spell_button.tooltip_text += "\n" + combat.spell_description(i)
		spell_button.pressed.connect(_choose_spell.bind(i))
		stack.add_child(spell_button)
		spell_buttons.append(spell_button)

func _input(event: InputEvent) -> void:
	if _pause_overlay != null or not combat.can_cast():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			for i in range(spell_buttons.size()):
				if combat.spells[i].requires_target() and spell_buttons[i].get_global_rect().has_point(event.position):
					_drag_spell = i
					_drag_origin = event.position
					_dragging = false
					drag_feedback.points.assign([event.position])
					drag_feedback.target_rect = Rect2()
					drag_feedback.queue_redraw()
					break
		elif _drag_spell >= 0:
			if _dragging:
				for i in range(frames.size()):
					if combat.can_target_spell(_drag_spell, i) and frames[i].get_global_rect().has_point(event.position):
						_request_cast(_drag_spell, i)
						break
			_clear_drag()
	elif event is InputEventMouseMotion and _drag_spell >= 0:
		if event.position.distance_to(_drag_origin) >= DRAG_THRESHOLD:
			_dragging = true
		drag_feedback.points.append(event.position)
		if drag_feedback.points.size() > 18:
			drag_feedback.points.pop_front()
		drag_feedback.target_rect = Rect2()
		if _dragging:
			for i in range(frames.size()):
				if combat.can_target_spell(_drag_spell, i) and frames[i].get_global_rect().has_point(event.position):
					drag_feedback.target_rect = frames[i].get_global_rect()
					break
		drag_feedback.queue_redraw()

func _clear_drag() -> void:
	_drag_spell = -1
	_dragging = false
	drag_feedback.points.clear()
	drag_feedback.target_rect = Rect2()
	drag_feedback.queue_redraw()

func _choose_spell(index: int) -> void:
	if _pause_overlay != null or not combat.can_cast():
		return
	if not combat.spells[index].requires_target():
		_request_cast(index, -1)
		return
	_selected_spell = index
	_update_display()

func _select_target(index: int) -> void:
	if _pause_overlay == null and combat.can_cast() and combat.can_target_spell(_selected_spell, index):
		_request_cast(_selected_spell, index)

func _request_cast(spell_index: int, party_index: int) -> void:
	match combat.try_cast(spell_index, party_index):
		Combat.CastResult.STARTED, Combat.CastResult.QUEUED:
			_selected_spell = spell_index
		Combat.CastResult.NOT_ENOUGH_MANA:
			_flash_out_of_mana()
	_update_display()

func _flash_out_of_mana() -> void:
	if _mana_flash_tween != null and _mana_flash_tween.is_valid():
		_mana_flash_tween.kill()
	_mana_flash.modulate.a = 1.0
	_mana_flash_tween = create_tween()
	_mana_flash_tween.tween_property(_mana_flash, "modulate:a", 0.0, 0.16)

func _pause() -> void:
	if _pause_overlay != null or combat.outcome != Combat.Outcome.ACTIVE:
		return
	_clear_drag()
	_pause_button.disabled = true
	battlefield.set_process(false)
	_pause_overlay = ColorRect.new()
	_pause_overlay.color = Color(0, 0, 0, 0.8)
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_pause_overlay)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.offset_left = -150
	box.offset_right = 150
	box.offset_top = -110
	box.offset_bottom = 110
	box.add_theme_constant_override("separation", 12)
	_pause_overlay.add_child(box)
	box.add_child(GameUI.heading("Paused", 36))
	var resume := GameUI.button("Resume", _resume, MenuButtonTrim.Icon.RESUME)
	box.add_child(resume)
	box.add_child(GameUI.button("Back to level select", func(): left.emit(), MenuButtonTrim.Icon.BACK))
	resume.grab_focus()

func _resume() -> void:
	if _pause_overlay == null:
		return
	remove_child(_pause_overlay)
	_pause_overlay.queue_free()
	_pause_overlay = null
	_pause_button.disabled = false
	_pause_button.grab_focus()
	battlefield.set_process(true)

func _process(delta: float) -> void:
	if _pause_overlay != null:
		return
	combat.advance(delta)
	if combat.outcome != Combat.Outcome.ACTIVE:
		set_process(false)
		_pause_button.disabled = true
		_update_display()
		finished.emit(combat)
		return
	_update_display()

func _update_display() -> void:
	boss_bar.value = combat.boss_hp
	for i in range(combat.party.size()):
		_update_party_frame(i)
	mana_bar.value = combat.mana
	mana_label.text = "Mana %d / %d" % [int(combat.mana), int(Combat.MAX_MANA)]
	var can_cast := combat.can_cast()
	for i in range(spell_buttons.size()):
		spell_buttons[i].disabled = not can_cast
		spell_buttons[i].set_selected(can_cast and i == _selected_spell)
		spell_buttons[i].modulate = Color.WHITE if can_cast else Color("a0a0a0")
	if not can_cast:
		if _drag_spell >= 0:
			_clear_drag()
		cast_bar.value = 0.0
		return
	if combat.casting_spell >= 0:
		var spell := combat.spells[combat.casting_spell]
		cast_bar.max_value = spell.cast_time
		cast_bar.value = combat.time - combat.cast_started_at
	else:
		cast_bar.value = 0.0


func _update_party_frame(index: int) -> void:
	var member := combat.party[index]
	var bar := bars[index]
	var frame := frames[index]
	bar.value = member.hp
	frame.disabled = not combat.can_cast() or not combat.can_target_spell(_selected_spell, index)
	if not member.is_alive():
		if hp_labels[index].text != "Fallen":
			hp_labels[index].text = "Fallen"
			var background := bar.get_theme_stylebox("background") as StyleBoxFlat
			background.bg_color = FALLEN_BAR
			background.border_color = FALLEN_EDGE
			if _dragging and drag_feedback.target_rect == frame.get_global_rect():
				drag_feedback.target_rect = Rect2()
				drag_feedback.queue_redraw()
		return
	hp_labels[index].text = "%d / %d HP" % [ceili(member.hp), ceili(member.max_hp)]
	var ratio := bar.ratio
	var fill := bar.get_theme_stylebox("fill") as StyleBoxFlat
	var health_color := HEALTH_LOW.lerp(HEALTH_MID, ratio * 2.0) if ratio < 0.5 else HEALTH_MID.lerp(GameUI.GREEN, ratio * 2.0 - 1.0)
	if fill.bg_color != health_color:
		fill.bg_color = health_color
		fill.border_color = health_color.lightened(0.28)

	var edge := PARTY_EDGE
	if member.impact_until > combat.time:
		edge = Color("ff8181")
	elif member.heal_until > combat.time:
		edge = Color("91ffb5")
	elif index == combat.target:
		edge = GameUI.GOLD
	for state in ["normal", "hover", "pressed"]:
		var style := frame.get_theme_stylebox(state) as StyleBoxFlat
		var border := edge.lightened(0.18) if state == "hover" else edge
		if style.border_color != border:
			style.border_color = border
