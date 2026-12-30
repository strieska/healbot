class_name Combat
extends RefCounted

enum Outcome { ACTIVE, VICTORY, DEFEAT }
enum CastResult { STARTED, QUEUED, BUSY, NOT_ENOUGH_MANA, INACTIVE, INVALID_TARGET, INVALID_SPELL }

const HEALER_MAX_HP := 85.0
const HEALER_ATTRIBUTES: CombatAttributes = preload("res://companions/healer_attributes.tres")
const DEFAULT_HEALER_CLASS: HealerClass = preload("res://healers/default_healer.tres")
const DEFAULT_HEALER_ROLE := Companion.Role.RANGED
const MAX_MANA := 90.0
const MANA_REGEN := 0.5
const CAST_QUEUE_WINDOW := 0.4
const CRITICAL_BONUS := 0.5
const CLOCK_EPSILON := 0.000000001
const HEALTH_EPSILON := 0.000000001

class Combatant:
	var display_name: String
	var role: Companion.Role
	var max_hp: float
	var hp: float
	var attributes: CombatAttributes
	var impact_until := 0.0
	var heal_until := 0.0
	var died_at := INF
	var damage_done := 0.0
	var damage_taken := 0.0
	var damage_prevented_by_armor := 0.0
	var damage_prevented_by_resistance := 0.0

	func _init(character_name: String, health: float, base_attributes: CombatAttributes, combat_role: Companion.Role) -> void:
		display_name = character_name
		role = combat_role
		max_hp = health
		hp = health
		attributes = base_attributes.duplicate() as CombatAttributes

	func is_alive() -> bool:
		return hp > 0.0

var party: Array[Combatant] = []
var spells: Array[HealerSpell] = []
var boss_hp: float
var mana := MAX_MANA
var time := 0.0
var effective_healing := 0.0
var overhealing := 0.0
var outcome := Outcome.ACTIVE
var casting_spell := -1
var target := -1
var cast_started_at := 0.0
var queued_spell := -1
var queued_target := -1

var _encounter: EncounterConfig
var _boss_defenses := CombatAttributes.new()
var _healer_loadout: HealerClass.Loadout
var _rng: RandomNumberGenerator
var _tanks: Array[int] = []
var _non_tanks: Array[int] = []
var _companions: Array[int] = []
var _everyone: Array[int] = []
var _attacks: Array[Dictionary] = []
var _next_autoattack: float
var _cast_finishes_at := INF
var _ability_ready_at: Array[float] = []
var _active_ability := -1
var _ability_hits_at := INF

func _init(encounter: EncounterConfig, companions: Array[Companion], rng: RandomNumberGenerator = null, healer_attributes: CombatAttributes = HEALER_ATTRIBUTES, healer_hp: float = HEALER_MAX_HP, healer_role: Companion.Role = DEFAULT_HEALER_ROLE, healer_loadout: HealerClass.Loadout = null) -> void:
	_encounter = encounter
	_rng = rng if rng != null else RandomNumberGenerator.new()
	_healer_loadout = healer_loadout if healer_loadout != null else DEFAULT_HEALER_CLASS.loadout_for_talents([])
	spells = _healer_loadout.spells
	boss_hp = encounter.boss_health
	_boss_defenses.armor = encounter.boss_armor
	_boss_defenses.resistance = encounter.boss_resistance
	_next_autoattack = encounter.autoattack_interval
	for ability in encounter.abilities:
		_ability_ready_at.append(ability.first_use)
	_register_combatant(Combatant.new("You", healer_hp, healer_attributes, healer_role))
	for member in companions:
		_companions.append(party.size())
		var combatant := Combatant.new(member.companion_name, member.max_hp, member.attributes, member.role)
		var damage := combatant.attributes.boosted_output(member.attack_damage)
		var crit := Elements.critical_chance(member.critical_chance, combatant.attributes.affinity, encounter.boss_affinity)
		_attacks.append({"next": member.attack_interval, "interval": member.attack_interval, "damage": damage, "critical_chance": crit})
		_register_combatant(combatant)

func _register_combatant(member: Combatant) -> void:
	var index := party.size()
	_everyone.append(index)
	if member.role == Companion.Role.TANK:
		_tanks.append(index)
	else:
		_non_tanks.append(index)
	party.append(member)

func spell_description(spell_index: int) -> String:
	var spell := spells[spell_index]
	return spell.effect.describe(_spell_healing_multiplier(spell), not spell.requires_target())

func _spell_healing_multiplier(spell: HealerSpell) -> float:
	return party[0].attributes.boosted_output(1.0) * _healer_loadout.healing_multiplier(spell)

func total_healing() -> float:
	return effective_healing + overhealing

func healing_per_second() -> float:
	return effective_healing / time if time > 0.0 else 0.0

func can_cast() -> bool:
	return outcome == Outcome.ACTIVE and party[0].is_alive()

func is_living_target(party_index: int) -> bool:
	return party_index >= 0 and party_index < party.size() and party[party_index].is_alive()

func can_target_spell(spell_index: int, party_index: int) -> bool:
	if spell_index < 0 or spell_index >= spells.size():
		return false
	return is_living_target(party_index) or (party_index == -1 and not spells[spell_index].requires_target())

func try_cast(spell_index: int, party_index: int) -> CastResult:
	if not can_cast():
		return CastResult.INACTIVE
	if spell_index < 0 or spell_index >= spells.size():
		return CastResult.INVALID_SPELL
	if not can_target_spell(spell_index, party_index):
		return CastResult.INVALID_TARGET
	var spell := spells[spell_index]
	var cast_target := party_index if spell.requires_target() else -1
	if casting_spell >= 0:
		var remaining := _cast_finishes_at - time
		if remaining > CAST_QUEUE_WINDOW + CLOCK_EPSILON:
			return CastResult.BUSY
		var mana_at_handoff := minf(MAX_MANA, mana + MANA_REGEN * remaining) - spells[casting_spell].mana_cost
		if mana_at_handoff + CLOCK_EPSILON < spell.mana_cost:
			return CastResult.NOT_ENOUGH_MANA
		queued_spell = spell_index
		queued_target = cast_target
		return CastResult.QUEUED
	if mana < spell.mana_cost:
		return CastResult.NOT_ENOUGH_MANA
	_begin_cast(spell_index, cast_target)
	return CastResult.STARTED

func _begin_cast(spell_index: int, cast_target: int) -> void:
	casting_spell = spell_index
	target = cast_target
	cast_started_at = time
	_cast_finishes_at = time + spells[spell_index].cast_time

func advance(delta: float) -> void:
	var end := time + delta
	while outcome == Outcome.ACTIVE:
		var ready := _next_ability() if _active_ability == -1 else -1
		var ready_at := maxf(time, _ability_ready_at[ready]) if ready >= 0 else INF
		var attack_index := _next_companion_attack()
		var attack_at: float = _attacks[attack_index].next if attack_index >= 0 else INF
		var next := minf(minf(_cast_finishes_at, _next_autoattack), minf(_ability_hits_at, minf(ready_at, attack_at)))
		# Decimal frame durations can add up just short of an exact event timestamp.
		if next > end + CLOCK_EPSILON:
			_advance_clock(maxf(time, end))
			return
		_advance_clock(next)
		# Apply event priority even when decimal timers disagree by a rounding error.
		if _cast_finishes_at <= next + CLOCK_EPSILON:
			_complete_cast()
		elif _next_autoattack <= next + CLOCK_EPSILON:
			_next_autoattack += _encounter.autoattack_interval
			_deal_damage(_encounter.autoattack_damage, _encounter.autoattack_target, _encounter.boss_affinity, _encounter.autoattack_target_roles, true)
		elif _ability_hits_at <= next + CLOCK_EPSILON:
			var ability := _encounter.abilities[_active_ability]
			_active_ability = -1
			_ability_hits_at = INF
			_deal_damage(ability.damage, ability.target, ability.damage_affinity, ability.target_roles)
		elif ready_at <= next + CLOCK_EPSILON:
			var ability := _encounter.abilities[ready]
			_active_ability = ready
			_ability_ready_at[ready] = time + ability.interval
			_ability_hits_at = time + ability.cast_time
		else:
			var attack: Dictionary = _attacks[attack_index]
			attack.next += attack.interval
			var attacker := party[_companions[attack_index]]
			var bonus := _roll_critical_bonus(attack.damage, attack.critical_chance)
			var damage := _boss_defenses.incoming_damage(attack.damage, Elements.Affinity.PHYSICAL)
			damage += _boss_defenses.incoming_damage(bonus, attacker.attributes.affinity)
			var before := boss_hp
			boss_hp = _hp_after_damage(boss_hp, damage)
			attacker.damage_done += before - boss_hp
			if boss_hp == 0.0:
				outcome = Outcome.VICTORY

func _next_companion_attack() -> int:
	var next := -1
	for i in range(_attacks.size()):
		if not party[_companions[i]].is_alive():
			continue
		if next == -1 or _attacks[i].next < _attacks[next].next:
			next = i
	return next

func _advance_clock(to: float) -> void:
	if party[0].is_alive():
		mana = minf(MAX_MANA, mana + MANA_REGEN * (to - time))
	time = to

func _next_ability() -> int:
	var next := -1
	for i in range(_ability_ready_at.size()):
		if next == -1 or _ability_ready_at[i] < _ability_ready_at[next]:
			next = i
	return next

func _complete_cast() -> void:
	var spell := spells[casting_spell]
	mana = maxf(0.0, mana - spell.mana_cost)
	var cast := SpellEffect.Cast.new(target, _living_members(_everyone), _spell_healing_multiplier(spell), _heal_target)
	spell.effect.apply(cast)
	_finish_cast()

func _finish_cast() -> void:
	var next_spell := queued_spell
	var next_target := queued_target
	queued_spell = -1
	queued_target = -1
	if can_cast() and can_target_spell(next_spell, next_target) and mana + CLOCK_EPSILON >= spells[next_spell].mana_cost:
		_begin_cast(next_spell, next_target)
	else:
		casting_spell = -1
		target = -1
		_cast_finishes_at = INF

func _heal_target(party_index: int, amount: float) -> void:
	if not is_living_target(party_index):
		return
	var member := party[party_index]
	var before := member.hp
	member.hp = minf(member.max_hp, member.hp + amount)
	member.heal_until = time + 0.45
	var restored := member.hp - before
	effective_healing += restored
	overhealing += maxf(0.0, amount - restored)

func _roll_critical_bonus(amount: float, critical_chance: float) -> float:
	if amount > 0.0 and (critical_chance >= 100.0 or (critical_chance > 0.0 and _rng.randf() * 100.0 < critical_chance)):
		return amount * CRITICAL_BONUS
	return 0.0

func _deal_damage(amount: float, target_type: EncounterAbility.Target, affinity: Elements.Affinity, target_roles: int, is_autoattack := false) -> void:
	var victims: Array[int] = []
	match target_type:
		EncounterAbility.Target.TANK:
			var tanks := _living_members(_tanks)
			if not tanks.is_empty():
				victims = _pick_one(tanks)
			else:
				var companions := _living_members(_companions)
				victims = _pick_one(companions) if not companions.is_empty() else _living_members([0])
		EncounterAbility.Target.HEALER:
			victims = _living_members([0])
		EncounterAbility.Target.RANDOM_PARTY:
			victims = _pick_one(_living_members(_everyone))
		EncounterAbility.Target.RANDOM_NON_TANK:
			victims = _pick_one(_living_members(_non_tanks))
		EncounterAbility.Target.PARTY:
			victims = _living_members(_everyone)
		EncounterAbility.Target.RANDOM_MELEE:
			victims = _pick_one(_living_members(_everyone, EncounterAbility.RoleMask.MELEE))
		EncounterAbility.Target.RANDOM_RANGED:
			victims = _pick_one(_living_members(_everyone, EncounterAbility.RoleMask.RANGED))
		EncounterAbility.Target.RANDOM_SELECTED_ROLES:
			victims = _pick_one(_living_members(_everyone, target_roles))
		EncounterAbility.Target.ALL_SELECTED_ROLES:
			victims = _living_members(_everyone, target_roles)
	var base_affinity := Elements.Affinity.PHYSICAL if is_autoattack else affinity
	var member_died := false
	for index in victims:
		var member := party[index]
		var crit := Elements.critical_chance(0.0, affinity, member.attributes.affinity)
		var bonus := _roll_critical_bonus(amount, crit)
		var damage := _mitigate_hit_part(member, amount, base_affinity)
		damage += _mitigate_hit_part(member, bonus, affinity)
		var before := member.hp
		member.hp = _hp_after_damage(member.hp, damage)
		member.damage_taken += before - member.hp
		member.impact_until = time + 0.55
		if not member.is_alive():
			member.died_at = time
			member_died = true
	if member_died:
		_resolve_deaths()

func _mitigate_hit_part(member: Combatant, amount: float, affinity: Elements.Affinity) -> float:
	var damage := member.attributes.incoming_damage(amount, affinity)
	if affinity == Elements.Affinity.PHYSICAL:
		member.damage_prevented_by_armor += amount - damage
	else:
		member.damage_prevented_by_resistance += amount - damage
	return damage

func _resolve_deaths() -> void:
	if _living_members(_everyone).is_empty():
		outcome = Outcome.DEFEAT
	if not can_cast() or (queued_spell >= 0 and not can_target_spell(queued_spell, queued_target)):
		queued_spell = -1
		queued_target = -1
	if not can_cast() or (casting_spell >= 0 and not can_target_spell(casting_spell, target)):
		_finish_cast()

func _living_members(candidates: Array[int], roles: int = EncounterAbility.ANY_ROLE) -> Array[int]:
	var living: Array[int] = []
	for index in candidates:
		var member := party[index]
		if member.is_alive() and (roles & (1 << member.role)) != 0:
			living.append(index)
	return living

func _pick_one(candidates: Array[int]) -> Array[int]:
	if candidates.is_empty():
		return []
	return [candidates[_rng.randi_range(0, candidates.size() - 1)]]

func _hp_after_damage(hp: float, damage: float) -> float:
	var remaining := hp - damage
	return 0.0 if damage > 0.0 and remaining <= HEALTH_EPSILON else remaining
