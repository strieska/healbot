class_name Elements
extends RefCounted

enum Affinity { NEUTRAL, FIRE, NATURE, WATER, LIGHT, DARK }
enum AttackType { PHYSICAL, MAGIC }

const ADVANTAGE := 1.25
const DISADVANTAGE := 0.8
const STRONG_AGAINST := {
 Affinity.FIRE: Affinity.NATURE,
 Affinity.NATURE: Affinity.WATER,
 Affinity.WATER: Affinity.FIRE,
 Affinity.LIGHT: Affinity.DARK,
 Affinity.DARK: Affinity.LIGHT,
}

static func is_affinity(value: Affinity) -> bool:
 return value >= Affinity.NEUTRAL and value <= Affinity.DARK

static func is_magic_element(value: Affinity) -> bool:
 return value != Affinity.NEUTRAL and is_affinity(value)

static func multiplier(attack: Affinity, defense: Affinity) -> float:
 if attack == Affinity.NEUTRAL or defense == Affinity.NEUTRAL:
  return 1.0
 if STRONG_AGAINST.get(attack) == defense:
  return ADVANTAGE
 if STRONG_AGAINST.get(defense) == attack:
  return DISADVANTAGE
 return 1.0

static func display_name(affinity: Affinity) -> String:
 return String(Affinity.find_key(affinity)).capitalize() if is_affinity(affinity) else "Unknown"

static func attack_name(type: AttackType, element: Affinity) -> String:
 return display_name(element) + " magic" if type == AttackType.MAGIC else "Physical"
