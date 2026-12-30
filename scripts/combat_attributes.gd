class_name CombatAttributes
extends Resource

@export var armor: float = 0.0
@export var resistance: float = 0.0
@export var power: float = 0.0
@export var affinity: Elements.Affinity = Elements.Affinity.PHYSICAL

func incoming_damage(base: float, damage_affinity: Elements.Affinity) -> float:
 return base * _damage_multiplier(armor if damage_affinity == Elements.Affinity.PHYSICAL else resistance)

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
