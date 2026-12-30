class_name EncounterAbility
extends Resource

enum Target {
 TANK, HEALER, RANDOM_PARTY, RANDOM_NON_TANK, PARTY,
 RANDOM_MELEE, RANDOM_RANGED, RANDOM_SELECTED_ROLES, ALL_SELECTED_ROLES,
}
enum RoleMask {
 TANK = 1 << Companion.Role.TANK,
 MELEE = 1 << Companion.Role.MELEE,
 RANGED = 1 << Companion.Role.RANGED,
}

const ANY_ROLE := RoleMask.TANK | RoleMask.MELEE | RoleMask.RANGED

@export var ability_name: String = "Ability"
@export var damage: float = 20.0
@export var damage_affinity: Elements.Affinity = Elements.Affinity.PHYSICAL
@export var target: Target = Target.TANK
## Used by Random Selected Roles and All Selected Roles.
@export_flags("Tank", "Melee", "Ranged") var target_roles: int = 0
@export var first_use: float = 5.0
@export var interval: float = 10.0
@export var cast_time: float = 2.0

static func target_error(type: Target, roles: int) -> String:
 if type not in Target.values():
  return "target is invalid."
 if type in [Target.RANDOM_SELECTED_ROLES, Target.ALL_SELECTED_ROLES]:
  if roles == 0 or (roles & ANY_ROLE) != roles:
   return "select at least one valid target role."
 return ""
