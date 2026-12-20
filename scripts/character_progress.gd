class_name CharacterProgress
extends RefCounted

const HEALER := "@healer"
const LEVEL_XP := [0, 30, 75, 135, 215, 315, 440, 590, 765, 965]
const EMPTY_SLOT := -1

var _path: String
var _xp: Dictionary = {}
# Copies have stable IDs based on their position in this append-only inventory.
var _items: Array[String] = []
var _loadouts: Dictionary = {}

func _init(path := "user://characters.cfg") -> void:
 _path = path
 var save := ConfigFile.new()
 if save.load(_path) != OK:
  return
 _xp = save.get_value("characters", "xp", {})
 _items.assign(save.get_value("equipment", "items", []))
 _loadouts = save.get_value("equipment", "loadouts", {})

func experience(id: String) -> int:
 return int(_xp.get(id, 0))

func level(id: String) -> int:
 return LEVEL_XP.bsearch(experience(id), false)

func level_label(id: String) -> String:
 var current := level(id)
 if current == LEVEL_XP.size():
  return "Level %d · Max" % current
 return "Level %d · %d / %d XP" % [
  current, experience(id) - LEVEL_XP[current - 1], LEVEL_XP[current] - LEVEL_XP[current - 1],
 ]

func record_fight(companions: Array[String], xp_award: int, drops: Array[String]) -> Error:
 var updated := _xp.duplicate()
 var participants := companions.duplicate()
 participants.append(HEALER)
 for id in participants:
  updated[id] = mini(experience(id) + xp_award, LEVEL_XP.back())
 var inventory := _items.duplicate()
 inventory.append_array(drops)
 var result := _save(updated, inventory, _loadouts)
 if result == OK:
  _xp = updated
  _items = inventory
 return result

func equipped(id: String, slot: String) -> int:
 return int(_loadouts.get(id, {}).get(slot, EMPTY_SLOT))

func item_id(copy: int) -> String:
 return _items[copy] if copy >= 0 and copy < _items.size() else ""

func available_items(id: String, slot: String) -> Array[int]:
 var available: Array[int] = []
 var assigned := _assigned_copies()
 var current := equipped(id, slot)
 for copy in range(_items.size()):
  var item: Dictionary = EncounterRewards.ITEMS.get(_items[copy], {})
  if item.get("slot") == slot and (copy == current or not assigned.has(copy)):
   available.append(copy)
 return available

func equip(id: String, slot: String, copy: int) -> Error:
 if slot not in EncounterRewards.SLOTS:
  return ERR_INVALID_PARAMETER
 if copy != EMPTY_SLOT and copy not in available_items(id, slot):
  return ERR_INVALID_PARAMETER
 var updated := _loadouts.duplicate(true)
 var loadout: Dictionary = updated.get(id, {})
 if copy == EMPTY_SLOT:
  loadout.erase(slot)
 else:
  loadout[slot] = copy
 updated[id] = loadout
 var result := _save(_xp, _items, updated)
 if result == OK:
  _loadouts = updated
 return result

func _assigned_copies() -> Dictionary:
 var assigned := {}
 for loadout in _loadouts.values():
  for copy in loadout.values():
   assigned[copy] = true
 return assigned

func combat_stats(id: String, base_hp: float, base_dps: float, base: CombatAttributes) -> Dictionary:
 var points := level(id) - 1
 var hp := base_hp + points
 var dps := base_dps
 var attributes := base.duplicate() as CombatAttributes
 attributes.power += points * 0.5
 for slot in EncounterRewards.SLOTS:
  var item: Dictionary = EncounterRewards.ITEMS.get(item_id(equipped(id, slot)), {})
  hp += item.get("hp", 0)
  dps += item.get("dps", 0)
  attributes.power += item.get("power", 0)
  attributes.armor += item.get("armor", 0)
  attributes.resistance += item.get("resistance", 0)
 return {"hp": hp, "dps": dps, "attributes": attributes}

func _save(xp: Dictionary, items: Array[String], loadouts: Dictionary) -> Error:
 var save := ConfigFile.new()
 save.set_value("characters", "xp", xp)
 save.set_value("equipment", "items", items)
 save.set_value("equipment", "loadouts", loadouts)
 var temporary := "%s.%d.tmp" % [_path, OS.get_process_id()]
 var result := save.save(temporary)
 if result == OK:
  result = DirAccess.rename_absolute(temporary, _path)
 if result != OK:
  DirAccess.remove_absolute(temporary)
 return result
