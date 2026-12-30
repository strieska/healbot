class_name DirectHealEffect
extends SpellEffect

@export var base_healing: float = 25.0

func apply(cast: Cast) -> void:
 if cast.target >= 0:
  cast.heal(cast.target, base_healing)
 else:
  for index in cast.living_allies:
   cast.heal(index, base_healing)

func describe(healing_multiplier: float, party_wide: bool) -> String:
 return "Heals %.1f HP%s" % [base_healing * healing_multiplier, " per party member" if party_wide else ""]

func validate() -> PackedStringArray:
 if not is_finite(base_healing) or base_healing < 0.0:
  return ["Base healing must be finite and nonnegative."]
 return []
