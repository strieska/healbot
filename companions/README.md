# Companions

Each companion is a \`.tres\` resource. To add one, duplicate a companion resource, give it a unique \`id\`, and add it to **Members** in \`roster.tres\` using the Godot Inspector. **Default Ids** defines the first party for new players. Use the existing IDs for returning characters because the local party save stores them. The game checks the roster and default party when it starts.

Tank is an explicit role used by encounter targeting. HP and damage are starting values; the three selected companions contribute their damage per second to the boss once per second.
