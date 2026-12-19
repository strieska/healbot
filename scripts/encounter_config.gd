class_name EncounterConfig
extends Resource

@export var encounter_name: String = "Encounter"
@export var boss_name: String = "Boss"
@export var boss_health: float = 240.0
@export var party_damage_per_second: float = 9.0
@export_group("Autoattack")
@export var autoattack_damage: float = 15.0
@export var autoattack_interval: float = 3.0
@export var autoattack_target: EncounterAbility.Target = EncounterAbility.Target.TANK
@export_group("Abilities")
@export var abilities: Array[EncounterAbility] = []

func validate() -> PackedStringArray:
 var errors := PackedStringArray()
 if boss_health <= 0: errors.append("Boss health must be positive.")
 if party_damage_per_second <= 0: errors.append("Party damage per second must be positive.")
 if autoattack_damage < 0: errors.append("Autoattack damage cannot be negative.")
 if autoattack_interval <= 0: errors.append("Autoattack interval must be positive.")
 if autoattack_target < 0 or autoattack_target > EncounterAbility.Target.PARTY: errors.append("Autoattack target is invalid.")
 for ability in abilities:
  if ability == null:
   errors.append("Ability cannot be empty.")
   continue
  if ability.ability_name.strip_edges().is_empty(): errors.append("Ability name cannot be empty.")
  if ability.damage < 0: errors.append(ability.ability_name + ": damage cannot be negative.")
  if ability.first_use < 0: errors.append(ability.ability_name + ": first use cannot be negative.")
  if ability.interval <= 0: errors.append(ability.ability_name + ": interval must be positive.")
  if ability.cast_time < 0: errors.append(ability.ability_name + ": cast time cannot be negative.")
  if ability.target < 0 or ability.target > EncounterAbility.Target.PARTY: errors.append(ability.ability_name + ": target is invalid.")
 return errors
