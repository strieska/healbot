extends SceneTree

const ROSTER: PartyRoster = preload("res://companions/roster.tres")
const SEEDS := 100

var _greater_heal := -1
var _quick_heal := -1
var _group_heal := -1

func _initialize() -> void:
	for stage in range(1, 4):
		var level := 1 if stage == 1 else 2
		var spells := Combat.DEFAULT_HEALER_CLASS.loadout_at_level(level).spells
		_greater_heal = _spell_slot(spells, "greater_heal")
		_quick_heal = _spell_slot(spells, "quick_heal")
		_group_heal = _spell_slot(spells, "group_heal")
		if _greater_heal < 0:
			push_error("The balance policies require Greater Heal.")
			quit(1)
			return
		var strategies := ["efficient", "mistake"]
		if _quick_heal >= 0:
			strategies.append("quick")
		for geared in [false, true]:
			for strategy in strategies:
				_run(stage, level, geared, strategy)
	quit()

func _spell_slot(spells: Array[HealerSpell], id: String) -> int:
	for i in range(spells.size()):
		if spells[i].id == id:
			return i
	return -1

func _run(stage: int, level: int, geared: bool, strategy: String) -> void:
	var wins := 0
	var clean_wins := 0
	var wins_without_healer := 0
	var win_time := 0.0
	var timeouts := 0
	var total_time := 0.0
	var total_mana := 0.0
	var effective := 0.0
	var overheal := 0.0
	var deaths := {}
	for seed in range(SEEDS):
		var config: EncounterConfig = load("res://encounters/1-%d.tres" % stage)
		var members: Array[Companion] = []
		for original in ROSTER.resolve(ROSTER.default_ids):
			var member := original.duplicate(true) as Companion
			member.max_hp += level - 1
			member.attributes.power += (level - 1) * 0.5
			members.append(member)
		if geared:
			if stage == 2:
				# Boots are the only equipment obtainable before first clearing 1-2.
				for member in members:
					member.max_hp += 8
			else:
				members[0].max_hp += 8 # Trail Boots
				members[0].max_hp += 6 # Iron Helm
				members[0].attributes.armor += 5
				members[1].attributes.power += 16 # Iron Sword
				members[2].attributes.power += 16 # Apprentice Staff
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var healer_attributes := Combat.HEALER_ATTRIBUTES.duplicate() as CombatAttributes
		healer_attributes.power += (level - 1) * 0.5
		var loadout := Combat.DEFAULT_HEALER_CLASS.loadout_at_level(level)
		var fight := Combat.new(config, members, rng, healer_attributes, Combat.HEALER_MAX_HP + level - 1, Combat.DEFAULT_HEALER_ROLE, loadout)
		var next_decision := 0.3
		var mistaken := false
		while fight.outcome == Combat.Outcome.ACTIVE and fight.time < 120:
			if fight.time + 0.00001 >= next_decision:
				next_decision += 0.3
				if fight.can_cast() and fight.casting_spell < 0:
					var lowest := 0
					for i in range(1, fight.party.size()):
						if fight.party[i].is_alive() and fight.party[i].hp / fight.party[i].max_hp < fight.party[lowest].hp / fight.party[lowest].max_hp:
							lowest = i
					var missing: float = fight.party[lowest].max_hp - fight.party[lowest].hp
					var hurt := 0
					for member in fight.party:
						if member.is_alive() and member.max_hp - member.hp >= 18:
							hurt += 1
					var spell := -1
					if strategy == "quick":
						if missing >= 25:
							spell = _quick_heal
					elif _group_heal >= 0 and hurt >= 3:
						spell = _group_heal
					elif missing >= 30:
						spell = _quick_heal if _quick_heal >= 0 and fight.party[lowest].hp / fight.party[lowest].max_hp < 0.4 else _greater_heal
					if strategy == "mistake" and not mistaken and fight.time >= 10 and spell >= 0:
						for i in range(fight.party.size()):
							if i != lowest and fight.party[i].is_alive():
								spell = _greater_heal
								lowest = i
								mistaken = true
								break
					if spell >= 0:
						fight.try_cast(spell, lowest)
			fight.advance(0.05)
		var fell := false
		for member in fight.party:
			if not member.is_alive():
				fell = true
				var key := "%s at %.1fs" % [member.display_name, member.died_at]
				deaths[key] = deaths.get(key, 0) + 1
		if fight.outcome == Combat.Outcome.VICTORY:
			wins += 1
			win_time += fight.time
			if not fell:
				clean_wins += 1
			if not fight.party[0].is_alive():
				wins_without_healer += 1
		elif fight.outcome == Combat.Outcome.ACTIVE:
			timeouts += 1
		total_time += fight.time
		total_mana += fight.mana
		effective += fight.effective_healing
		overheal += fight.overhealing
	var mean_win_time := "%.1f" % (win_time / wins) if wins > 0 else "n/a"
	print("stage=1-%d level=%d gear=%s strategy=%s wins=%d/%d clean_wins=%d wins_without_healer=%d timeouts=%d mean_win_time=%s mean_time=%.1f mana=%.1f effective=%.1f overheal=%.1f deaths=%s" % [
		stage, level, geared, strategy, wins, SEEDS, clean_wins, wins_without_healer, timeouts,
		mean_win_time, total_time / SEEDS, total_mana / SEEDS, effective / SEEDS, overheal / SEEDS, deaths,
	])
