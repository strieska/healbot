# Design ideas

Record proposed mechanics and unresolved design choices here. Use [balance requirements](balance-requirements.md) for approved tuning targets.

## Healer progression and artifacts

- **Healer damage.** Give the player a way to deal damage and speed up easier encounters. Damage could create a choice between healing and offense. Controls, resource costs, and damage scaling still need design.
- **Healer artifacts.** Give the healer equipment that changes spell mechanics. Exact effects, slots, and acquisition remain open.
  - **Rapid mana regeneration artifact.** Provides faster mana recovery to help in mana-tight encounters. Whether it is passive, activated, temporary, or limited by a cooldown remains open.
  - **Void Form artifact.** Transforms healing spells into damage spells cast on the boss. The healer cannot heal during the form. It can greatly accelerate a fight, creating a choice between offensive progress and keeping the party alive. Duration, switching rules, mana costs, damage, and cooldown remain open.
  - Void Form should reward choosing a safe window to stop healing.
- **Account progression.** Give the healer separate account progression because the healer is always active. Companions keep the equipment and level-10 progression. An account cap around 40 is a proposal. The cap, XP rules, rewards, and interaction with artifacts remain open.

## Avoidance

Avoidance may eventually cause boss attacks or abilities to miss. Eligibility, chance, and scaling remain open. Reassess damage pressure and survival variance after avoidance is designed and implemented.

## Steam Deck

- **Controls.** Hold X, Y, or A to select a spell and press a D-pad direction to target one of the four party members. The character frames could mirror the D-pad layout. Group Heal and menu navigation still need controller mappings.
- **Builds.** Keep one Godot project and share combat and progression between the phone and Deck UI. For Deck testing, export a Linux build and add it as a non-Steam game.

