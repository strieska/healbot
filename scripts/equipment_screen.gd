extends Control

signal closed
signal save_failed

const SLOT_POSITIONS := {
 "Helmet": Vector2(0.50, 0.13),
 "Chest": Vector2(0.50, 0.37),
 "Weapon": Vector2(0.17, 0.58),
 "Offhand": Vector2(0.83, 0.58),
 "Boots": Vector2(0.50, 0.88),
}
const BODY := [
 Vector2(-14, -120), Vector2(14, -120), Vector2(17, -100),
 Vector2(43, -94), Vector2(57, -78), Vector2(74, -26), Vector2(87, 14),
 Vector2(77, 29), Vector2(61, 26), Vector2(40, -25), Vector2(34, 8),
 Vector2(38, 48), Vector2(32, 132), Vector2(43, 149), Vector2(43, 157),
 Vector2(10, 157), Vector2(6, 140), Vector2(0, 60), Vector2(-6, 140),
 Vector2(-10, 157), Vector2(-43, 157), Vector2(-43, 149), Vector2(-32, 132),
 Vector2(-38, 48), Vector2(-34, 8), Vector2(-40, -25), Vector2(-61, 26),
 Vector2(-77, 29), Vector2(-87, 14), Vector2(-74, -26), Vector2(-57, -78),
 Vector2(-43, -94), Vector2(-17, -100),
]

var characters: CharacterProgress
var character_id: String
var member: Companion
var _stats: Label
var _items: VBoxContainer
var _slots: Dictionary = {}

func _ready() -> void:
 var root := GameUI.screen(self)
 root.add_child(GameUI.heading(member.companion_name if member else "You · Healer", 34))
 _stats = GameUI.label("", 18)
 root.add_child(_stats)

 var columns := HBoxContainer.new()
 columns.add_theme_constant_override("separation", 18)
 columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
 root.add_child(columns)
 _build_inventory(columns)
 _build_loadout(columns)
 root.add_child(GameUI.button("Back", func(): closed.emit(), MenuButtonTrim.Icon.BACK))
 _refresh()

func _build_inventory(columns: HBoxContainer) -> void:
 var panel := GameUI.panel(Color("173d46"), Color("508781"))
 panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 columns.add_child(panel)
 var content := VBoxContainer.new()
 content.add_theme_constant_override("separation", 8)
 panel.add_child(content)
 content.add_child(GameUI.heading("Inventory", 25))
 content.add_child(GameUI.label("Tap an item to equip or swap it.", 16))
 var scroll := ScrollContainer.new()
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 scroll.follow_focus = true
 content.add_child(scroll)
 _items = VBoxContainer.new()
 _items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 _items.add_theme_constant_override("separation", 7)
 scroll.add_child(_items)

func _build_loadout(columns: HBoxContainer) -> void:
 var panel := GameUI.panel(Color("132f38"), Color("8c7657"))
 panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 columns.add_child(panel)
 var content := VBoxContainer.new()
 panel.add_child(content)
 content.add_child(GameUI.heading("Equipment", 25))
 var figure := Control.new()
 figure.custom_minimum_size = Vector2(470, 298)
 figure.size_flags_vertical = Control.SIZE_EXPAND_FILL
 content.add_child(figure)
 figure.draw.connect(_draw_silhouette.bind(figure))
 figure.resized.connect(figure.queue_redraw)
 for slot in SLOT_POSITIONS:
  var frame := _gear_button(54)
  figure.add_child(frame)
  var anchor: Vector2 = SLOT_POSITIONS[slot]
  frame.anchor_left = anchor.x
  frame.anchor_right = anchor.x
  frame.anchor_top = anchor.y
  frame.anchor_bottom = anchor.y
  frame.offset_left = -78
  frame.offset_right = 78
  frame.offset_top = -27
  frame.offset_bottom = 27
  frame.pressed.connect(_change_equipment.bind(slot, CharacterProgress.EMPTY_SLOT))
  _slots[slot] = frame
 content.add_child(GameUI.label("Tap equipped gear to return it to inventory.", 16))

func _draw_silhouette(figure: Control) -> void:
 var center := figure.size * 0.5
 var scale_factor := figure.size.y / 350.0
 figure.draw_set_transform(center, 0.0, Vector2.ONE * scale_factor)
 var body := PackedVector2Array(BODY)
 var fill := Color("36555e")
 var edge := Color("658087")
 figure.draw_circle(Vector2(0, -135), 25, fill, true, -1.0, true)
 figure.draw_arc(Vector2(0, -135), 25, PI, TAU, 28, edge, 2, true)
 figure.draw_colored_polygon(body, fill)
 body.append(body[0])
 figure.draw_polyline(body, edge, 2, true)

func _refresh() -> void:
 var stats := characters.combat_stats(character_id, member.max_hp, member.damage_per_second, member.attributes) if member else characters.combat_stats(character_id, Combat.HEALER_MAX_HP, 0.0, Combat.HEALER_ATTRIBUTES)
 var attributes: CombatAttributes = stats.attributes
 var output := "%.2f DPS" % attributes.boosted_output(stats.dps) if member else "Healing output +%.1f%%" % attributes.power
 _stats.text = "%s   ·   %d HP   ·   %s   ·   %s" % [
  characters.level_label(character_id), stats.hp, output, GameUI.attributes_summary(attributes),
 ]
 for child in _items.get_children():
  _items.remove_child(child)
  child.queue_free()

 var stock := {}
 for slot in EncounterRewards.SLOTS:
  var current := characters.equipped(character_id, slot)
  var item := characters.item_id(current)
  var frame: Button = _slots[slot]
  frame.disabled = item.is_empty()
  frame.text = "%s\n%s" % [slot, "Empty" if item.is_empty() else EncounterRewards.ITEMS[item].name]
  frame.accessibility_name = frame.text.replace("\n", " · ")
  frame.tooltip_text = "" if item.is_empty() else "%s\n%s" % [
   EncounterRewards.item_label(item), EncounterRewards.bonuses(item),
  ]
  GameUI.tint_button(frame, Color("214b51"), Color("c99159") if not item.is_empty() else Color("769697"))
  for copy in characters.available_items(character_id, slot):
   if copy == current:
    continue
   var id := characters.item_id(copy)
   if not stock.has(id):
    stock[id] = {"copy": copy, "count": 0}
   stock[id].count += 1

 if stock.is_empty():
  _items.add_child(GameUI.label("No unequipped gear", 19))
 for id in stock:
  var entry: Dictionary = stock[id]
  var item: Dictionary = EncounterRewards.ITEMS[id]
  var button := _gear_button(62)
  var slot: String = item.slot
  var detail := "%s · %s" % [slot, EncounterRewards.bonuses(id)]
  button.text = "%s%s\n%s" % [
   EncounterRewards.item_label(id), " ×%d" % entry.count if entry.count > 1 else "", detail,
  ]
  button.alignment = HORIZONTAL_ALIGNMENT_LEFT
  GameUI.tint_button(button, Color("254b53"), Color("8cae65") if item.rarity == "Uncommon" else Color("508781"))
  button.pressed.connect(_change_equipment.bind(slot, entry.copy))
  _items.add_child(button)

func _gear_button(height: float) -> Button:
 var button := Button.new()
 button.custom_minimum_size.y = height
 button.clip_text = true
 button.add_theme_font_size_override("font_size", 15)
 for state in ["normal", "hover", "pressed", "focus"]:
  button.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", GameUI.CREAM)
 button.add_theme_color_override("font_disabled_color", Color("bfd2ce"))
 return button

func _change_equipment(slot: String, copy: int) -> void:
 if characters.equip(character_id, slot, copy) == OK:
  _refresh()
 else:
  save_failed.emit()
