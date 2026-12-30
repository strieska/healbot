extends SceneTree

const ROSTER: PartyRoster = preload("res://companions/roster.tres")

var _failures := 0
var _healer_fixture: HealerClass

func _initialize() -> void:
	_healer_fixture = _fixture_healer()
	_check_individual_attacks()
	_check_frame_partitions()
	_check_party_losses()
	_check_healer_death()
	_check_lethal_rounding()
	_check_ability_queue()
	_check_lineups()
	_check_healer_role()
	_check_role_targeting()
	_check_casting()
	_check_custom_spell_effect()
	_check_talent_progression()
	_check_healing_totals()
	_check_damage_totals()
	_check_player_cast_queue()
	_check_combat_attributes()
	_check_elemental_matchups()
	_check_elemental_combat()
	_check_split_autoattacks()
	_check_elemental_validation()
	if _failures == 0:
		print("Combat checks passed")
	quit(0 if _failures == 0 else 1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		_failures += 1

func _fixture_party() -> Array[Companion]:
	var party: Array[Companion] = []
	for i in range(3):
		var member := Companion.new()
		member.id = "fixture_%d" % i
		member.companion_name = member.id
		member.role = [Companion.Role.TANK, Companion.Role.MELEE, Companion.Role.RANGED][i]
		member.max_hp = [150.0, 100.0, 90.0][i]
		member.attack_damage = [2.0, 3.5, 5.0][i]
		member.attack_interval = 1.0
		member.critical_chance = 0.0
		party.append(member)
	return party

func _fixture_healer() -> HealerClass:
	var healer := HealerClass.new()
	healer.id = "test_healer"
	healer.display_name = "Test Healer"
	for i in range(3):
		var spell := HealerSpell.new()
		spell.id = "test_heal_%d" % i
		spell.display_name = spell.id
		spell.cast_time = [2.5, 1.0, 2.0][i]
		spell.mana_cost = [5.0, 7.0, 8.0][i]
		spell.targeting = HealerSpell.Targeting.PARTY if i == 2 else HealerSpell.Targeting.LIVING_ALLY
		var effect := DirectHealEffect.new()
		effect.base_healing = [65.0, 35.0, 25.0][i]
		spell.effect = effect
		healer.spells.append(spell)
	return healer

func _fixture_combat(encounter: EncounterConfig, party: Array[Companion], rng: RandomNumberGenerator = null, healer_attributes: CombatAttributes = Combat.HEALER_ATTRIBUTES, healer_hp: float = Combat.HEALER_MAX_HP, healer_role: Companion.Role = Combat.DEFAULT_HEALER_ROLE) -> Combat:
	return Combat.new(encounter, party, rng, healer_attributes, healer_hp, healer_role, _healer_fixture.loadout_at_level(1))

class TwoTargetTestEffect extends SpellEffect:
	func apply(cast: Cast) -> void:
		cast.heal(cast.target, 20.0)
		for index in cast.living_allies:
			if index != cast.target:
				cast.heal(index, 10.0)
				break

	func describe(_healing_multiplier: float, _party_wide: bool) -> String:
		return "Test secondary heal"

func _check_custom_spell_effect() -> void:
	_check(Combat.DEFAULT_HEALER_CLASS.validate().is_empty(), "The shipped healer class and spells must be valid")
	var healer := HealerClass.new()
	healer.id = "test_two_target_healer"
	healer.display_name = "Test Two Target Healer"
	var spell := HealerSpell.new()
	spell.id = "test_two_target"
	spell.display_name = "Test Two Target"
	spell.cast_time = 0.5
	spell.mana_cost = 7.0
	spell.effect = TwoTargetTestEffect.new()
	healer.spells.append(spell)
	var config := EncounterConfig.new()
	var fight := Combat.new(config, _fixture_party(), null, CombatAttributes.new(), Combat.HEALER_MAX_HP, Combat.DEFAULT_HEALER_ROLE, healer.loadout_at_level(1))
	fight.party[0].hp -= 15.0
	fight.party[1].hp -= 30.0
	_check(fight.spells.size() == 1 and fight.try_cast(1, 1) == Combat.CastResult.INVALID_SPELL, "The active class supplies the castable slots")
	_check(fight.try_cast(0, 1) == Combat.CastResult.STARTED, "A custom effect can be used without changes to the combat loop")
	fight.advance(0.25)
	_check(fight.effective_healing == 0.0, "The effect waits for the spell's configured cast time")
	fight.advance(0.25)
	_check(fight.effective_healing == 30.0 and fight.mana == Combat.MAX_MANA - spell.mana_cost, "The custom effect heals two separate targets through normal accounting and mana rules")

func _check_talent_progression() -> void:
	var healer := Combat.DEFAULT_HEALER_CLASS
	var last_level := CharacterProgress.LEVEL_XP.size()
	_check(healer.talents.size() == last_level, "The first spell counts as a talent and every level has a point to spend")
	_check(healer.loadout_for_talents([]).spells.is_empty(), "Resetting all talents also removes Greater Heal")
	for level in range(1, last_level + 1):
		var ids: Array[String] = []
		for spell in healer.loadout_at_level(level).spells:
			ids.append(spell.id)
		var expected := ["greater_heal"]
		if level >= 5:
			expected.append("quick_heal")
		if level >= 7:
			expected.append("group_heal")
		_check(ids == expected, "Level %d has only its unlocked spells" % level)
		_check(healer.talent_ids_at_level(level).size() == level, "All points can be spent at level %d" % level)

	var config := EncounterConfig.new()
	config.autoattack_interval = 100.0
	var early := Combat.new(config, _fixture_party(), null, CombatAttributes.new(), Combat.HEALER_MAX_HP, Combat.DEFAULT_HEALER_ROLE, healer.loadout_at_level(4))
	var greater := early.spells[0]
	var base_healing := (greater.effect as DirectHealEffect).base_healing
	_check(early.try_cast(1, 1) == Combat.CastResult.INVALID_SPELL, "A locked spell cannot be cast")
	early.try_cast(0, 1)
	early.advance(greater.cast_time)
	_check(is_equal_approx(early.total_healing(), base_healing * 1.06), "The level 4 Greater Heal uses its three healing bonuses")
	var quick := healer.loadout_at_level(5).spells[1]
	_check(is_equal_approx(healer.loadout_at_level(5).healing_multiplier(quick), 1.0), "Greater Heal talents do not affect Quick Heal")
	var chosen: Array[String] = ["greater_heal", "quick_heal", "steady_hands"]
	var selected := healer.loadout_for_talents(chosen)
	_check(selected.spells.size() == 2 and selected.spells[1] == quick, "Only chosen spell unlocks are equipped after a reset")
	_check(is_equal_approx(selected.healing_multiplier(greater), 1.02), "Only the chosen Greater Heal talent applies")
	_check(not healer.talent_reason(healer.find_talent("quick_heal"), 4, []).is_empty(), "Quick Heal requires level 5 even after a reset")
	_check(not healer.talent_reason(healer.find_talent("swift_recovery"), 6, []).is_empty(), "A healing upgrade requires its spell")
	_check(healer.talent_reason(healer.find_talent("swift_recovery"), 6, chosen).is_empty(), "Learning the spell makes its upgrade eligible")

func _check_individual_attacks() -> void:
	var party := _fixture_party()
	party[0].attack_damage = 10.0
	party[0].attack_interval = 0.5
	party[0].critical_chance = 100.0
	party[1].attack_damage = 20.0
	party[1].attack_interval = 1.0
	party[1].attributes.power = 50.0
	party[2].attack_damage = 0.0
	var config := EncounterConfig.new()
	config.autoattack_interval = 100.0
	config.boss_health = 1000.0
	var fight := _fixture_combat(config, party)
	fight.advance(0.5)
	_check(is_equal_approx(fight.boss_hp, 985.0), "A guaranteed critical attack lands at its own interval")
	fight.advance(0.5)
	_check(is_equal_approx(fight.boss_hp, 940.0), "Simultaneous attacks apply separately with Power and critical damage")
	var fine := _fixture_combat(config, party)
	for i in range(10):
		fine.advance(0.1)
	_check(is_equal_approx(fine.boss_hp, fight.boss_hp), "Attack timing is independent of frame partitioning")
	party[0].critical_chance = 50.0
	var rng_a := RandomNumberGenerator.new()
	var rng_b := RandomNumberGenerator.new()
	rng_a.seed = 123
	rng_b.seed = 123
	var seeded_coarse := _fixture_combat(config, party, rng_a)
	var seeded_fine := _fixture_combat(config, party, rng_b)
	seeded_coarse.advance(4.0)
	for i in range(40):
		seeded_fine.advance(0.1)
	_check(is_equal_approx(seeded_coarse.boss_hp, seeded_fine.boss_hp), "Seeded critical rolls must be consistent across frame sizes")
	party[0].critical_chance = 101.0
	var roster := PartyRoster.new()
	roster.members = party
	roster.default_ids.assign(["fixture_0", "fixture_1", "fixture_2"])
	_check(not roster.validate().is_empty(), "Invalid critical chance must be rejected")

func _check_frame_partitions() -> void:
	var tick_config := EncounterConfig.new()
	tick_config.autoattack_interval = 0.125
	tick_config.autoattack_damage = 2.0
	var party := _without_attributes(_fixture_party())
	var coarse := _fixture_combat(tick_config, party)
	var fine := _fixture_combat(tick_config, party)
	coarse.advance(2.0)
	for i in range(20):
		fine.advance(0.1)
	_check(is_equal_approx(coarse.party[1].hp, 118.0), "All 16 autoattacks must land in a large step")
	_check(is_equal_approx(coarse.boss_hp, 219.0), "Both elapsed party damage ticks must apply")
	_check(coarse.party[1].hp == fine.party[1].hp and coarse.boss_hp == fine.boss_hp, "Frame partitions must apply the same damage")

	var lethal_config := EncounterConfig.new()
	lethal_config.autoattack_interval = 3.25
	for steps in [[0.25], [0.125, 0.125]]:
		var fight := _fixture_combat(lethal_config, party)
		fight.advance(2.375)
		fight.party[1].hp = 10.0
		fight.try_cast(1, 1)
		fight.advance(0.75)
		_check(fight.outcome == Combat.Outcome.ACTIVE, "The tank must be alive before the frame-ordering test")
		for step in steps:
			fight.advance(step)
		_check(fight.outcome == Combat.Outcome.ACTIVE and not fight.party[1].is_alive(), "A lethal hit must resolve before a later heal, without ending the fight")
		_check(fight.casting_spell == -1, "A heal in progress is canceled if its target dies")

func _check_party_losses() -> void:
	var party := _fixture_party()
	party[0].max_hp = 25.0
	party[0].attack_damage = 50.0
	var config := EncounterConfig.new()
	config.autoattack_interval = 2.4
	config.autoattack_damage = 200.0
	var fight := _fixture_combat(config, party, null, CombatAttributes.new())
	fight.advance(1.0)
	_check(fight.try_cast(0, 1) == Combat.CastResult.STARTED, "The tank can receive a heal while alive")
	fight.advance(1.4)
	_check(fight.party[1].died_at == 2.4 and fight.casting_spell == -1 and fight.mana == Combat.MAX_MANA, "Losing the heal target cancels the cast without spending mana")
	_check(fight.effective_healing == 0.0 and fight.overhealing == 0.0, "A canceled heal contributes no healing or overhealing")
	_check(fight.try_cast(1, 1) == Combat.CastResult.INVALID_TARGET, "A fallen character cannot be targeted by a heal")
	_check(fight.try_cast(2, -1) == Combat.CastResult.STARTED, "Group Heal remains available after a loss")
	var boss_hp := fight.boss_hp
	fight.advance(2.0)
	_check(is_equal_approx(boss_hp - fight.boss_hp, 17.0), "The fallen companion's scheduled attacks no longer occur")
	_check(fight.party[1].hp == 0.0, "Group Heal cannot revive a fallen companion")
	fight.advance(0.4)
	_check(not fight.party[2].is_alive() or not fight.party[3].is_alive(), "A tank attack falls back to living companions")
	fight.advance(2.4)
	_check(not fight.party[2].is_alive() and not fight.party[3].is_alive() and fight.outcome == Combat.Outcome.ACTIVE, "The healer keeps the party alive as its last member")
	fight.advance(2.4)
	_check(fight.outcome == Combat.Outcome.DEFEAT and not fight.party[0].is_alive(), "The boss attacks the last survivor and party defeat follows")

	fight = _fixture_combat(config, party, null, CombatAttributes.new())
	fight.try_cast(0, 1)
	fight.advance(2.2)
	_check(fight.try_cast(2, -1) == Combat.CastResult.QUEUED, "Group Heal can be queued behind a single-target heal")
	fight.advance(0.2)
	_check(fight.casting_spell == 2 and fight.cast_started_at == 2.4, "If the first target falls, a valid queued heal takes over")

func _check_healer_death() -> void:
	var config := EncounterConfig.new()
	config.boss_health = 22.0
	config.autoattack_interval = 1.15
	config.autoattack_damage = 100.0
	config.autoattack_target = EncounterAbility.Target.HEALER
	var fight := _fixture_combat(config, _fixture_party(), null, CombatAttributes.new())
	fight.mana = Combat.MAX_MANA - 2.0
	_check(fight.try_cast(1, 1) == Combat.CastResult.STARTED, "The living healer can start a cast")
	fight.advance(0.7)
	_check(fight.try_cast(0, 2) == Combat.CastResult.QUEUED, "A follow-up heal can be queued")
	fight.advance(0.5)
	_check(fight.outcome == Combat.Outcome.ACTIVE and fight.party[0].died_at == 1.15, "Healer death does not end the fight")
	_check(fight.party[0].damage_taken == Combat.HEALER_MAX_HP, "Damage taken excludes lethal overkill")
	_check(fight.casting_spell == -1 and fight.queued_spell == -1, "Healer death cancels the active and queued heals")
	_check(fight.try_cast(2, -1) == Combat.CastResult.INACTIVE, "A fallen healer cannot cast Group Heal")
	var mana := fight.mana
	fight.advance(1.8)
	_check(fight.outcome == Combat.Outcome.VICTORY and fight.mana == mana, "Surviving companions can win without healing or mana regeneration")

func _check_lethal_rounding() -> void:
	var party := _fixture_party()
	party[0].attack_interval = 1.2
	party[0].attack_damage = 10.0
	party[0].max_hp = 3.0
	var lone_tank: Array[Companion] = [party[0]]
	var config := EncounterConfig.new()
	config.boss_health = 10.0
	config.autoattack_interval = 0.4
	config.autoattack_damage = 1.0
	var fight := _fixture_combat(config, lone_tank, null, CombatAttributes.new())
	fight.advance(1.2)
	_check(fight.boss_hp == 10.0 and not fight.party[1].is_alive(), "A same-time boss hit stops a companion attack even with decimal timers")

	config.boss_health = 15.3
	config.autoattack_interval = 10.0
	for i in range(party.size()):
		party[i].attack_interval = 1.0
		party[i].attack_damage = [2.5, 3.2, 9.6][i]
	fight = _fixture_combat(config, party)
	fight.advance(1.0)
	_check(fight.outcome == Combat.Outcome.VICTORY, "Damage totaling the boss's health ends the encounter on the lethal hit")

func _check_ability_queue() -> void:
	var config := EncounterConfig.new()
	config.autoattack_interval = 20.0
	for damage in [1.0, 2.0, 4.0]:
		var ability := EncounterAbility.new()
		ability.first_use = 0.25
		ability.interval = 10.0
		ability.cast_time = 0.75
		ability.damage = damage
		ability.target = EncounterAbility.Target.HEALER
		config.abilities.append(ability)
	var fight := _fixture_combat(config, _fixture_party(), null, CombatAttributes.new())
	var checkpoints := [1.0, 1.75, 2.5]
	var expected_hp := [84.0, 82.0, 78.0]
	for i in range(checkpoints.size()):
		fight.advance(checkpoints[i] - fight.time)
		_check(fight.party[0].hp == expected_hp[i], "Queued abilities must land in list order when first eligible together")

func _check_lineups() -> void:
	_check(ROSTER.validate().is_empty(), "The shipped roster must be valid")
	for a in range(ROSTER.members.size() - 2):
		for b in range(a + 1, ROSTER.members.size() - 1):
			for c in range(b + 1, ROSTER.members.size()):
				var party: Array[Companion] = [ROSTER.members[a], ROSTER.members[b], ROSTER.members[c]]
				var tanks: Array[int] = []
				var non_tanks: Array[int] = [0]
				for i in range(party.size()):
					if party[i].role == Companion.Role.TANK:
						tanks.append(i + 1)
					else:
						non_tanks.append(i + 1)
				var config := EncounterConfig.new()
				var fight := _fixture_combat(config, party)
				_check(fight.party.size() == 4, "The healer and three companions must form a fight party")
				for i in range(party.size()):
					_check(fight.party[i + 1].hp == party[i].max_hp, "Companions must start with their own full HP")
				_check_targets(party, EncounterAbility.Target.TANK, tanks if not tanks.is_empty() else [1, 2, 3])
				_check_targets(party, EncounterAbility.Target.RANDOM_NON_TANK, non_tanks)

func _check_targets(party: Array[Companion], target_type: EncounterAbility.Target, expected: Array) -> void:
	var config := EncounterConfig.new()
	config.autoattack_interval = 0.125
	config.autoattack_damage = 1.0
	config.autoattack_target = target_type
	config.boss_health = 10000.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5042
	var fight := _fixture_combat(config, _without_attributes(party), rng, CombatAttributes.new())
	fight.advance(10.0)
	var hit: Array[int] = []
	var damage := 0.0
	for i in range(fight.party.size()):
		var member := fight.party[i]
		var lost := member.max_hp - member.hp
		if lost > 0.0:
			hit.append(i)
			damage += lost
	_check(hit == expected and damage == 80, "All 80 hits must land on eligible targets only")

func _check_healer_role() -> void:
	var party := _fixture_party()
	party[0].role = Companion.Role.MELEE
	var config := EncounterConfig.new()
	config.autoattack_interval = 0.5
	config.autoattack_damage = 10.0
	var attributes := CombatAttributes.new()
	var default_fight := _fixture_combat(config, party, null, attributes)
	default_fight.advance(0.5)
	_check(default_fight.party[0].role == Companion.Role.RANGED and default_fight.party[0].hp == Combat.HEALER_MAX_HP, "The healer defaults to Ranged and tank attacks prefer companions when no one is Tank")
	var tank_healer := _fixture_combat(config, party, null, attributes, Combat.HEALER_MAX_HP, Companion.Role.TANK)
	tank_healer.advance(0.5)
	_check(tank_healer.party[0].role == Companion.Role.TANK and tank_healer.party[0].hp == Combat.HEALER_MAX_HP - 10.0, "An explicit Tank healer is eligible for tank attacks")

func _check_role_targeting() -> void:
	var front_line := EncounterAbility.RoleMask.TANK | EncounterAbility.RoleMask.MELEE
	var config := EncounterConfig.new()
	config.autoattack_interval = 100.0
	var ability := EncounterAbility.new()
	ability.damage = 1.0
	ability.first_use = 0.0
	ability.cast_time = 0.25
	ability.interval = 0.25
	config.abilities.append(ability)
	var cases := [
		[EncounterAbility.Target.RANDOM_MELEE, 0, [2], 1],
		[EncounterAbility.Target.RANDOM_RANGED, 0, [0, 3], 1],
		[EncounterAbility.Target.RANDOM_SELECTED_ROLES, front_line, [1, 2], 1],
		[EncounterAbility.Target.ALL_SELECTED_ROLES, front_line, [1, 2], 2],
	]
	for selection in cases:
		ability.target = selection[0]
		ability.target_roles = selection[1]
		_check(config.validate().is_empty(), "A valid role target can be configured")
		var rng := RandomNumberGenerator.new()
		rng.seed = 5042
		var fight := _fixture_combat(config, _fixture_party(), rng, CombatAttributes.new())
		fight.advance(4.0)
		var hit: Array[int] = []
		var damage := 0.0
		for i in range(fight.party.size()):
			var lost: float = fight.party[i].max_hp - fight.party[i].hp
			if lost > 0.0:
				hit.append(i)
				damage += lost
		_check(hit == selection[2] and damage == 16 * selection[3], "Each cast must hit only the chosen roles and the configured number of targets")

	ability.target = EncounterAbility.Target.RANDOM_MELEE
	var fallen_target := _fixture_combat(config, _fixture_party(), null, CombatAttributes.new())
	fallen_target.advance(0.125)
	fallen_target.party[2].hp = 0.0
	fallen_target.advance(0.125)
	_check(fallen_target.party[2].impact_until == 0.0 and fallen_target.party[0].hp == Combat.HEALER_MAX_HP and fallen_target.party[1].hp == 150.0 and fallen_target.party[3].hp == 90.0, "Role attacks skip characters who fall during the cast and do not fall back to another role")

	ability.target = EncounterAbility.Target.RANDOM_RANGED
	var melee_healer := _fixture_combat(config, _fixture_party(), null, CombatAttributes.new(), Combat.HEALER_MAX_HP, Companion.Role.MELEE)
	melee_healer.advance(0.25)
	_check(melee_healer.party[0].hp == Combat.HEALER_MAX_HP and melee_healer.party[3].hp == 89.0, "A healer whose role is Melee is not eligible for a Ranged attack")

	config.abilities.clear()
	config.autoattack_interval = 0.25
	config.autoattack_damage = 1.0
	config.autoattack_target = EncounterAbility.Target.ALL_SELECTED_ROLES
	config.autoattack_target_roles = front_line
	var autoattack := _fixture_combat(config, _fixture_party(), null, CombatAttributes.new())
	autoattack.advance(0.25)
	_check(autoattack.party[1].hp == 149.0 and autoattack.party[2].hp == 99.0 and autoattack.party[0].hp == Combat.HEALER_MAX_HP and autoattack.party[3].hp == 90.0, "Autoattacks use their configured role selection")

	config.abilities.append(ability)
	ability.target = EncounterAbility.Target.ALL_SELECTED_ROLES
	ability.target_roles = 0
	config.autoattack_target = EncounterAbility.Target.RANDOM_SELECTED_ROLES
	config.autoattack_target_roles = 8
	_check(config.validate().size() == 2, "Empty and unknown role selections must be rejected")

func _check_casting() -> void:
	var config := EncounterConfig.new()
	config.autoattack_interval = 20.0
	var fight := _fixture_combat(config, _fixture_party(), null, CombatAttributes.new())
	_check(fight.mana == 90.0, "The healer starts combat at full mana")
	fight.mana = 10.0
	fight.party[1].hp = 100.0
	_check(fight.try_cast(0, 1) == Combat.CastResult.STARTED, "Greater Heal should start with enough mana")
	_check(fight.try_cast(2, 2) == Combat.CastResult.BUSY, "Another spell cannot interrupt a cast")
	fight.advance(2.2)
	_check(fight.try_cast(2, 2) == Combat.CastResult.NOT_ENOUGH_MANA, "Queueing must account for the mana the active spell will spend")
	_check(fight.casting_spell == 0 and fight.target == 1 and fight.queued_spell == -1, "An unaffordable follow-up must preserve the active cast")
	fight.advance(0.3)
	_check(fight.party[1].hp == 150.0 and is_equal_approx(fight.mana, 6.25), "The original heal spends its mana after 2.5 seconds of regeneration")
	fight.mana = Combat.MAX_MANA
	for member in fight.party:
		member.hp = member.max_hp - 10.0
	fight.try_cast(2, 1)
	fight.advance(0.5)
	fight.try_cast(2, 2)
	fight.advance(1.5)
	_check(fight.casting_spell == -1, "A second group cast click must preserve cast progress")
	for member in fight.party:
		_check(member.hp == member.max_hp, "Group Heal must heal everyone without exceeding max HP")

func _check_healing_totals() -> void:
	var config := EncounterConfig.new()
	config.autoattack_interval = 100.0
	var fight := _fixture_combat(config, _fixture_party(), null, CombatAttributes.new())
	_check(fight.healing_per_second() == 0.0, "Healing per second starts at zero")
	fight.party[1].hp -= 10.0
	fight.try_cast(1, 1)
	fight.advance(1.0)
	_check(fight.effective_healing == 10.0 and fight.overhealing == 25.0, "A heal splits between restored and excess HP")

	fight.party[0].hp -= 15.0
	fight.party[1].hp -= 30.0
	fight.party[3].hp = 0.0
	fight.try_cast(2, -1)
	fight.advance(2.0)
	_check(fight.effective_healing == 50.0 and fight.overhealing == 60.0, "Group Heal counts each living recipient, including full HP allies")
	_check(fight.total_healing() == 110.0, "Total healing includes effective healing and overheal")
	_check(is_equal_approx(fight.healing_per_second(), 50.0 / 3.0), "Healing per second averages restored HP over the full encounter time")

func _check_damage_totals() -> void:
	var party := _fixture_party()
	party[0].attack_damage = 50.0
	party[0].critical_chance = 100.0
	party[0].attributes.armor = 100.0
	party[0].attributes.resistance = 100.0
	party[1].attack_damage = 20.0

	var config := EncounterConfig.new()
	config.boss_health = 80.0
	config.autoattack_damage = 40.0
	config.autoattack_interval = 0.75
	var spell := EncounterAbility.new()
	spell.damage = 80.0
	spell.damage_affinity = Elements.Affinity.FIRE
	spell.first_use = 0.5
	spell.cast_time = 0.0
	config.abilities.append(spell)
	var fight := _fixture_combat(config, party)
	fight.advance(1.0)
	_check(fight.party[1].damage_taken == 60.0, "Damage taken adds physical and elemental HP loss")
	_check(fight.party[1].damage_prevented_by_armor == 20.0, "Armor only counts physical damage prevented")
	_check(fight.party[1].damage_prevented_by_resistance == 40.0, "Resistance counts elemental damage prevented")
	_check(fight.party[1].damage_done == 75.0 and fight.party[2].damage_done == 5.0 and fight.party[3].damage_done == 0.0, "Attribute damage to the attacking companion and limit it to boss HP removed")

func _check_player_cast_queue() -> void:
	var config := EncounterConfig.new()
	config.autoattack_interval = 20.0
	var fight := _fixture_combat(config, _fixture_party(), null, CombatAttributes.new())
	fight.party[1].hp = 60.0
	fight.party[2].hp = 20.0
	fight.try_cast(0, 1)
	fight.advance(2.09)
	_check(fight.try_cast(0, 2) == Combat.CastResult.BUSY, "Early retargeting must leave the cast and queue undisturbed")
	_check(fight.target == 1 and fight.cast_started_at == 0.0 and fight.queued_spell == -1, "An early request cannot change the active cast's target or timer")
	fight.advance(0.01)
	_check(fight.try_cast(2, -1) == Combat.CastResult.QUEUED, "The queue accepts a spell at the start of the final 0.4 seconds")
	_check(fight.try_cast(1, 2) == Combat.CastResult.QUEUED, "A later valid request replaces the single queued spell")
	_check(fight.casting_spell == 0 and fight.target == 1 and fight.queued_target == 2, "The queue stores its target separately from the active target")
	fight.advance(0.6)
	_check(fight.party[1].hp == 125.0 and fight.party[2].hp == 20.0, "The first heal lands on its original target, and the second still has a cast time")
	_check(fight.casting_spell == 1 and fight.target == 2 and is_equal_approx(fight.cast_started_at, 2.5), "The queued cast starts at the exact completion time even within a large frame")
	_check(fight.queued_spell == -1 and fight.queued_target == -1, "The queue is consumed at handoff")
	fight.advance(0.8)
	_check(fight.casting_spell == -1 and fight.party[2].hp == 55.0, "The follow-up heal completes exactly once on its queued target")
	_check(is_equal_approx(fight.mana, Combat.MAX_MANA - 11.5), "Both spells spend mana on their own completion")

	fight.mana = Combat.MAX_MANA
	fight.try_cast(2, -1)
	fight.advance(1.7)
	_check(fight.try_cast(2, 3) == Combat.CastResult.QUEUED and fight.queued_target == -1, "The same group spell can be queued again without acquiring a single target")
	fight.advance(0.3)
	_check(fight.casting_spell == 2 and fight.target == -1 and is_equal_approx(fight.cast_started_at, 5.5), "A repeated group heal starts a fresh cast after the first")

func _without_attributes(members: Array[Companion]) -> Array[Companion]:
	var party: Array[Companion] = []
	for member in members:
		var copy := member.duplicate() as Companion
		copy.attributes = CombatAttributes.new()
		party.append(copy)
	return party

func _check_combat_attributes() -> void:
	var companions := _without_attributes(_fixture_party())
	companions[0].attributes.armor = 100.0
	companions[0].attributes.resistance = 100.0
	companions[0].attributes.power = 50.0
	var healer := CombatAttributes.new()
	healer.resistance = 100.0
	healer.power = 25.0

	var config := EncounterConfig.new()
	config.autoattack_interval = 1.0
	config.autoattack_damage = 20.0
	var spell := EncounterAbility.new()
	spell.damage = 20.0
	spell.damage_affinity = Elements.Affinity.FIRE
	spell.target = EncounterAbility.Target.PARTY
	spell.first_use = 1.25
	spell.cast_time = 0.0
	config.abilities.append(spell)
	var shot := EncounterAbility.new()
	shot.damage = 20.0
	shot.target = EncounterAbility.Target.HEALER
	shot.first_use = 1.5
	shot.cast_time = 0.0
	config.abilities.append(shot)

	var fight := _fixture_combat(config, companions, null, healer)
	healer.power = 0.0
	companions[0].attributes.armor = 0.0
	fight.advance(1.0)
	_check(is_equal_approx(fight.party[1].hp, 140.0), "Armor must halve physical damage at 100 rating, with no help from resistance")
	_check(is_equal_approx(fight.boss_hp, 228.5), "A companion with 50 Power must contribute 50% more damage")
	fight.advance(0.25)
	_check(is_equal_approx(fight.party[1].hp, 130.0), "Incoming spell damage uses Resistance alone")
	_check(is_equal_approx(fight.party[2].hp, 80.0), "A zero-defense ally must take the full spell damage")
	_check(is_equal_approx(fight.party[0].hp, 75.0), "Resistance applies to the healer as well")
	fight.advance(0.25)
	_check(is_equal_approx(fight.party[0].hp, 55.0), "A physical ability must ignore the healer's spell resistance")

	fight.party[1].hp = 60.0
	fight.try_cast(1, 1)
	fight.advance(1.0)
	_check(is_equal_approx(fight.party[1].hp, 93.75), "Quick Heal uses the healer's 25 Power even if the recipient has 50 Power")
	fight.party[0].hp = 60.0
	fight.party[2].hp = 30.0
	fight.try_cast(2, -1)
	fight.advance(2.0)
	_check(is_equal_approx(fight.party[0].hp, 85.0), "Power-boosted Group Heal must respect the max HP cap")
	_check(is_equal_approx(fight.party[2].hp, 61.25), "Group Heal uses the healer's Power on each recipient")

	var invalid := CombatAttributes.new()
	invalid.armor = -1.0
	invalid.resistance = INF
	invalid.power = -1.0
	_check(invalid.validate().size() == 3, "All attribute fields must reject negative and nonfinite values")

func _check_elemental_matchups() -> void:
	# Rows and columns follow Physical, Fire, Nature, Water, Light, Dark.
	var expected := [
		[20.0, 20.0, 20.0, 20.0, 20.0, 20.0],
		[20.0, 20.0, 30.0, 15.0, 20.0, 20.0],
		[20.0, 15.0, 20.0, 30.0, 20.0, 20.0],
		[20.0, 30.0, 15.0, 20.0, 20.0, 20.0],
		[20.0, 20.0, 20.0, 20.0, 20.0, 30.0],
		[20.0, 20.0, 20.0, 20.0, 30.0, 20.0],
	]
	for attack in Elements.Affinity.values():
		for defense in Elements.Affinity.values():
			_check(Elements.critical_chance(20.0, attack, defense) == expected[attack][defense],
				"Unexpected matchup for %s against %s" % [Elements.display_name(attack), Elements.display_name(defense)])
	_check(Elements.critical_chance(95.0, Elements.Affinity.FIRE, Elements.Affinity.NATURE) == 100.0,
		"Advantage cannot exceed 100% critical chance")
	_check(Elements.critical_chance(2.0, Elements.Affinity.FIRE, Elements.Affinity.WATER) == 0.0,
		"Disadvantage cannot sink critical chance below zero")

func _check_elemental_combat() -> void:
	var companions := _without_attributes(_fixture_party())
	companions[0].attributes.affinity = Elements.Affinity.FIRE
	companions[1].attributes.affinity = Elements.Affinity.WATER
	companions[1].critical_chance = 5.0
	companions[2].attributes.power = 20.0
	for member in companions:
		member.attack_damage = 10.0

	var config := EncounterConfig.new()
	config.boss_affinity = Elements.Affinity.NATURE
	config.autoattack_interval = 100.0
	var rng := RandomNumberGenerator.new()
	var advantage_seed := -1
	for seed in range(32):
		rng.seed = seed
		var critical := rng.randf() * 100.0 < 10.0
		if critical:
			advantage_seed = seed
		rng.seed = seed
		var fight := _fixture_combat(config, companions, rng)
		fight.advance(1.0)
		_check(fight.party[1].damage_done == (15.0 if critical else 10.0), "Fire companion crits with its matchup chance and otherwise hits for base damage")
		_check(fight.party[2].damage_done == 10.0, "Water companion loses 5 crit points against Nature and hits for base damage")
		_check(fight.party[3].damage_done == 12.0, "Physical damage is affected by Power and ignores the affinity matchup")
	_check(advantage_seed >= 0, "Exercise a seeded affinity critical hit")

	companions[0].attributes.affinity = Elements.Affinity.WATER
	companions[0].attributes.armor = 100.0
	companions[0].attributes.resistance = 50.0
	companions[1].attributes.affinity = Elements.Affinity.NATURE
	config.boss_affinity = Elements.Affinity.FIRE
	config.autoattack_interval = 0.5
	config.autoattack_damage = 30.0
	var ability := EncounterAbility.new()
	ability.damage_affinity = Elements.Affinity.FIRE
	ability.damage = 30.0
	ability.target = EncounterAbility.Target.PARTY
	ability.first_use = 0.25
	ability.cast_time = 0.0
	config.abilities.append(ability)
	rng.seed = advantage_seed
	var incoming := _fixture_combat(config, companions, rng, CombatAttributes.new())
	incoming.advance(0.25)
	_check(is_equal_approx(incoming.party[1].hp, 130.0), "A disadvantaged Fire ability normally hits Water and uses Resistance")
	_check(is_equal_approx(incoming.party[2].hp, 55.0), "An advantaged boss ability can critically hit one victim")
	_check(is_equal_approx(incoming.party[3].hp, 60.0), "The same ability hits a Physical victim for base damage")
	incoming.advance(0.25)
	_check(is_equal_approx(incoming.party[1].hp, 115.0), "A regular Fire boss autoattack deals Physical damage reduced by Armor")
	incoming.try_cast(1, 2)
	incoming.advance(1.0)
	_check(is_equal_approx(incoming.party[2].hp, 90.0), "Affinity does not affect healing")

	companions[0].attributes.affinity = Elements.Affinity.NATURE
	companions[0].attributes.resistance = 25.0
	config.abilities.clear()
	config.autoattack_damage = 10.0
	config.autoattack_target = EncounterAbility.Target.PARTY
	rng.seed = advantage_seed
	var boss_crit := _fixture_combat(config, companions, rng, CombatAttributes.new())
	boss_crit.advance(0.5)
	var victim := boss_crit.party[1]
	_check(victim.damage_taken == 9.0, "A Fire boss crit combines 5 mitigated Physical and 4 mitigated Fire damage")
	_check(victim.damage_prevented_by_armor == 5.0 and victim.damage_prevented_by_resistance == 1.0,
		"Battle stats count mitigation from each portion of one critical hit")
	_check(boss_crit.party[0].damage_taken == 10.0, "The boss rolls affinity crit separately for each autoattack target")

func _check_split_autoattacks() -> void:
	var companions := _fixture_party()
	for member in companions:
		member.attack_damage = 10.0
	companions[0].attributes.affinity = Elements.Affinity.FIRE
	companions[0].critical_chance = 100.0
	companions[1].attributes.affinity = Elements.Affinity.FIRE
	companions[2].critical_chance = 100.0
	var config := EncounterConfig.new()
	config.autoattack_interval = 100.0
	var unarmored := _fixture_combat(config, companions)
	unarmored.advance(1.0)
	_check(unarmored.party[1].damage_done == 15.0, "A 10-damage Fire crit deals 15 against a boss with zero defenses")

	config.boss_armor = 100.0
	config.boss_resistance = 25.0
	var defended := _fixture_combat(config, companions)
	defended.advance(1.0)
	_check(defended.party[1].damage_done == 9.0, "Boss Armor and Resistance mitigate the two portions independently")
	_check(defended.party[2].damage_done == 5.0, "A noncritical Fire companion hit is entirely Physical")
	_check(defended.party[3].damage_done == 7.5, "Armor mitigates both portions of a Physical crit")
	_check(defended.boss_hp == config.boss_health - 21.5, "Boss HP reflects all mitigated portions")

	companions[0].attributes.power = 50.0
	var powered := _fixture_combat(config, companions)
	powered.advance(1.0)
	_check(powered.party[1].damage_done == 13.5, "Power increases both the Physical hit and the affinity bonus")

func _check_elemental_validation() -> void:
	var config := EncounterConfig.new()
	config.abilities.append(EncounterAbility.new())
	_check(config.validate().is_empty(), "A Physical boss and ability are valid by default")
	config.abilities[0].damage_affinity = Elements.Affinity.DARK
	_check(config.validate().is_empty(), "A Physical boss can have an explicitly elemental ability")
	config.boss_affinity = 99 as Elements.Affinity
	config.abilities[0].damage_affinity = 99 as Elements.Affinity
	_check(config.validate().size() == 2, "Invalid boss and ability affinities are rejected")
	var invalid_defenses := EncounterConfig.new()
	invalid_defenses.boss_armor = -1.0
	invalid_defenses.boss_resistance = INF
	_check(invalid_defenses.validate().size() == 2, "Boss defenses must be finite and nonnegative")
	var roster := PartyRoster.new()
	roster.members = _without_attributes(_fixture_party())
	roster.default_ids.assign(["fixture_0", "fixture_1", "fixture_2"])
	_check(roster.validate().is_empty(), "A Physical companion needs no separate attack setting")
	roster.members[0].attributes.affinity = 99 as Elements.Affinity
	_check(roster.validate().size() == 1, "An invalid companion affinity is rejected")
	for encounter in EncounterCatalog.ALL:
		_check(encounter.validate().is_empty(), "Migrated encounter is valid: " + encounter.boss_name)
