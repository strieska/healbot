# Companions

Each companion is a `.tres` resource named after its `id`, such as `comp_001.tres`. To add one, duplicate a companion resource, give it a unique `id` and matching filename, and add it to **Members** in `roster.tres` using the Godot Inspector. **Default Ids** defines the first party for new players. Preserve IDs when replacing artwork or renaming a character because saves use them for party selection, XP, and equipment. The game checks the roster and default party when it starts.

Choose **Tank**, **Melee**, or **Ranged** under **Role**. Tank affects encounter targeting. Melee and Ranged both count as non-tanks. The player's healer defaults to Ranged. To override that, edit **Healer Role** on the root node of `main.tscn` in the Inspector.

Max HP and Attack Damage are starting values. Attack Interval is the time in seconds between this companion’s attacks, with the first hit landing after one interval. Critical Chance is the base percentage from 0 to 100. Each companion attacks independently.

Expand **Attributes** on a companion to tune Armor, Resistance, and Power. The player's starting values are in `healer_attributes.tres`. Armor reduces Physical damage and Resistance reduces elemental damage. The applicable rating multiplies damage by `100 / (100 + rating)`, so 100 rating halves the applicable damage. Each point of Power adds 1% to that character's outgoing damage and healing.

**Affinity** is part of Attributes. Choose Physical, Fire, Nature, Water, Light, or Dark. Autoattacks deal Physical damage. On a crit, the attack adds 50% of its normal hit as damage in the companion’s affinity. Affinity also determines the critical chance adjustment against the target. The party screen shows DPS with Power and base critical chance. The combat tooltip shows critical chance against the current boss. Gear with a DPS bonus adds base damage per second, converted to damage per hit using the companion’s interval. [Affinity matchup rules](../encounters/README.md#affinity-and-damage)

## Artwork

- Curate original images in `assets/chat-character-artwork/`. This folder is excluded from Godot asset import by `.gdignore`.
- Keep the game-ready copies in `assets/chat-character-artwork-1024x1536/`. Match the originals' relative paths. For wide or square originals, fit the image into the portrait canvas without stretching it. Include the padding when calculating face crop coordinates.
- Set a companion's **Artwork** to a resized full image for the equipment screen. Set **Portrait** to an `AtlasTexture` that crops the face from that same image. Both the active lineup and roster use the small portrait. The equipment screen falls back to **Portrait** for records without separate artwork.
- Before pruning resized copies, check the references in `companions/*.tres`. If a character's image was removed from the originals, choose a retained base from that set, update both the artwork reference and face crop, then verify the Party and equipment screens after importing the assets.
