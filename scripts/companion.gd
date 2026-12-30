class_name Companion
extends Resource

enum Role { TANK, MELEE, RANGED }

@export var id: String = ""
@export var companion_name: String = ""
@export var role: Role = Role.MELEE
@export_multiline var description: String = ""
@export var max_hp: float = 100.0
@export var attack_damage: float = 3.0
@export_range(0.1, 10.0, 0.1, "or_greater") var attack_interval: float = 1.0
@export_range(0.0, 100.0, 0.1) var critical_chance: float = 5.0
@export var portrait: Texture2D
@export var artwork: Texture2D
@export var attributes: CombatAttributes = CombatAttributes.new()

static func role_label(value: Role) -> String:
 return String(Role.find_key(value)).capitalize() if value in Role.values() else "Unknown"
