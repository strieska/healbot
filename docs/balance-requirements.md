# Balance requirements

This document defines the balance targets for encounter tuning and playtesting. Update it when the intended experience changes.

## Intended experience

- The opening stages are forgiving. Stage 1-1 should be almost impossible to fail for a player who attempts to heal.
- Aim for a roughly 45-second first clear of stage 1-1, roughly 60 seconds for stage 1-2, and at least 90 seconds per encounter from 1-3 onward. Use progression-appropriate levels and equipment with the reference lineup when evaluating these targets.
- Stages 1-1 and 1-2 should have approachable difficulty. Stage 1-3 should be really hard with no equipment, while appropriate gear and effective healing should make victory common. Effective healing and mana management should matter as pressure rises.
- Later fights should require healing almost constantly, with occasional breathing room.
- One wrong heal should be recoverable. Repeated poor decisions should have consequences. A casualty lowers the party’s damage or removes healing for the rest of the fight. The party can still win with casualties, including the healer. Defeat requires a full wipe.
- Repeatedly spamming expensive Quick Heal should exhaust mana and eventually cause defeat in encounters where mana management is expected.
- With appropriate gear and wise healing decisions, winning should be common, though not guaranteed. A numeric win-rate target remains open.
- Better gear should make earlier encounters easy. Strong gear can overpower encounters the party has outgrown.
- Poor mana management should cause defeat on easier encounters that still pose a challenge. Very easy or substantially outgeared encounters are exempt. Assess this separately from suitably geared progression attempts.
- Affinity advantage adds 10 percentage points of critical chance, and disadvantage subtracts 5. Armor mitigates Physical damage and Resistance mitigates elemental damage. [Affinity matchup rules](../encounters/README.md#affinity-and-damage)
- Fight duration is driven by boss HP and the surviving companions’ effective damage over time. Evaluate duration together with healing pressure and mana consumption.

## Autoattack damage

Every autoattack deals its full normal hit as Physical damage. Calculate the normal hit from base attack damage and Power. Companions default to 5% base Critical Chance. Roll for a critical strike using the attacker’s Critical Chance and the existing matchup between the attacker’s and defender’s affinities.

A critical strike adds damage equal to 50% of the normal hit in the attacker’s affinity. A Fire attacker whose normal hit is 10 deals **10 Physical + 5 Fire** on a critical strike, for 15 total before mitigation. A Physical attacker’s critical bonus is also Physical.

Apply the target’s Armor to the Physical portion and Resistance to the elemental portion, then add the remaining damage. Power increases the Physical hit on every attack and the size of its critical bonus. Critical Chance increases how often the bonus lands, so an elemental attacker can emphasize Physical damage through Power or contribute elemental damage more often through Critical Chance.

## Progression assumptions

- Playable progression ends at stage 1-10 for now. Stages 1-11 onward stay locked regardless of saved progress until the release cap is raised.
- Stage 1-1 must be beatable with empty equipment slots.
- The healer starts with one unspent talent point and gains one per level. Players choose and confirm Greater Heal before their first fight. Early encounters must support a single-spell loadout through healer level 4. Quick Heal becomes eligible at level 5, Group Heal at level 7, and spell-specific improvements become eligible at the other levels after 1.
- The healer starts each encounter with 90 mana and regenerates 0.5 mana per second while alive, up to 90 mana.
- Around stage 1-3, assume roughly 3–4 equipped pieces across the active party for the initial experiments. This is a total across the whole party, not per character.
- By stage 1-5, earlier stages should offer enough Common items for every active character to become fully equipped through farming. Random drops do not guarantee that any particular player has achieved this.
- Uncommon helmets, chests, offhands, and boots can appear before stage 1-10. Stage 1-10 must be the first boss to drop Uncommon weapons, so balance its first clear around Common weapons and up to four Uncommon pieces per companion.
- Completing full Uncommon sets for the three active companions is a stage 1-10 milestone. By farming stage 1-10 and earlier bosses, players should be able to fill every companion slot with Uncommon gear. Drop chances mean the sets may take multiple wins.
- Gear supplies a substantial share of character strength. Use the current active-party XP and character level cap of 10 as the baseline. Level gains should contribute a small share of character strength. See [encounter rewards](../encounters/README.md#rewards) for the current XP and loot rules.

## Initial experiment scope

Start with stages 1-1, 1-2, and 1-3 before testing later stages. Record the lineup, levels, and item distribution for each experiment. The current reference lineup is Doran, Constance, and Garrick. Compare other lineups separately because their damage can differ substantially. [Playtesting research](playtesting-research.md#opening-duration-retune)

## Future systems affecting balance

Concepts and open design questions live in [design-ideas.md](design-ideas.md).

- Initial tests use the current healer XP rules and no healer equipment, with zero avoidance.
- Revisit mana pressure and fight duration when healer damage or artifacts are implemented. Artifact choice should then become part of the test configuration.
- Revisit progression assumptions when separate healer/account progression is implemented.
- Reassess incoming damage and survival variance when avoidance is implemented.

## Rules for testing agents

- State which stage, party, character levels, equipped items, healer strategy, and random seeds were tested.
- Evaluate deliberate efficient healing, repeated Quick Heal use, and recovery after an isolated mistaken heal as separate strategies.
- Record win rate, wins without casualties, wins after healer death, fight duration, remaining mana, effective healing, overhealing, and who died and when.
- Judge mana exhaustion together with survival and cast availability. An empty mana bar alone does not establish that expensive-spell spam is sufficiently punished.
- Use only information available to the player when making healer decisions. State reaction delay and decision frequency.
- Repeat randomized scenarios across seeds and report variation. A single lucky or unlucky run cannot establish balance.
- Distinguish implemented mechanics from future assumptions.
- Report conflicts with these requirements and propose changes. Change these design requirements only with the user's approval.
- Numeric win-rate targets, acceptable mistake size, reference lineups, gear distribution, and breathing-room frequency remain open. Record any temporary values as experiment assumptions.

## Decisions still to settle

- Should the current reference lineup and its 1-3 gear distribution become the standard starting benchmark?
- What numeric win rate should “common to win with wise decisions” mean for progression encounters?
- How frequently and for how long should later encounters provide breathing room?
