class_name HealerTalent
extends Resource

enum Kind { UNLOCK_SPELL, IMPROVE_HEALING }

@export var id: String = ""
@export var display_name: String = ""
@export var unlock_level: int = 2
@export var kind: Kind = Kind.IMPROVE_HEALING
@export var spell: HealerSpell
@export var healing_bonus_percent: float = 0.0

func description() -> String:
	if kind == Kind.UNLOCK_SPELL:
		return "Unlocks " + spell.display_name
	return "+%s%% healing" % String.num(healing_bonus_percent, 2).trim_suffix(".0")
