class_name HealerClass
extends Resource

class Loadout:
	var spells: Array[HealerSpell] = []
	var healing_bonuses: Dictionary[String, float] = {}

	func healing_multiplier(spell: HealerSpell) -> float:
		return 1.0 + healing_bonuses.get(spell.id, 0.0) / 100.0

@export var id: String = ""
@export var display_name: String = ""
## Optional spells granted outside the talent tree, in combat slot order.
@export var spells: Array[HealerSpell] = []
## Talent choices in ascending level order. Several choices may share a level.
@export var talents: Array[HealerTalent] = []

func loadout_at_level(level: int) -> Loadout:
	return loadout_for_talents(talent_ids_at_level(level))

func talent_ids_at_level(level: int) -> Array[String]:
	var ids: Array[String] = []
	for talent in talents:
		if talent.unlock_level > level or ids.size() >= level:
			break
		ids.append(talent.id)
	return ids

func spell_catalog() -> Array[HealerSpell]:
	var catalog: Array[HealerSpell] = []
	catalog.assign(spells)
	for talent in talents:
		if talent.kind == HealerTalent.Kind.UNLOCK_SPELL:
			catalog.append(talent.spell)
	return catalog

func find_talent(talent_id: String) -> HealerTalent:
	for talent in talents:
		if talent.id == talent_id:
			return talent
	return null

func loadout_for_talents(learned: Array[String]) -> Loadout:
	var loadout := Loadout.new()
	loadout.spells.assign(spells)
	for talent in talents:
		if not talent.id in learned:
			continue
		if talent.kind == HealerTalent.Kind.UNLOCK_SPELL:
			loadout.spells.append(talent.spell)
		else:
			var spell_id := talent.spell.id
			loadout.healing_bonuses[spell_id] = loadout.healing_bonuses.get(spell_id, 0.0) + talent.healing_bonus_percent
	loadout.spells.make_read_only()
	return loadout

func talent_reason(talent: HealerTalent, level: int, learned: Array[String]) -> String:
	if talent.id in learned:
		return "Learned"
	if level < talent.unlock_level:
		return "Requires level %d" % talent.unlock_level
	if talent.kind == HealerTalent.Kind.IMPROVE_HEALING and not _knows_spell(talent.spell.id, learned):
		return "Learn %s first" % talent.spell.display_name
	if learned.size() >= level:
		return "No talent points"
	return ""

func _knows_spell(id: String, learned: Array[String]) -> bool:
	for spell in spells:
		if spell.id == id:
			return true
	for talent in talents:
		if talent.kind == HealerTalent.Kind.UNLOCK_SPELL and talent.spell.id == id and talent.id in learned:
			return true
	return false

func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.strip_edges().is_empty() or display_name.strip_edges().is_empty():
		errors.append("Give the healer class an ID and a display name.")
	var has_level_one_spell := not spells.is_empty()
	var known := {}
	for spell in spells:
		_check_new_spell(spell, known, errors)
	var previous_level := 1
	var talent_ids := {}
	for talent in talents:
		if talent == null:
			errors.append("A talent slot is empty.")
			continue
		if talent.display_name.strip_edges().is_empty():
			errors.append("Give every talent a name.")
		if talent.id.strip_edges().is_empty() or talent_ids.has(talent.id):
			errors.append("%s: give this talent a unique ID." % talent.display_name)
		talent_ids[talent.id] = true
		if talent.unlock_level < previous_level or talent.unlock_level > CharacterProgress.LEVEL_XP.size():
			errors.append("%s: assign a level in ascending order, starting at level 1." % talent.display_name)
		previous_level = talent.unlock_level
		match talent.kind:
			HealerTalent.Kind.UNLOCK_SPELL:
				_check_new_spell(talent.spell, known, errors)
				if talent.spell != null and talent.unlock_level == 1:
					has_level_one_spell = true
			HealerTalent.Kind.IMPROVE_HEALING:
				if talent.spell == null or not known.has(talent.spell.id):
					errors.append("%s: choose an already unlocked spell." % talent.display_name)
				if not is_finite(talent.healing_bonus_percent) or talent.healing_bonus_percent <= 0.0:
					errors.append("%s: choose a positive healing bonus." % talent.display_name)
			_:
				errors.append("%s: choose a valid talent type." % talent.display_name)
	if not has_level_one_spell:
		errors.append("Provide a starting spell or a spell that can be learned at level 1.")
	return errors

func _check_new_spell(spell: HealerSpell, known: Dictionary, errors: PackedStringArray) -> void:
	if spell == null:
		errors.append("A starting spell or spell unlock is empty.")
		return
	if known.has(spell.id):
		errors.append("Duplicate spell ID: " + spell.id)
	known[spell.id] = true
	for issue in spell.validate():
		errors.append("%s: %s" % [spell.display_name, issue])
