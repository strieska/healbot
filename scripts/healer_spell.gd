class_name HealerSpell
extends Resource

enum Targeting { LIVING_ALLY, PARTY }

@export var id: String = ""
@export var display_name: String = ""
@export var icon: Texture2D
@export var cast_time: float = 1.0
@export var mana_cost: float = 0.0
@export var targeting: Targeting = Targeting.LIVING_ALLY
@export var effect: SpellEffect

func requires_target() -> bool:
 return targeting == Targeting.LIVING_ALLY

func validate() -> PackedStringArray:
 var errors := PackedStringArray()
 if id.strip_edges().is_empty():
  errors.append("Give the spell a stable ID.")
 if display_name.strip_edges().is_empty():
  errors.append("Give the spell a display name.")
 if not is_finite(cast_time) or cast_time < 0.0:
  errors.append("Cast time must be finite and nonnegative.")
 if not is_finite(mana_cost) or mana_cost < 0.0:
  errors.append("Mana cost must be finite and nonnegative.")
 if targeting not in Targeting.values():
  errors.append("Choose a valid targeting mode.")
 if effect == null:
  errors.append("Choose a spell effect.")
 else:
  errors.append_array(effect.validate())
 return errors
