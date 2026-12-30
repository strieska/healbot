class_name EncounterRewards
extends RefCounted

const SLOTS := ["Weapon", "Helmet", "Chest", "Offhand", "Boots"]
const RARITY_COLORS := {
 "Common": Color.WHITE,
 "Uncommon": Color("b8df8a"),
 "Rare": Color("80bcff"),
 "Epic": Color("d2a4ff"),
 "Legendary": Color("ffae67"),
}
const ITEMS := {
 "apprentice_staff": {"name": "Apprentice Staff", "slot": "Weapon", "rarity": "Common", "power": 16},
 "runed_staff": {"name": "Runed Staff", "slot": "Weapon", "rarity": "Uncommon", "power": 26},
 "linen_mantle": {"name": "Linen Mantle", "slot": "Chest", "rarity": "Common", "resistance": 20, "hp": 8},
 "warded_mantle": {"name": "Warded Mantle", "slot": "Chest", "rarity": "Uncommon", "resistance": 30, "hp": 14},
 "scout_cap": {"name": "Scout Cap", "slot": "Helmet", "rarity": "Common", "armor": 5, "resistance": 6, "power": 3},
 "sentinel_cap": {"name": "Sentinel Cap", "slot": "Helmet", "rarity": "Uncommon", "armor": 8, "resistance": 10, "power": 5},
 "traveler_boots": {"name": "Traveler Boots", "slot": "Boots", "rarity": "Common", "hp": 6, "resistance": 6},
 "vanguard_boots": {"name": "Vanguard Boots", "slot": "Boots", "rarity": "Uncommon", "hp": 12, "armor": 10},
 "steel_shield": {"name": "Steel Shield", "slot": "Offhand", "rarity": "Uncommon", "armor": 38},
 "trail_boots": {"name": "Trail Boots", "slot": "Boots", "rarity": "Common", "hp": 8},
 "iron_sword": {"name": "Iron Sword", "slot": "Weapon", "rarity": "Common", "power": 16},
 "iron_helm": {"name": "Iron Helm", "slot": "Helmet", "rarity": "Common", "hp": 6, "armor": 5},
 "riveted_chest": {"name": "Riveted Chestpiece", "slot": "Chest", "rarity": "Common", "armor": 20, "hp": 10},
 "oak_shield": {"name": "Oak Shield", "slot": "Offhand", "rarity": "Common", "armor": 24},
 "amber_focus": {"name": "Amber Focus", "slot": "Offhand", "rarity": "Common", "resistance": 14, "power": 8},
 "reef_boots": {"name": "Reefwalker Boots", "slot": "Boots", "rarity": "Uncommon", "hp": 16, "resistance": 12},
 "silver_sword": {"name": "Silversteel Sword", "slot": "Weapon", "rarity": "Uncommon", "power": 26, "dps": 1.0},
 "guardian_helm": {"name": "Guardian Helm", "slot": "Helmet", "rarity": "Uncommon", "hp": 16, "resistance": 10},
 "warden_chest": {"name": "Warden Chestpiece", "slot": "Chest", "rarity": "Uncommon", "armor": 30, "hp": 16},
 "ward_shield": {"name": "Ward Shield", "slot": "Offhand", "rarity": "Uncommon", "armor": 34, "resistance": 12},
}

static func item_name(id: String) -> String:
 return ITEMS[id].name

static func item_color(id: String) -> Color:
 return RARITY_COLORS.get(ITEMS[id].rarity, Color.WHITE)

static func bonuses(id: String) -> String:
 var item: Dictionary = ITEMS[id]
 var parts := PackedStringArray()
 var labels := {"hp": "HP", "power": "Power", "armor": "Armor", "resistance": "Resistance", "dps": "DPS"}
 for stat in labels:
  if item.has(stat):
   parts.append("+%s %s" % [item[stat], labels[stat]])
 return ", ".join(parts)
