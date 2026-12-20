class_name EncounterConfig
extends Resource

@export var boss_name: String = "Boss"
@export var boss_health: float = 240.0
@export var boss_affinity: Elements.Affinity = Elements.Affinity.NEUTRAL
@export_group("Autoattack")
@export var autoattack_damage: float = 15.0
@export var autoattack_type: Elements.AttackType = Elements.AttackType.PHYSICAL
@export var autoattack_interval: float = 3.0
@export var autoattack_target: EncounterAbility.Target = EncounterAbility.Target.TANK
@export_group("Abilities")
@export var abilities: Array[EncounterAbility] = []
@export_group("Rewards")
@export var victory_xp: int = 20
## Each item rolls independently. Values range from 0.0 (never) to 1.0 (always).
@export var loot: Dictionary = {}

func reward_xp(won: bool) -> int:
 return victory_xp if won else roundi(victory_xp * 0.1)

func roll_loot(rng: RandomNumberGenerator) -> Array[String]:
 var drops: Array[String] = []
 for id in loot:
  if rng.randf() < loot[id]:
   drops.append(id)
 return drops

func autoattack_element() -> Elements.Affinity:
 return boss_affinity if autoattack_type == Elements.AttackType.MAGIC else Elements.Affinity.NEUTRAL

func validate() -> PackedStringArray:
 var errors := PackedStringArray()
 if victory_xp < 0:
  errors.append("Victory XP cannot be negative.")
 for id in loot:
  if not id is String or not EncounterRewards.ITEMS.has(id):
   errors.append("Unknown loot item: %s." % str(id))
  var chance: Variant = loot[id]
  if not (chance is float or chance is int):
   errors.append("Loot chance for %s must be a number from 0 to 1." % str(id))
  elif not is_finite(float(chance)) or chance < 0 or chance > 1:
   errors.append("Loot chance for %s must be from 0 to 1." % str(id))
 if not is_finite(boss_health) or boss_health <= 0: errors.append("Boss health must be positive.")
 if not Elements.is_affinity(boss_affinity): errors.append("Boss affinity is invalid.")
 if not is_finite(autoattack_damage) or autoattack_damage < 0: errors.append("Autoattack damage cannot be negative.")
 if autoattack_type not in Elements.AttackType.values():
  errors.append("Autoattack type is invalid.")
 if autoattack_type == Elements.AttackType.MAGIC and not Elements.is_magic_element(boss_affinity):
  errors.append("A magical autoattack requires an elemental boss affinity.")
 if not is_finite(autoattack_interval) or autoattack_interval <= 0: errors.append("Autoattack interval must be positive.")
 if autoattack_target < 0 or autoattack_target > EncounterAbility.Target.PARTY: errors.append("Autoattack target is invalid.")
 for ability in abilities:
  if ability == null:
   errors.append("Ability cannot be empty.")
   continue
  if ability.ability_name.strip_edges().is_empty(): errors.append("Ability name cannot be empty.")
  if not is_finite(ability.damage) or ability.damage < 0: errors.append(ability.ability_name + ": damage cannot be negative.")
  if ability.damage_type not in Elements.AttackType.values():
   errors.append(ability.ability_name + ": damage type is invalid.")
  if ability.damage_type == Elements.AttackType.MAGIC and not Elements.is_magic_element(ability.spell_element):
   errors.append(ability.ability_name + ": select an element for magic damage.")
  if not is_finite(ability.first_use) or ability.first_use < 0: errors.append(ability.ability_name + ": first use cannot be negative.")
  if not is_finite(ability.interval) or ability.interval <= 0: errors.append(ability.ability_name + ": interval must be positive.")
  if not is_finite(ability.cast_time) or ability.cast_time < 0: errors.append(ability.ability_name + ": cast time cannot be negative.")
  if ability.target < 0 or ability.target > EncounterAbility.Target.PARTY: errors.append(ability.ability_name + ": target is invalid.")
 return errors
