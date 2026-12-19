# Encounter configuration

Open `training_ground.tres` in Godot's FileSystem dock to edit it in the Inspector, or edit the same file as text. Expand each entry in **Abilities** to edit it. Duplicate the resource to create a starting point for another encounter; the prototype currently loads only `training_ground.tres`.

All times are in seconds. Autoattacks start after one interval and continue during ability casts. Each ability becomes eligible after `first_use`. Its next interval starts when its cast starts. One ability casts at a time; when several are waiting, the one that has waited longest starts first (ties use list order). A single ability cannot queue multiple copies of itself. Targets are chosen when damage lands. Damage of zero is allowed; intervals must be greater than zero. Cast times and first-use delays may be zero. The selected companions’ damage per second is added together and applied once per second. Tank-targeted attacks choose a random tank; if there is no tank, they choose a random companion (not the healer). Random non-tank attacks can target the healer or any non-tank companion.

For direct text editing, target numbers are: `0` tank, `1` healer, `2` random party member, `3` random non-tank, `4` entire party. In the Inspector these appear as names. `damage`, `first_use`, `interval`, and `cast_time` belong to each ability sub-resource. To create a new ability using a text editor, copy an existing sub-resource, give it a unique ID, and include that ID in the `abilities` array. The Inspector can add entries without editing resource IDs.

The game validates encounter values when the level starts and displays errors rather than starting an invalid fight. Invalid resource syntax must be fixed in the text file before Godot can load it.
