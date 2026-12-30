extends VBoxContainer

signal talent_chosen(id: String)

var _scroll: ScrollContainer

func _init(healer_class: HealerClass, level: int, learned: Array[String], pending: Array[String], level_label: String) -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	add_child(GameUI.heading("Talent Tree", 36))
	add_child(GameUI.label("%s · %s" % [healer_class.display_name, level_label], 18))
	var selected: Array[String] = learned + pending
	add_child(GameUI.label("Talent points available: %d" % maxi(0, level - selected.size()), 19))
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_scroll)
	var branches := HBoxContainer.new()
	branches.alignment = BoxContainer.ALIGNMENT_CENTER
	branches.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	branches.add_theme_constant_override("separation", 14)
	_scroll.add_child(branches)
	for spell in healer_class.spell_catalog():
		var branch := _spell_branch(branches, spell.display_name)
		if spell in healer_class.spells:
			_add_node(branch, "Starting spell", "Available in combat", "Learned")
		for talent in healer_class.talents:
			if talent.spell.id == spell.id:
				var is_pending := talent.id in pending
				var reason := "" if is_pending else healer_class.talent_reason(talent, level, selected)
				_add_node(branch, talent.display_name, talent.description(), reason, talent.id, is_pending)

func scroll_offset() -> Vector2i:
	return Vector2i(_scroll.scroll_horizontal, _scroll.scroll_vertical)

func restore_scroll_offset(offset: Vector2i) -> void:
	_scroll.set_deferred("scroll_horizontal", offset.x)
	_scroll.set_deferred("scroll_vertical", offset.y)

func _spell_branch(branches: HBoxContainer, spell_name: String) -> VBoxContainer:
	var panel := GameUI.panel(Color("173b44f2"), Color("5e9d8e"), 12)
	panel.custom_minimum_size.x = 240
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	branches.add_child(panel)
	var branch := VBoxContainer.new()
	branch.add_theme_constant_override("separation", 8)
	panel.add_child(branch)
	branch.add_child(GameUI.heading(spell_name, 22))
	return branch

func _add_node(branch: VBoxContainer, title: String, description: String, reason: String, talent_id := "", pending := false) -> void:
	var button := Button.new()
	var status := reason
	if reason.is_empty():
		status = "Selected · tap to remove" if pending else "Select for 1 point"
	button.text = "%s\n%s\n%s" % [title, description, status]
	button.accessibility_name = "%s · %s · %s" % [title, description, status]
	button.custom_minimum_size.y = 68
	button.add_theme_font_size_override("font_size", 15)
	button.disabled = not reason.is_empty()
	var active := reason == "Learned" or pending
	GameUI.tint_button(button, Color("295249") if active else Color("263c44"), GameUI.GOLD if active or not button.disabled else Color("536970"))
	button.pressed.connect(func(): talent_chosen.emit(talent_id))
	branch.add_child(button)
