# Encounter configuration

Open a numbered encounter file such as `1-1.tres` in Godot's FileSystem dock to edit it in the Inspector, or edit the same file as text. Expand each entry in **Abilities** to edit it. Duplicate a resource to create a starting point for another encounter. The catalog order determines its stage number in the game.

All times are in seconds. Autoattacks start after one interval and continue during ability casts. Each ability becomes eligible after `first_use`. Its next interval starts when its cast starts. One ability casts at a time; when several are waiting, the one that has waited longest starts first (ties use list order). A single ability cannot queue multiple copies of itself. Targets are chosen when damage lands. Damage of zero is allowed; intervals must be greater than zero. Cast times and first-use delays may be zero. The selected companions’ damage per second is added together and applied once per second. Tank-targeted attacks choose a random tank; if there is no tank, they choose a random companion (not the healer). Random non-tank attacks can target the healer or any non-tank companion.

For direct text editing, target numbers are: `0` tank, `1` healer, `2` random party member, `3` random non-tank, `4` entire party. In the Inspector these appear as names. `damage`, `first_use`, `interval`, and `cast_time` belong to each ability sub-resource. To create a new ability using a text editor, copy an existing sub-resource, give it a unique ID, and include that ID in the `abilities` array. The Inspector can add entries without editing resource IDs.

The game validates encounter values when the level starts and displays errors rather than starting an invalid fight. Invalid resource syntax must be fixed in the text file before Godot can load it.

Set **Boss Affinity** and **Autoattack Type** for each encounter. Physical autoattacks ignore affinity. Magical autoattacks use the boss's affinity, so a Neutral boss must use physical autoattacks. Ability damage is configured separately. Choose **Physical** or **Magic** and set **Spell Element** for every magical ability, even on a Neutral boss. For direct text editing, `damage_type` and `autoattack_type` use `0` for physical and `1` for magic. Affinity and spell element values are `0` Neutral, `1` Fire, `2` Nature, `3` Water, `4` Light, and `5` Dark. Neutral is a valid affinity but cannot be a spell element.

Fire beats Nature, Nature beats Water, and Water beats Fire. The winning hit deals 125% damage and the reverse deals 80%. Light and Dark both deal 125% to each other. Neutral defenders and all other pairings take the normal amount. Armor reduces both damage types, and Resistance gives additional protection against magic.

The journey runs through the Coastlands (including the Training Ground and the coastal Light temples), Forest, Volcanic Lands, and Shadowed Ruins. The four arrays in scripts/encounter_catalog.gd order all 40 encounters and assign them to the map. Only 1-1 is available on a fresh save. Winning an encounter unlocks the following stop, and the map shows a red trail between unlocked stops. HP rises from 240 to 435, basic attack damage from 15 to 22.02, and attack intervals shorten gradually. Encounters 17 onward add healer-targeted pressure, and encounters 33 onward add another party-wide pulse. Elemental matchups and party composition affect difficulty. These are starting balance values.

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

All 40 stages have explicit reward values. They start with their previous drops and XP, and can now be edited independently. The first four stages cover all five Common slots, and Uncommon items enter at 1-5. The encounter preview lists possible items without showing odds.

Victories award `victory_xp` to the healer and the three active companions. Defeats award 10% rounded to the nearest whole XP. Replays use the same rewards as first clears. The +100g victory reward is display only.

Steam Deck control idea for a later pass: hold X, Y, or A to select a spell and press a D-pad direction to target one of the four party members. The character frames can mirror the D-pad layout. Group Heal still needs a controller input decision.
