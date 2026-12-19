class_name Companion
extends Resource

@export var id: String = ""
@export var companion_name: String = ""
@export_enum("Tank", "Damage") var role: String = "Damage"
@export_multiline var description: String = ""
@export var max_hp: float = 100.0
@export var damage_per_second: float = 3.0
@export var portrait: Texture2D
