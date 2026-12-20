# Playtesting research

Repository review; these are design observations, not results from a hands-on playtest.

- The core loop has three fixed healing spells, regenerating mana, uninterrupted casts, and a 0.4-second follow-up queue. Any party member reaching zero HP ends the fight. See `scripts/combat.gd`.
- Encounter resources configure timed autoattacks, target types and named abilities; targets are selected when damage lands, and autoattacks continue during casts. See `scripts/encounter_ability.gd` and `encounters/README.md`.
- The 40-stage journey gradually increases numerical pressure, adds healer-targeted pressure from stage 17 and a further party-wide pulse from stage 33. The documentation calls these starting balance values. See `encounters/README.md`.
- Party choice influences health, damage, defenses and elemental matchups; the party's combined damage is applied once per second. See `companions/README.md` and `scripts/combat.gd`.
- High-value next investigation: play a small set of early encounters with different party compositions, recording encounter duration, deaths, perceived warning clarity, mana pressure and whether touch/drag gestures feel reliable. This can establish whether the core healing loop is fun and understandable before tuning the full progression. Target selection on impact deserves particular attention when assessing whether warnings feel actionable.
