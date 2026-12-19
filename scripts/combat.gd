class_name Combat
extends RefCounted

enum Outcome { ACTIVE, VICTORY, DEFEAT }

const HEALER_MAX_HP := 85.0
const MAX_MANA := 100.0
const MANA_REGEN := 3.0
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
 var impact_until := 0.0
 var heal_until := 0.0

 func _init(character_name: String, health: float) -> void:
  display_name = character_name
  max_hp = health
  hp = health

var party: Array[Combatant] = []
var boss_hp: float
var mana := MAX_MANA
var time := 0.0
var outcome := Outcome.ACTIVE
var casting_spell := -1
var target := -1
var cast_started_at := 0.0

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

func _init(encounter: EncounterConfig, companions: Array[Companion], rng: RandomNumberGenerator = null) -> void:
 _encounter = encounter
 _rng = rng if rng != null else RandomNumberGenerator.new()
 boss_hp = encounter.boss_health
 _next_autoattack = encounter.autoattack_interval
 for ability in encounter.abilities:
  _ability_ready_at.append(ability.first_use)
 party.append(Combatant.new("You · Healer", HEALER_MAX_HP))
 for member in companions:
  var index := party.size()
  _companions.append(index)
  _everyone.append(index)
  if member.role == "Tank":
   _tanks.append(index)
  else:
   _non_tanks.append(index)
  _party_damage += member.damage_per_second
  party.append(Combatant.new(member.companion_name + " · " + member.role, member.max_hp))

func try_cast(spell_index: int, party_index: int) -> bool:
 if outcome != Outcome.ACTIVE:
  return false
 var spell: Dictionary = SPELLS[spell_index]
 var cast_target := -1 if spell.group else party_index
 if casting_spell == spell_index and target == cast_target:
  return true
 if mana < spell.cost:
  return false
 casting_spell = spell_index
 target = cast_target
 cast_started_at = time
 _heal_at = time + spell.time
 return true

func cancel_cast() -> void:
 casting_spell = -1
 target = -1
 _heal_at = INF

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
   _deal_damage(_encounter.autoattack_damage, _encounter.autoattack_target)
  elif next == _ability_hits_at:
   var ability := _encounter.abilities[_active_ability]
   _active_ability = -1
   _ability_hits_at = INF
   _deal_damage(ability.damage, ability.target)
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
 mana -= spell.cost
 if spell.group:
  for member in party:
   _heal_member(member, spell.heal)
 else:
  _heal_member(party[target], spell.heal)
 cancel_cast()

func _heal_member(member: Combatant, amount: float) -> void:
 member.hp = minf(member.max_hp, member.hp + amount)
 member.heal_until = time + 0.45

func _deal_damage(amount: float, target_type: EncounterAbility.Target) -> void:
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
  member.hp = maxf(0.0, member.hp - amount)
  member.impact_until = time + 0.55
  if member.hp == 0.0:
   outcome = Outcome.DEFEAT

func _pick(candidates: Array[int]) -> int:
 return candidates[_rng.randi_range(0, candidates.size() - 1)]
