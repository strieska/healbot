extends SceneTree

const ROSTER: PartyRoster = preload("res://companions/roster.tres")

var _failures := 0

func _initialize() -> void:
 _check_frame_partitions()
 _check_ability_queue()
 _check_lineups()
 _check_casting()
 _check_player_cast_queue()
 _check_combat_attributes()
 _check_elemental_matchups()
 _check_elemental_combat()
 _check_elemental_validation()
 if _failures == 0:
  print("Combat checks passed")
 quit(0 if _failures == 0 else 1)

func _check(condition: bool, message: String) -> void:
 if not condition:
  push_error(message)
  _failures += 1

func _check_frame_partitions() -> void:
 var tick_config := EncounterConfig.new()
 tick_config.autoattack_interval = 0.125
 tick_config.autoattack_damage = 2.0
 var party := _without_attributes(ROSTER.resolve(ROSTER.default_ids))
 var coarse := Combat.new(tick_config, party)
 var fine := Combat.new(tick_config, party)
 coarse.advance(2.0)
 for i in range(20):
  fine.advance(0.1)
 _check(is_equal_approx(coarse.party[1].hp, 118.0), "All 16 autoattacks must land in a large step")
 _check(is_equal_approx(coarse.boss_hp, 219.0), "Both elapsed party damage ticks must apply")
 _check(coarse.party[1].hp == fine.party[1].hp and coarse.boss_hp == fine.boss_hp, "Frame partitions must apply the same damage")

 var lethal_config := EncounterConfig.new()
 lethal_config.autoattack_interval = 3.25
 for steps in [[0.25], [0.125, 0.125]]:
  var fight := Combat.new(lethal_config, party)
  fight.advance(2.375)
  fight.party[1].hp = 10.0
  fight.try_cast(1, 1)
  fight.advance(0.75)
  _check(fight.outcome == Combat.Outcome.ACTIVE, "The tank must be alive before the frame-ordering test")
  for step in steps:
   fight.advance(step)
  _check(fight.outcome == Combat.Outcome.DEFEAT, "An earlier lethal hit must resolve before a later heal")

func _check_ability_queue() -> void:
 var config := EncounterConfig.new()
 config.autoattack_interval = 20.0
 for damage in [1.0, 2.0, 4.0]:
  var ability := EncounterAbility.new()
  ability.first_use = 0.25
  ability.interval = 10.0
  ability.cast_time = 0.75
  ability.damage = damage
  ability.damage_type = Elements.AttackType.PHYSICAL
  ability.target = EncounterAbility.Target.HEALER
  config.abilities.append(ability)
 var fight := Combat.new(config, ROSTER.resolve(ROSTER.default_ids), null, CombatAttributes.new())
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
    var expected_damage := 0.0
    var tanks: Array[int] = []
    var non_tanks: Array[int] = [0]
    for i in range(party.size()):
     expected_damage += party[i].damage_per_second * (1.0 + party[i].attributes.power / 100.0)
     if party[i].role == "Tank":
      tanks.append(i + 1)
     else:
      non_tanks.append(i + 1)
    var config := EncounterConfig.new()
    var fight := Combat.new(config, party)
    _check(fight.party.size() == 4, "The healer and three companions must form a fight party")
    for i in range(party.size()):
     _check(fight.party[i + 1].hp == party[i].max_hp, "Companions must start with their own full HP")
    fight.advance(1.0)
    _check(is_equal_approx(config.boss_health - fight.boss_hp, expected_damage), "Party damage must add the selected stats")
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
 var fight := Combat.new(config, _without_attributes(party), rng, CombatAttributes.new())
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

func _check_casting() -> void:
 var config := EncounterConfig.new()
 config.autoattack_interval = 20.0
 var fight := Combat.new(config, ROSTER.resolve(ROSTER.default_ids), null, CombatAttributes.new())
 fight.mana = 20.0
 fight.party[1].hp = 100.0
 _check(fight.try_cast(0, 1) == Combat.CastResult.STARTED, "Greater Heal should start with enough mana")
 _check(fight.try_cast(2, 2) == Combat.CastResult.BUSY, "Another spell cannot interrupt a cast")
 fight.advance(2.2)
 _check(fight.try_cast(2, 2) == Combat.CastResult.NOT_ENOUGH_MANA, "Queueing must account for the mana the active spell will spend")
 _check(fight.casting_spell == 0 and fight.target == 1 and fight.queued_spell == -1, "An unaffordable follow-up must preserve the active cast")
 fight.advance(0.3)
 _check(fight.party[1].hp == 150.0 and is_equal_approx(fight.mana, 9.5), "The original heal must complete and spend its own mana")
 fight.mana = 100.0
 for member in fight.party:
  member.hp = member.max_hp - 10.0
 fight.try_cast(2, 1)
 fight.advance(0.5)
 fight.try_cast(2, 2)
 fight.advance(1.5)
 _check(fight.casting_spell == -1, "A second group cast click must preserve cast progress")
 for member in fight.party:
  _check(member.hp == member.max_hp, "Group Heal must heal everyone without exceeding max HP")

func _check_player_cast_queue() -> void:
 var config := EncounterConfig.new()
 config.autoattack_interval = 20.0
 var fight := Combat.new(config, ROSTER.resolve(ROSTER.default_ids), null, CombatAttributes.new())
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
 _check(is_equal_approx(fight.mana, 60.0), "Both spells spend mana on their own completion")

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
  copy.attack_type = Elements.AttackType.PHYSICAL
  party.append(copy)
 return party

func _check_combat_attributes() -> void:
 var companions := _without_attributes(ROSTER.resolve(ROSTER.default_ids))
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
 spell.damage_type = Elements.AttackType.MAGIC
 spell.spell_element = Elements.Affinity.FIRE
 spell.target = EncounterAbility.Target.PARTY
 spell.first_use = 1.25
 spell.cast_time = 0.0
 config.abilities.append(spell)
 var shot := EncounterAbility.new()
 shot.damage = 20.0
 shot.damage_type = Elements.AttackType.PHYSICAL
 shot.target = EncounterAbility.Target.HEALER
 shot.first_use = 1.5
 shot.cast_time = 0.0
 config.abilities.append(shot)

 var fight := Combat.new(config, companions, null, healer)
 healer.power = 0.0
 companions[0].attributes.armor = 0.0
 fight.advance(1.0)
 _check(is_equal_approx(fight.party[1].hp, 140.0), "Armor must halve physical damage at 100 rating, with no help from resistance")
 _check(is_equal_approx(fight.boss_hp, 228.5), "A companion with 50 Power must contribute 50% more damage")
 fight.advance(0.25)
 _check(is_equal_approx(fight.party[1].hp, 135.0), "Armor and Resistance must stack on incoming spell damage")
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
 # Rows are the attack element. Columns are Neutral, Fire, Nature, Water, Light, Dark.
 var expected := [
  [1.0, 1.0, 1.0, 1.0, 1.0, 1.0],
  [1.0, 1.0, 1.25, 0.8, 1.0, 1.0],
  [1.0, 0.8, 1.0, 1.25, 1.0, 1.0],
  [1.0, 1.25, 0.8, 1.0, 1.0, 1.0],
  [1.0, 1.0, 1.0, 1.0, 1.0, 1.25],
  [1.0, 1.0, 1.0, 1.0, 1.25, 1.0],
 ]
 for attack in Elements.Affinity.values():
  for defense in Elements.Affinity.values():
   _check(is_equal_approx(Elements.multiplier(attack, defense), expected[attack][defense]),
    "Unexpected matchup for %s against %s" % [Elements.display_name(attack), Elements.display_name(defense)])

func _check_elemental_combat() -> void:
 var companions := _without_attributes(ROSTER.resolve(ROSTER.default_ids))
 companions[0].attributes.affinity = Elements.Affinity.NATURE
 companions[0].attributes.armor = 100.0
 companions[0].attributes.resistance = 100.0
 companions[0].attack_type = Elements.AttackType.PHYSICAL
 companions[1].attributes.affinity = Elements.Affinity.NATURE
 companions[1].attack_type = Elements.AttackType.MAGIC
 companions[2].attributes.affinity = Elements.Affinity.WATER
 companions[2].attributes.power = 20.0
 companions[2].attack_type = Elements.AttackType.MAGIC
 for member in companions:
  member.damage_per_second = 10.0

 var config := EncounterConfig.new()
 config.boss_affinity = Elements.Affinity.FIRE
 config.autoattack_type = Elements.AttackType.MAGIC
 config.autoattack_interval = 0.5
 config.autoattack_damage = 40.0
 var ability := EncounterAbility.new()
 ability.damage = 40.0
 ability.damage_type = Elements.AttackType.MAGIC
 ability.spell_element = Elements.Affinity.FIRE
 ability.target = EncounterAbility.Target.PARTY
 ability.first_use = 0.25
 ability.cast_time = 0.0
 config.abilities.append(ability)
 var fight := Combat.new(config, companions, null, CombatAttributes.new())
 fight.advance(0.25)
 _check(is_equal_approx(fight.party[0].hp, 45.0), "Neutral defenders take the full Fire spell before defenses")
 _check(is_equal_approx(fight.party[1].hp, 137.5), "Fire advantage stacks with Armor and Resistance on a Nature tank")
 _check(is_equal_approx(fight.party[2].hp, 50.0), "Fire damage is strong against Nature")
 _check(is_equal_approx(fight.party[3].hp, 58.0), "Fire damage is weak against Water")
 fight.advance(0.25)
 _check(is_equal_approx(fight.party[1].hp, 125.0), "A magic autoattack uses the boss's affinity")
 fight.advance(0.5)
 _check(is_equal_approx(fight.boss_hp, 207.0), "Physical, disadvantaged magic, and advantaged magic contribute 10, 8, and 15 DPS respectively")

 var neutral := EncounterConfig.new()
 var neutral_fight := Combat.new(neutral, companions)
 neutral_fight.advance(1.0)
 _check(is_equal_approx(neutral_fight.boss_hp, 208.0), "A neutral boss takes no affinity bonuses or penalties")
 fight.party[3].hp = 25.0
 fight.try_cast(1, 3)
 fight.advance(1.0)
 _check(is_equal_approx(fight.party[3].hp, 60.0), "Healing gains no advantage or penalty from the recipient's affinity")

func _check_elemental_validation() -> void:
 var config := EncounterConfig.new()
 config.autoattack_type = Elements.AttackType.MAGIC
 config.abilities.append(EncounterAbility.new())
 _check(config.validate().size() == 2, "Neutral regular magic and an untyped magic ability must both fail validation")
 config.autoattack_type = Elements.AttackType.PHYSICAL
 config.abilities[0].spell_element = Elements.Affinity.DARK
 _check(config.validate().is_empty(), "A Neutral boss can still have an explicitly elemental ability")
 var roster := PartyRoster.new()
 roster.members = _without_attributes(ROSTER.resolve(ROSTER.default_ids))
 roster.default_ids.assign(ROSTER.default_ids)
 roster.members[0].attack_type = Elements.AttackType.MAGIC
 _check(roster.validate().size() == 1, "A Neutral companion cannot use magical regular damage")
