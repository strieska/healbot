# Encounter configuration

Open a numbered encounter file such as `1-1.tres` in Godot's FileSystem dock to edit it in the Inspector, or edit the same file as text. Expand each entry in **Abilities** to edit it. Duplicate a resource to create a starting point for another encounter. The catalog order determines its stage number in the game.

All times are in seconds. Autoattacks start after one interval and continue during ability casts. Each ability becomes eligible after `first_use`. Its next interval starts when its cast starts. One ability casts at a time. When several are waiting, the one that has waited longest starts first, with ties using list order. A single ability cannot queue multiple copies of itself. Targets are chosen when damage lands. Damage of zero is allowed. Intervals must be greater than zero. Cast times and first-use delays may be zero. Each selected companion attacks independently after their own attack interval. Attacks choose living targets. Tank attacks select a living tank, then fall back to a living companion and finally to the healer if they are the last survivor. Random non-tank attacks can target any living Melee or Ranged party member, including the healer when using the default Ranged role. An attack with no eligible target deals no damage.

A companion's attacks stop when they fall. Heals skip fallen allies, and a single-target cast is canceled without spending mana if its target falls before it lands. When the healer falls, the spell queue clears and healing and mana regeneration stop. The survivors can still defeat the boss. Defeat requires the whole party to fall.

In **Target**, choose **Random Melee** or **Random Ranged** to hit one living character of that role. The player healer counts as Ranged unless their role was changed. To combine roles, choose **Random Selected Roles** to pick one from the combined pool or **All Selected Roles** to hit everyone in that pool. Then tick the roles under **Target Roles**, for example **Tank** and **Melee**. A role filter with no living matches deals no damage. The autoattack fields offer the same choices.

For direct text editing, target numbers are `0` tank, `1` healer, `2` random party member, `3` random non-tank, `4` entire party, `5` random melee, `6` random ranged, `7` random selected roles, and `8` all selected roles. For `7` and `8`, add the flags in `target_roles` or `autoattack_target_roles`: `1` Tank, `2` Melee, and `4` Ranged. For example, `target = 8` and `target_roles = 3` hit every living Tank and Melee character.

`damage`, `first_use`, `interval`, and `cast_time` belong to each ability sub-resource. To create a new ability using a text editor, copy an existing sub-resource, give it a unique ID, and include that ID in the `abilities` array. The Inspector can add entries without editing resource IDs.

The game validates encounter values when the level starts and displays errors rather than starting an invalid fight. Invalid resource syntax must be fixed in the text file before Godot can load it.

The journey runs through the Coastlands (including the Training Ground and the coastal Light temples), Forest, Volcanic Lands, and Shadowed Ruins. The four arrays in scripts/encounter_catalog.gd order all 40 encounters and assign them to the map. Only 1-1 is available on a fresh save. Winning an encounter unlocks the following stop through 1-10, and the map shows a red trail between unlocked stops. Stages 1-11 onward stay locked until the playable cap in `EncounterCatalog` is raised. Boss HP and damage are configured per encounter. Use the first-clear targets in the [balance requirements](../docs/balance-requirements.md) when tuning them. Basic attack damage generally rises across the journey and attack intervals shorten gradually. Encounters 17 onward add healer-targeted pressure, and encounters 33 onward add another party-wide pulse. Elemental matchups and party composition affect difficulty.

## Affinity and damage

Regular boss and companion autoattacks deal Physical damage. When they crit, they add 50% of their normal hit in the attacker’s affinity. **Boss Affinity** sets the boss’s critical bonus type and its affinity for matchups. Each named ability uses its own **Damage Affinity** for the whole hit, including its critical bonus. For direct text editing, `boss_affinity` and `damage_affinity` use `0` Physical, `1` Fire, `2` Nature, `3` Water, `4` Light, and `5` Dark. [Autoattack damage rules](../docs/balance-requirements.md#autoattack-damage)

Fire beats Nature, Nature beats Water, and Water beats Fire. An advantaged hit gets +10 percentage points of critical chance and a disadvantaged hit gets −5. Light and Dark both get +10 against each other. Physical and all other matchups leave critical chance at its base value. The final chance is clamped to 0–100%. Boss attacks start at 0% base crit and compare the boss’s affinity for autoattacks or the ability’s affinity for named abilities against each target separately.

**Boss Armor** reduces the Physical portion of incoming damage. **Boss Resistance** reduces the elemental portion. Both default to zero and can be set independently in each encounter.

## Rewards

Each encounter file owns its reward configuration at the bottom of its `[resource]` section. In the Inspector, expand **Rewards**. For example, `1-1.tres` contains:

```ini
victory_xp = 20
loot = {
"trail_boots": 0.60
}
```

Add one line per item, separated by commas. Use an item's stable ID from the `ITEMS` catalog in `scripts/encounter_rewards.gd`. That catalog defines its name, slot, rarity, and bonuses. Different rarities use distinct item IDs. An item can appear in any number of encounters.

Each entry rolls independently on every victory. A chance of `0.60` means 60%, `1.0` guarantees the item, and `0.0` prevents it from dropping. An empty `loot = {}` awards no gear. The game validates item IDs, numeric chances between zero and one, and nonnegative victory XP before displaying the encounter preview.

All 40 stages have explicit reward values and can be edited independently. The first four stages cover all five Common slots. Uncommon non-weapon gear appears from stage 1-5. Stage 1-10 is the first source of Uncommon weapons. The encounter preview lists possible items without showing odds.

Victories award `victory_xp` to the healer and the three active companions. Defeats award 10% rounded to the nearest whole XP. Replays use the same rewards as first clears. The +100g victory reward is display only.

See [balance requirements](../docs/balance-requirements.md) for the difficulty targets used to evaluate changes to these values.

### Equipment baseline

Common gear covers every slot early. The [balance requirements](../docs/balance-requirements.md#progression-assumptions) set the milestone for a full Uncommon set. Weapons concentrate Power; shields concentrate Armor; mantles concentrate Resistance; caps mix defenses and Power. Boots currently provide health or defenses: combat has no speed mechanic yet. These values and drop chances are starting points for balance experiments, not validated targets.

Staffs and swords are currently descriptive item choices. Companion equipment is restricted by slot only, so any companion can equip either weapon; the healer does not use standard equipment. the roster does not yet define weapon classes, and includes physical ranged characters. Existing armor-focused chestpieces and caster focuses remain available.
