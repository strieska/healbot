# Companions

Each companion is a \`.tres\` resource. To add one, duplicate a companion resource, give it a unique \`id\`, and add it to **Members** in \`roster.tres\` using the Godot Inspector. **Default Ids** defines the first party for new players. Use the existing IDs for returning characters because the local party save stores them. The game checks the roster and default party when it starts.

Tank is an explicit role used by encounter targeting. HP and damage are starting values; the three selected companions contribute their damage per second to the boss once per second.

Expand **Attributes** on a companion to tune Armor, Resistance, and Power. The player's starting values are in `healer_attributes.tres`. Armor reduces all incoming damage. Resistance adds a second reduction for spell damage only. Each rating multiplies damage by `100 / (100 + rating)`, so 100 Armor and 100 Resistance together leave 25% of a spell hit. Each point of Power adds 1% to that character's outgoing damage and healing. The party screen shows damage per second after Power.

**Affinity** is part of Attributes. It can be Neutral, Fire, Nature, Water, Light, or Dark. **Attack Type** controls regular damage. Physical attacks ignore affinity. A magical regular attack uses the companion's own affinity and requires an element. The party screen shows affinity and regular attack separately. Its DPS figures include Power before any matchup modifiers.
