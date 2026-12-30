@abstract class_name SpellEffect
extends Resource

# Each completed cast gets its own context. Effect resources hold configuration.
class Cast:
 var target: int
 var living_allies: Array[int]
 var _healing_multiplier: float
 var _restore_hp: Callable

 func _init(selected_target: int, allies: Array[int], healing_multiplier: float, restore_hp: Callable) -> void:
  target = selected_target
  living_allies = allies
  _healing_multiplier = healing_multiplier
  _restore_hp = restore_hp

 func heal(party_index: int, base_amount: float) -> void:
  _restore_hp.call(party_index, base_amount * _healing_multiplier)

@abstract func apply(cast: Cast) -> void

@abstract func describe(healing_multiplier: float, party_wide: bool) -> String

func validate() -> PackedStringArray:
 return []
