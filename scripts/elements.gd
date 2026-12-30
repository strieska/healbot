class_name Elements
extends RefCounted

enum Affinity { PHYSICAL, FIRE, NATURE, WATER, LIGHT, DARK }

const CRIT_ADVANTAGE := 10.0
const CRIT_DISADVANTAGE := 5.0
const STRONG_AGAINST := {
 Affinity.FIRE: Affinity.NATURE,
 Affinity.NATURE: Affinity.WATER,
 Affinity.WATER: Affinity.FIRE,
 Affinity.LIGHT: Affinity.DARK,
 Affinity.DARK: Affinity.LIGHT,
}

static func is_affinity(value: Affinity) -> bool:
 return value >= Affinity.PHYSICAL and value <= Affinity.DARK

static func critical_chance(base_chance: float, attack: Affinity, defense: Affinity) -> float:
 if STRONG_AGAINST.get(attack) == defense:
  base_chance += CRIT_ADVANTAGE
 elif STRONG_AGAINST.get(defense) == attack:
  base_chance -= CRIT_DISADVANTAGE
 return clampf(base_chance, 0.0, 100.0)

static func display_name(affinity: Affinity) -> String:
 return String(Affinity.find_key(affinity)).capitalize() if is_affinity(affinity) else "Unknown"
