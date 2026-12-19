class_name EncounterAbility
extends Resource

enum Target { TANK, HEALER, RANDOM_PARTY, RANDOM_NON_TANK, PARTY }

@export var ability_name: String = "Ability"
@export var damage: float = 20.0
@export var damage_type: Elements.AttackType = Elements.AttackType.MAGIC
@export var spell_element: Elements.Affinity = Elements.Affinity.NEUTRAL
@export var target: Target = Target.TANK
@export var first_use: float = 5.0
@export var interval: float = 10.0
@export var cast_time: float = 2.0

func attack_element() -> Elements.Affinity:
 return spell_element if damage_type == Elements.AttackType.MAGIC else Elements.Affinity.NEUTRAL
