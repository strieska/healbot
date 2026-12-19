class_name Companion
extends Resource

@export var id: String = ""
@export var companion_name: String = ""
@export_enum("Tank", "Damage") var role: String = "Damage"
@export_multiline var description: String = ""
@export var max_hp: float = 100.0
@export var damage_per_second: float = 3.0
@export var attack_type: Elements.AttackType = Elements.AttackType.PHYSICAL
@export var portrait: Texture2D
@export var attributes: CombatAttributes = CombatAttributes.new()

func attack_element() -> Elements.Affinity:
 return attributes.affinity if attack_type == Elements.AttackType.MAGIC else Elements.Affinity.NEUTRAL
