class_name CombatAttributes
extends Resource

@export var armor: float = 0.0
@export var resistance: float = 0.0
@export var power: float = 0.0
@export var affinity: Elements.Affinity = Elements.Affinity.NEUTRAL

func incoming_damage(base: float, is_spell: bool) -> float:
 var damage := base * _damage_multiplier(armor)
 return damage * _damage_multiplier(resistance) if is_spell else damage

func boosted_output(base: float) -> float:
 return base * (1.0 + power / 100.0)

func validate() -> PackedStringArray:
 var errors := PackedStringArray()
 if not is_finite(armor) or armor < 0:
  errors.append("Armor must be finite and nonnegative.")
 if not is_finite(resistance) or resistance < 0:
  errors.append("Resistance must be finite and nonnegative.")
 if not is_finite(power) or power < 0:
  errors.append("Power must be finite and nonnegative.")
 if not Elements.is_affinity(affinity):
  errors.append("Affinity is invalid.")
 return errors

func _damage_multiplier(rating: float) -> float:
 return 100.0 / (100.0 + rating)
