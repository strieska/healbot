class_name Combat
extends RefCounted

enum Outcome { ACTIVE, VICTORY, DEFEAT }
enum CastResult { STARTED, QUEUED, BUSY, NOT_ENOUGH_MANA, INACTIVE }

const HEALER_MAX_HP := 85.0
const HEALER_ATTRIBUTES: CombatAttributes = preload("res://companions/healer_attributes.tres")
const MAX_MANA := 100.0
const MANA_REGEN := 3.0
const CAST_QUEUE_WINDOW := 0.4
const CLOCK_EPSILON := 0.000000001
const SPELLS := [
 {"name": "Greater Heal", "time": 2.5, "heal": 65.0, "cost": 18.0, "group": false},
 {"name": "Quick Heal", "time": 1.0, "heal": 35.0, "cost": 25.0, "group": false},
 {"name": "Group Heal", "time": 2.0, "heal": 25.0, "cost": 30.0, "group": true},
]

class Combatant:
 var display_name: String
 var max_hp: float
 var hp: float
 var attributes: CombatAttributes
 var impact_until := 0.0
 var heal_until := 0.0

 func _init(character_name: String, health: float, base_attributes: CombatAttributes) -> void:
  display_name = character_name
  max_hp = health
  hp = health
  attributes = base_attributes.duplicate() as CombatAttributes

var party: Array[Combatant] = []
var boss_hp: float
var mana := MAX_MANA
var time := 0.0
var outcome := Outcome.ACTIVE
var casting_spell := -1
var target := -1
var cast_started_at := 0.0
var queued_spell := -1
var queued_target := -1

var _encounter: EncounterConfig
var _rng: RandomNumberGenerator
var _tanks: Array[int] = []
var _non_tanks: Array[int] = [0]
var _companions: Array[int] = []
var _everyone: Array[int] = [0]
var _party_damage := 0.0
var _next_autoattack: float
var _next_party_attack := 1.0
var _heal_at := INF
var _ability_ready_at: Array[float] = []
var _active_ability := -1
var _ability_hits_at := INF

func _init(encounter: EncounterConfig, companions: Array[Companion], rng: RandomNumberGenerator = null, healer_attributes: CombatAttributes = HEALER_ATTRIBUTES, healer_hp: float = HEALER_MAX_HP) -> void:
 _encounter = encounter
 _rng = rng if rng != null else RandomNumberGenerator.new()
 boss_hp = encounter.boss_health
 _next_autoattack = encounter.autoattack_interval
 for ability in encounter.abilities:
  _ability_ready_at.append(ability.first_use)
 party.append(Combatant.new("You · Healer", healer_hp, healer_attributes))
 for member in companions:
  var index := party.size()
  _companions.append(index)
  _everyone.append(index)
  if member.role == "Tank":
   _tanks.append(index)
  else:
   _non_tanks.append(index)
  var combatant := Combatant.new(member.companion_name + " · " + member.role, member.max_hp, member.attributes)
  var dps := combatant.attributes.boosted_output(member.damage_per_second)
  _party_damage += dps * Elements.multiplier(member.attack_element(), encounter.boss_affinity)
  party.append(combatant)

func heal_amount(spell_index: int) -> float:
 return party[0].attributes.boosted_output(SPELLS[spell_index].heal)

func try_cast(spell_index: int, party_index: int) -> CastResult:
 if outcome != Outcome.ACTIVE:
  return CastResult.INACTIVE
 var spell: Dictionary = SPELLS[spell_index]
 var cast_target := -1 if spell.group else party_index
 if casting_spell >= 0:
  var remaining := _heal_at - time
  if remaining > CAST_QUEUE_WINDOW + CLOCK_EPSILON:
   return CastResult.BUSY
  var mana_at_handoff := minf(MAX_MANA, mana + MANA_REGEN * remaining) - float(SPELLS[casting_spell].cost)
  if mana_at_handoff + CLOCK_EPSILON < spell.cost:
   return CastResult.NOT_ENOUGH_MANA
  queued_spell = spell_index
  queued_target = cast_target
  return CastResult.QUEUED
 if mana < spell.cost:
  return CastResult.NOT_ENOUGH_MANA
 _begin_cast(spell_index, cast_target)
 return CastResult.STARTED

func _begin_cast(spell_index: int, cast_target: int) -> void:
 casting_spell = spell_index
 target = cast_target
 cast_started_at = time
 _heal_at = time + SPELLS[spell_index].time

func advance(delta: float) -> void:
 var end := time + delta
 while outcome == Outcome.ACTIVE:
  var ready := _next_ability() if _active_ability == -1 else -1
  var ready_at := maxf(time, _ability_ready_at[ready]) if ready >= 0 else INF
  var next := minf(minf(_heal_at, _next_autoattack), minf(_ability_hits_at, minf(ready_at, _next_party_attack)))
  # Decimal frame durations can add up just short of an exact event timestamp.
  if next > end + CLOCK_EPSILON:
   _advance_clock(maxf(time, end))
   return
  _advance_clock(next)
  # Resolve ties in the same order as the original fight loop.
  if next == _heal_at:
   _complete_heal()
  elif next == _next_autoattack:
   _next_autoattack += _encounter.autoattack_interval
   _deal_damage(_encounter.autoattack_damage, _encounter.autoattack_target, _encounter.autoattack_element())
  elif next == _ability_hits_at:
   var ability := _encounter.abilities[_active_ability]
   _active_ability = -1
   _ability_hits_at = INF
   _deal_damage(ability.damage, ability.target, ability.attack_element())
  elif next == ready_at:
   var ability := _encounter.abilities[ready]
   _active_ability = ready
   _ability_ready_at[ready] = time + ability.interval
   _ability_hits_at = time + ability.cast_time
  else:
   _next_party_attack += 1.0
   boss_hp = maxf(0.0, boss_hp - _party_damage)
   if boss_hp == 0.0:
    outcome = Outcome.VICTORY

func _advance_clock(to: float) -> void:
 mana = minf(MAX_MANA, mana + MANA_REGEN * (to - time))
 time = to

func _next_ability() -> int:
 var next := -1
 for i in range(_ability_ready_at.size()):
  if next == -1 or _ability_ready_at[i] < _ability_ready_at[next]:
   next = i
 return next

func _complete_heal() -> void:
 var spell: Dictionary = SPELLS[casting_spell]
 var amount := heal_amount(casting_spell)
 mana = maxf(0.0, mana - spell.cost)
 if spell.group:
  for member in party:
   _heal_member(member, amount)
 else:
  _heal_member(party[target], amount)
 var next_spell := queued_spell
 var next_target := queued_target
 queued_spell = -1
 queued_target = -1
 if next_spell >= 0 and mana + CLOCK_EPSILON >= SPELLS[next_spell].cost:
  _begin_cast(next_spell, next_target)
 else:
  casting_spell = -1
  target = -1
  _heal_at = INF

func _heal_member(member: Combatant, amount: float) -> void:
 member.hp = minf(member.max_hp, member.hp + amount)
 member.heal_until = time + 0.45

func _deal_damage(amount: float, target_type: EncounterAbility.Target, element: Elements.Affinity) -> void:
 var victims: Array[int] = []
 match target_type:
  EncounterAbility.Target.TANK:
   victims = [_pick(_tanks if not _tanks.is_empty() else _companions)]
  EncounterAbility.Target.HEALER:
   victims = [0]
  EncounterAbility.Target.RANDOM_PARTY:
   victims = [_pick(_everyone)]
  EncounterAbility.Target.RANDOM_NON_TANK:
   victims = [_pick(_non_tanks)]
  EncounterAbility.Target.PARTY:
   victims = _everyone
 for index in victims:
  var member := party[index]
  var adjusted := amount * Elements.multiplier(element, member.attributes.affinity)
  var damage := member.attributes.incoming_damage(adjusted, element != Elements.Affinity.NEUTRAL)
  member.hp = maxf(0.0, member.hp - damage)
  member.impact_until = time + 0.55
  if member.hp == 0.0:
   outcome = Outcome.DEFEAT

func _pick(candidates: Array[int]) -> int:
 return candidates[_rng.randi_range(0, candidates.size() - 1)]
