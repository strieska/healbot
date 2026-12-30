extends Control

signal closed
signal save_failed

const HEALER_ART := preload("res://assets/art/result_victory.jpg")
const SLOT_SIZE := Vector2(62, 62)
const EMPTY_INK := Color("87a4a8")

var characters: CharacterProgress
var character_id: String
var member: Companion
var _items: GridContainer
var _empty_inventory: Label
var _slots: Dictionary = {}

func _ready() -> void:
	var root := GameUI.screen(self)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 18)
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(layout)
	_build_character(layout)

	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 12)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(details)
	var header := HBoxContainer.new()
	details.add_child(header)
	var title := GameUI.heading(member.companion_name if member else "You · Healer", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(title)
	var back := GameUI.button("Back", func(): closed.emit(), MenuButtonTrim.Icon.BACK)
	back.custom_minimum_size.x = 144
	header.add_child(back)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_child(columns)
	_build_loadout(columns)
	_build_inventory(columns)
	_refresh()

func _build_character(layout: HBoxContainer) -> void:
	var art := _healer_portrait() if member == null else (member.artwork if member.artwork else member.portrait)
	var frame := AspectRatioContainer.new()
	frame.ratio = art.get_size().aspect() if art else 2.0 / 3.0
	frame.alignment_horizontal = AspectRatioContainer.ALIGNMENT_BEGIN
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(frame)
	layout.resized.connect(func():
		frame.custom_minimum_size.x = minf(ceilf(layout.size.y * frame.ratio), layout.size.x * 0.45)
	)

	var portrait := TextureRect.new()
	portrait.name = "CharacterPortrait"
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.texture = art
	frame.add_child(portrait)

	var trim := Panel.new()
	trim.name = "PortraitFrame"
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var brass := GameUI.surface(Color.TRANSPARENT, Color("bd965f"), 0, 0, false)
	brass.set_border_width(SIDE_BOTTOM, 3)
	trim.add_theme_stylebox_override("panel", brass)
	frame.add_child(trim)

func _healer_portrait() -> Texture2D:
	var portrait := AtlasTexture.new()
	portrait.atlas = HEALER_ART
	portrait.region = Rect2(1220, 0, 680, 950)
	portrait.filter_clip = true
	return portrait

func _build_loadout(columns: HBoxContainer) -> void:
	var panel := GameUI.panel(Color("132f38"), Color("8c7657"), 10)
	panel.custom_minimum_size.x = 104
	columns.add_child(panel)
	var loadout := VBoxContainer.new()
	loadout.alignment = BoxContainer.ALIGNMENT_CENTER
	loadout.add_theme_constant_override("separation", 5)
	panel.add_child(loadout)
	for slot in EncounterRewards.SLOTS:
		var frame := ItemButton.new()
		frame.custom_minimum_size = SLOT_SIZE
		frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		frame.add_child(GearGlyph.new(slot))
		frame.pressed.connect(_change_equipment.bind(slot, CharacterProgress.EMPTY_SLOT))
		loadout.add_child(frame)
		_slots[slot] = frame

func _build_inventory(columns: HBoxContainer) -> void:
	var panel := GameUI.panel(Color("173d46"), Color("508781"), 12)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)
	content.add_child(GameUI.heading("Inventory", 24))

	_empty_inventory = GameUI.label("No unequipped gear", 18)
	content.add_child(_empty_inventory)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	content.add_child(scroll)
	_items = GridContainer.new()
	_items.columns = 3
	_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items.add_theme_constant_override("h_separation", 8)
	_items.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_items)

func _refresh() -> void:
	for child in _items.get_children():
		_items.remove_child(child)
		child.queue_free()

	var stock := {}
	for slot in EncounterRewards.SLOTS:
		var current := characters.equipped(character_id, slot)
		_update_slot(slot, characters.item_id(current))
		for copy in characters.available_items(character_id, slot):
			if copy == current:
				continue
			var id := characters.item_id(copy)
			if not stock.has(id):
				stock[id] = {"copy": copy, "count": 0}
			stock[id].count += 1

	_empty_inventory.visible = stock.is_empty()
	for id in stock:
		_items.add_child(_item_tile(id, stock[id].copy, stock[id].count))

func _update_slot(slot: String, id: String) -> void:
	var frame: ItemButton = _slots[slot]
	var is_empty := id.is_empty()
	frame.item_id = id
	frame.disabled = is_empty
	var ink := EMPTY_INK if is_empty else EncounterRewards.item_color(id)
	var glyph := frame.get_child(0) as GearGlyph
	glyph.modulate = ink
	glyph.equipped = not is_empty
	glyph.queue_redraw()
	frame.accessibility_name = "%s · %s" % [slot, "Empty" if is_empty else EncounterRewards.item_name(id)]
	frame.tooltip_text = frame.accessibility_name if is_empty else EncounterRewards.bonuses(id)
	GameUI.tint_button(frame, Color("214b51"), ink)

func _item_tile(id: String, copy: int, count: int) -> Button:
	var item: Dictionary = EncounterRewards.ITEMS[id]
	var ink := EncounterRewards.item_color(id)
	var tile := ItemButton.new()
	tile.item_id = id
	tile.custom_minimum_size.y = 104
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stats := EncounterRewards.bonuses(id)
	tile.tooltip_text = "%s · %s" % [item.slot, stats]
	tile.accessibility_name = "Equip %s · %s" % [item.name, tile.tooltip_text]
	GameUI.tint_button(tile, Color("21474e"), ink.darkened(0.24))
	tile.pressed.connect(_change_equipment.bind(item.slot, copy))

	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	content.add_theme_constant_override("separation", 3)
	tile.add_child(content)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(header)
	var glyph := GearGlyph.new(item.slot)
	glyph.custom_minimum_size = Vector2(25, 25)
	glyph.modulate = ink
	header.add_child(glyph)
	if count > 1:
		var quantity := _tile_label("×%d" % count, 13, GameUI.CREAM)
		quantity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		header.add_child(quantity)
	content.add_child(_tile_label(item.name, 16, ink))
	var bonuses := _tile_label(stats, 13, Color("b8d5d0"))
	bonuses.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(bonuses)
	return tile

func _tile_label(caption: String, font_size: int, ink: Color) -> Label:
	var label := GameUI.label(caption, font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_color_override("font_color", ink)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _change_equipment(slot: String, copy: int) -> void:
	if characters.equip(character_id, slot, copy) == OK:
		_refresh()
	else:
		save_failed.emit()

class ItemButton extends Button:
	var item_id := ""

	func _make_custom_tooltip(details: String) -> Object:
		if item_id.is_empty():
			return null
		var panel := GameUI.panel(Color("173b44"), Color("508781"), 8)
		var content := VBoxContainer.new()
		panel.add_child(content)
		var title := GameUI.item_label(item_id, 16)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		content.add_child(title)
		var stats := GameUI.label(details, 14)
		stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		content.add_child(stats)
		return panel

class GearGlyph extends Control:
	var slot: String
	var equipped := false

	func _init(slot_name: String) -> void:
		slot = slot_name
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		resized.connect(queue_redraw)

	func _draw() -> void:
		var scale_factor := minf(size.x, size.y) * 0.70 / 24.0
		draw_set_transform((size - Vector2.ONE * 24.0 * scale_factor) * 0.5, 0.0, Vector2.ONE * scale_factor)
		match slot:
			"Weapon":
				_shape([Vector2(5, 21), Vector2(10, 16), Vector2(6, 12), Vector2(8, 10), Vector2(11, 13), Vector2(17, 7), Vector2(22, 2), Vector2(21, 8), Vector2(14, 16), Vector2(17, 19), Vector2(15, 21), Vector2(12, 18), Vector2(7, 23)])
			"Helmet":
				_shape([Vector2(3, 10), Vector2(6, 5), Vector2(12, 2), Vector2(18, 5), Vector2(21, 10), Vector2(21, 20), Vector2(15, 22), Vector2(15, 14), Vector2(9, 14), Vector2(9, 22), Vector2(3, 20)])
			"Chest":
				_shape([Vector2(7, 3), Vector2(10, 7), Vector2(14, 7), Vector2(17, 3), Vector2(22, 7), Vector2(23, 12), Vector2(19, 14), Vector2(18, 22), Vector2(6, 22), Vector2(5, 14), Vector2(1, 12), Vector2(2, 7)])
			"Offhand":
				_shape([Vector2(3, 4), Vector2(12, 2), Vector2(21, 4), Vector2(20, 13), Vector2(17, 19), Vector2(12, 23), Vector2(7, 19), Vector2(4, 13)])
			"Boots":
				_shape([Vector2(5, 2), Vector2(14, 2), Vector2(14, 12), Vector2(21, 15), Vector2(22, 21), Vector2(3, 21), Vector2(3, 15)])
		if equipped:
			draw_set_transform(Vector2.ZERO)
			var badge := size - Vector2(10, 10)
			draw_circle(badge, 7, GameUI.INK, true, -1.0, true)
			draw_line(badge + Vector2(-4, 0), badge + Vector2(-1, 3), Color.WHITE, 2, true)
			draw_line(badge + Vector2(-1, 3), badge + Vector2(4, -3), Color.WHITE, 2, true)

	func _shape(points: Array[Vector2]) -> void:
		draw_colored_polygon(PackedVector2Array(points), Color.WHITE)
