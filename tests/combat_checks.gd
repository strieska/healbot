extends SceneTree

const ROSTER: PartyRoster = preload("res://companions/roster.tres")

var _failures := 0

func _initialize() -> void:
 _check_frame_partitions()
 _check_ability_queue()
 _check_lineups()
 _check_casting()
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
 var party := ROSTER.resolve(ROSTER.default_ids)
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
  ability.target = EncounterAbility.Target.HEALER
  config.abilities.append(ability)
 var fight := Combat.new(config, ROSTER.resolve(ROSTER.default_ids))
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
     expected_damage += party[i].damage_per_second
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
 var fight := Combat.new(config, party, rng)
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
 var fight := Combat.new(config, ROSTER.resolve(ROSTER.default_ids))
 fight.mana = 20.0
 fight.party[1].hp = 100.0
 _check(fight.try_cast(0, 1), "Greater Heal should start with enough mana")
 _check(not fight.try_cast(2, 2), "Group Heal must reject an unaffordable cast")
 _check(fight.casting_spell == 0 and fight.target == 1, "An unaffordable cast must preserve the active cast")
 fight.advance(2.5)
 _check(fight.party[1].hp == 150.0 and fight.mana == 9.5, "The original heal must complete and spend its own mana")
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
