# Playtesting research

This records observations from reading the project and questions to test by playing. See [balance requirements](balance-requirements.md) for the acceptance targets.

- The core loop has three fixed healing spells, regenerating mana, uninterrupted casts, and a 0.4-second follow-up queue. Fallen party members stop contributing and the encounter continues until the boss or the entire party falls. See `scripts/combat.gd`.
- Encounter resources configure timed autoattacks, target types, and named abilities. Autoattacks continue during casts. Random targets are chosen when damage lands. The encounter preview lists abilities, while the live fight UI shows the healer's cast bar. Check what pressure players can read before damage lands. See [the encounter guide](../encounters/README.md) and [the fight screen](../scripts/fight_screen.gd).
- The 40-stage journey gradually increases numerical pressure, adds healer-targeted pressure from stage 17 and a further party-wide pulse from stage 33. The documentation calls these starting balance values. See `encounters/README.md`.
- Party choice influences health, damage, defenses and elemental matchups; companions attack on independent intervals, with individual critical rolls. See `companions/README.md` and `scripts/combat.gd`.
- Play stages 1-1 through 1-3 with the starting party and try a different lineup. Record fight duration, deaths, warning clarity, mana pressure, and whether tap and drag controls feel reliable. Include a physical phone for the input checks.
- Use fixed seeds and scripted healer strategies to compare balance changes. [The combat regression suite](../tests/combat_checks.gd) checks rules and timing. It provides a starting point for a separate balance harness.

## Opening duration retune

Each configuration used seeds 0–99, the production combat module, and the player's saved lineup of Doran, Constance, and Garrick. These trials predate the change to affinity-based critical chance and used the previous pool of 45 mana and regeneration of 1 mana per second. Level applies to the whole party. The healer checked visible HP every 0.3 seconds, prioritized allies at or below 35 HP, and otherwise healed the largest deficit of at least 25 HP. It used the cast queue and used Quick Heal for urgent targets once unlocked at level 5. The separate wrong-heal policy deliberately switched one cast to another living ally after 10 seconds. There were no timeouts.

On 1-1, reducing every attack's base damage by 20% increased full-party wins from 64 to 100. On 1-2, the original 470 HP produced zero wins. The 20% cut to 376 HP produced 98 wins with a 66.3-second median. The 25% cut to 352.5 HP produced 100 wins with a 61.5-second median and 79 wins after a wrong heal. Those trials used the saved level 1 party with empty equipment slots.

| Stage | Level | Equipped pieces | Wins / 100 | Full-party wins | Median win time |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1-1 | 1 | 0 | 100 | 100 | 42.5 s |
| 1-2 | 1 | 0 | 100 | 81 | 61.5 s |
| 1-3 | 2 | 4 | 94 | 59 | 95.2 s |
| 1-4 | 2 | 6 | 100 | 59 | 96.0 s |
| 1-5 | 3 | 9 | 100 | 73 | 96.9 s |
| 1-6 | 3 | 10 | 100 | 79 | 97.5 s |
| 1-7 | 3 | 12 | 93 | 74 | 98.6 s |
| 1-8 | 4 | 13 | 98 | 76 | 99.0 s |
| 1-9 | 4 | 14 | 90 | 41 | 99.0 s |
| 1-10 | 5 | 15 | 95 | 46 | 99.0 s |

On 1-3, Doran wore Trail Boots and Iron Helm, Constance carried an Iron Sword, and Garrick carried an Apprentice Staff. The party won 7/100 without gear, 13/100 with boots only, and 86/100 with boots, helm, and sword. The four-piece party won 81/100 after a wrong heal. On 1-10, the Quick Heal-only policy won 0/100.

Later gear builds on the 1-3 setup. At 1-4 add Riveted Chestpiece to Doran and Linen Mantle to Garrick. At 1-5 add Oak Shield to Doran and Amber Focus and Iron Helm to Constance. At 1-6 add Reefwalker Boots to Garrick. At 1-7 add Linen Mantle and Traveler Boots to Constance. At 1-8 add Amber Focus to Garrick. At 1-9 give Constance Guardian Helm and Garrick Scout Cap. At 1-10 give Doran Warden Chestpiece, Ward Shield, and Iron Sword, and give Garrick Warded Mantle. These setups assume some replayed encounters for equipment.

The default Constance, Bryn, and Clea lineup cleared 1-1, 1-2, and geared 1-3 with medians of 20.8, 34.0, and 51.0 seconds. These stages use the same boss resources for every lineup.

## Historical automated baseline: stages 1-1 to 1-3

This and the following sections record earlier builds. The tests in this section predate individual attack timers and the full party wipe rule. Each row uses seeds 0–99, the default party (Constance, Bryn, Clea), level 2 for everyone including the healer, and no artifacts. Level 2 before stage 1-2 assumes a replay, since one 1-1 victory alone is not enough XP. The geared 1-2 set is one Trail Boots on each companion. The geared 1-3 set is Trail Boots and Iron Helm on Constance, Iron Sword on Bryn, and Apprentice Staff on Clea. [Balance experiment script](../tests/balance_experiment.gd)

The bot reevaluates visible health every 0.3 seconds, with up to 0.3 seconds reaction delay, and does not use the cast queue. Its efficient policy uses Group Heal when at least three members are missing 18 HP; otherwise it heals the lowest-health percentage member when missing at least 30 HP, preferring Quick Heal below 40% health. The Quick policy uses only Quick Heal once someone is missing 25 HP. The mistake policy follows efficient healing but once after 10 seconds casts Greater Heal on a different target. Healing and overhealing are estimated from health immediately before each completed cast. Means include defeats; reported time is time to victory or defeat, not victory duration alone.

| Stage | Gear | Policy | Wins | Mean time | Mean mana | Mean effective / overheal |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| 1-1 | none | efficient / Quick / mistake | 100 / 100 / 95 | 18.0 / 18.0 / 17.8 s | 51.7 / 15.3 / 46.8 | 197 / 69; 160 / 26; 171 / 97 |
| 1-2 | none | efficient / Quick / mistake | 99 / 14 / 89 | 38.0 / 33.3 / 37.5 s | 23.8 / 17.0 / 20.2 | 452 / 155; 225 / 18; 411 / 184 |
| 1-2 | boots | efficient / Quick / mistake | 100 / 35 / 96 | 38.0 / 35.1 / 37.7 s | 24.9 / 16.0 / 18.6 | 455 / 155; 235 / 18; 430 / 189 |
| 1-3 | none | efficient / Quick / mistake | 27 / 0 / 10 | 36.9 / 25.6 / 31.3 s | 21.6 / 16.8 / 29.9 | 470 / 120; 197 / 22; 360 / 126 |
| 1-3 | four pieces | efficient / Quick / mistake | 76 / 0 / 44 | 35.2 / 26.5 / 31.0 s | 24.2 / 17.4 / 30.0 | 444 / 119; 202 / 20; 355 / 128 |

The command prints the individual death counts and times. The 1-3 geared efficient wins take 37 seconds; all 1-2 efficient wins take 38 seconds. Quick-only failures reflect insufficient group healing as well as mana constraints; remaining mana alone cannot establish mana exhaustion. The mistake policy is recoverable in many cases but its 44% geared win rate at 1-3 deserves human testing. Results depend on this simple policy and lineup, not a universal win rate.

## Casualty rules and early balance

The headless balance experiment uses the same default party, level, gear assumptions, and seeds 0–99 as above. The bot now considers only living heal targets. It still makes decisions at 0.3-second intervals and uses no spell queue. The report measures landed healing and overhealing, records each casualty at the time of death, and separates total wins, wins with the full party, and wins after the healer fell. There were no timeouts.

Before retuning, the new casualty rules raised efficient wins in 1-3 from 27 to 87 without gear and from 76 to 99 with four pieces. On 1-2, Quick Heal alone rose from 35 to 97 wins with boots. Stage 1-2 was retuned by increasing Tidal Surge and Crushing Strike damage. Stage 1-3 received more boss health and higher Tidal Surge and Crushing Strike damage.

| Stage | Gear | Efficient wins | Quick Heal wins | Wins after a wrong heal | Mean efficient win time |
| --- | --- | ---: | ---: | ---: | ---: |
| 1-1 | none | 100/100 | 100/100 | 100/100 | 18.0 s |
| 1-2 | none | 100/100 | 20/100 | 100/100 | 38.5 s |
| 1-2 | boots | 100/100 | 58/100 | 100/100 | 38.4 s |
| 1-3 | none | 38/100 | 0/100 | 8/100 | 48.2 s |
| 1-3 | four pieces | 79/100 | 0/100 | 39/100 | 43.8 s |

With four items on 1-3, 22 efficient wins kept the whole party alive and four wins came after healer death. The Quick Heal-only trial on 1-2 won more than half of runs with boots, often after a casualty.

## Separate Armor and Resistance

Using the current default roster and the same level, gear setups, and 100 seeds, we ran the experiment before and after splitting mitigation by damage type. The efficient policy won 99/100 unequipped and 100/100 with boots on 1-2 after the split. On 1-3, unequipped wins fell from 5/100 to 1/100, and wins with four early items fell from 29/100 to 9/100. The nine geared wins averaged 48.9 seconds. This comparison uses the unchanged encounter resources and the current roster on both sides. It does not cover the player's Doran lineup.

## Stage 1-3 with only an Oak Shield

The saved lineup was Constance, Doran, and Garrick at level 5, with a level 6 healer. Doran's Oak Shield was the only equipped item. Each scripted healer used seeds 0–99, checked visible HP and mana every 0.3 seconds, and cast without the queue. The efficient, Quick Heal, and wrong-heal policies use the thresholds above. The triage policy reserves Quick Heal for allies below 32 HP who are missing at least 25 HP, uses Group Heal when at least three allies are missing 18 HP and mana permits, and otherwise uses Greater Heal for the lowest-health ally missing 36 HP or the ally with the largest deficit if it reaches 48 HP.

| Policy | Wins | Defeats | Above 12 effective HPS | Mean HPS | Mean fight time | Mean mana left | Mean effective / overheal HP |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Efficient | 0 | 100 | 0 | 10.54 | 82.8 s | 22.6 | 875.4 / 175.8 |
| Quick Heal only | 0 | 100 | 0 | 6.27 | 46.9 s | 19.1 | 294.9 / 17.0 |
| One wrong heal | 0 | 100 | 0 | 9.71 | 70.7 s | 20.7 | 688.5 / 242.9 |
| Mana-aware triage | 4 | 96 | 16 | 11.32 | 94.0 s | 22.8 | 1,070.0 / 141.9 |

There were no timeouts. All four wins were above 12 HPS and averaged 102.2 seconds. None kept all four party members alive, and the healer survived each win. Doran and Garrick fell at 82.1 and 85.3 seconds in seeds 11 and 67, Constance fell at 85.3 seconds in seed 44, and Garrick fell at 85.3 seconds in seed 82. Doran was the most frequent first casualty for every policy. Every run had at least one cast blocked by insufficient mana. This one-item lineup dealt about 5.9 DPS with all companions alive.

## Greater Heal-only progression

The headless experiment uses the current default roster, level 1 on stage 1-1 and level 2 on 1-2 and 1-3. It uses seeds 0–99 and the same gear sets as the first baseline. At these levels the policy casts Greater Heal on the living ally with the lowest HP percentage once that ally is missing 30 HP. It checks every 0.3 seconds and also runs a separate wrong-heal trial. Quick Heal-only trials require a loadout that has unlocked Quick Heal.

With efficient healing, the starter party won 100/100 ungeared runs on 1-1 and 100/100 runs on 1-2 with boots. Stage 1-3 had 8/100 wins without gear and 43/100 with four early items. Geared 1-3 wins averaged 50.2 seconds in that build.

## Mana pool retune

The first pass uses 22 starting mana, 1 mana per second, and costs of 5 for Greater Heal, 7 for Quick Heal, and 8 for Group Heal. Over 45 seconds the uncapped mana budget is about 13.4 Greater Heals, compared with about 13.1 on the old scale. Actual casts depend on when the first heal lands and whether regeneration reaches the cap.

Using the Greater Heal-only experiment above, the efficient policy still won 100/100 ungeared runs on 1-1 and 100/100 geared runs on 1-2. At 1-3 it won 8/100 without gear and 49/100 with four items. Geared wins averaged 57.3 seconds. These runs cover the early loadout and leave Quick Heal and Group Heal for separate calibration at levels that unlock them.
