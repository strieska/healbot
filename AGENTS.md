# Healbot

Healbot is a landscape, single-player Godot game. The player heals a four-person party while three companion characters damage the boss. The iPhone is the primary target. Steam Deck is a future controller target for the same project.

## Find the right source

- **Combat and healing:** Use the [spell guide](spells/README.md) to tune spells and configure healer loadouts. Start with [combat.gd](scripts/combat.gd) for rules and timing, and [fight_screen.gd](scripts/fight_screen.gd) for input and combat UI. Run automated balance experiments against the combat module.
- **Encounters, map, and rewards:** Use [the encounter guide](encounters/README.md) to edit the numbered resources in `encounters/`. [EncounterCatalog](scripts/encounter_catalog.gd) sets journey order. [EncounterRewards](scripts/encounter_rewards.gd) defines item IDs and bonuses. Each encounter defines its own XP and drop odds.
- **Party, equipment, and artwork:** Start with [the companion guide](companions/README.md) for roster resources, the source and resized folders, and face crops. The UI lives in [party_screen.gd](scripts/party_screen.gd) and [equipment_screen.gd](scripts/equipment_screen.gd).
- **Saves:** [PartySelection](scripts/party_selection.gd) saves the lineup, [CharacterProgress](scripts/character_progress.gd) saves XP, inventory, and gear, and [EncounterProgress](scripts/encounter_progress.gd) saves cleared stages. Preserve character IDs, item IDs, inventory copy IDs, and the order of released encounters when editing resources. If an ID or order must change, account for existing saves.
- **Balance and playtesting:** Read [balance requirements](docs/balance-requirements.md) before tuning encounters or building simulations. Start with stages 1-1 to 1-3. [Playtesting research](docs/playtesting-research.md) records inspection findings and separates them from playtest results.
- **Future mechanics and platform controls:** Read [design ideas](docs/design-ideas.md) when working on healer progression, artifacts, avoidance, or Steam Deck controls. Code and resource files describe implemented behavior. The notes describe design intent and proposals.

## Run and verify

Use consistent tab indentation for new GDScript files. Some older scripts use one space per level. Convert a legacy file as a whole before introducing tabs or deeper nesting so the Godot editor's indentation conversion on save cannot mix the two styles.

Use the Godot version supported by [project.godot](project.godot), currently 4.7. Open that file in the editor and run the main scene. From the project root, use `godot` or the installed executable (on this Mac, `/Applications/Godot.app/Contents/MacOS/Godot`).

```sh
# Import assets after a fresh checkout or artwork changes.
godot --headless --path . --editor --import --quit

# Check combat and roster rules.
godot --headless --path . --script res://tests/combat_checks.gd
```

For layout and input changes, also exercise the affected screen in the landscape game. State whether a check was headless or on a device. For personal iPhone testing, export the Xcode project from Godot and select the connected iPhone in Xcode. Keep local signing settings and generated exports out of Git.
