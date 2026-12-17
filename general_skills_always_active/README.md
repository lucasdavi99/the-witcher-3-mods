# General Skills Always Active

A script mod for **The Witcher 3: Wild Hunt** (PC) that makes every skill from the **General** skill tree active as soon as you learn it. No skill slot needed.

Combat, Signs and Alchemy skills are not touched: they still have to be placed in a skill slot to work.

## Features

- General skills take effect the moment you buy them. Leveling them up works too.
- They no longer use up skill slots, so all your slots are free for Combat, Signs and Alchemy skills.
- Only the General tree is affected. Every other tree behaves exactly like vanilla.
- Safe to add to an existing playthrough: General skills you already had in slots are moved out of them and become automatic.
- Resetting your skills (e.g. Potion of Clearance) correctly removes the bonuses.
- Uses `@wrapMethod` / `@addMethod`, so it does not replace vanilla script files and does not need merging.

## Requirements

- The Witcher 3: Wild Hunt with the Next-Gen update (script annotations support).

## Installation

1. Open your game folder, for example:
   `...\steamapps\common\The Witcher 3\`
2. If there is no `mods` folder, create one.
3. Copy the `modGeneralSkillsAlwaysActive` folder into `mods`. You should end up with:
   `The Witcher 3\mods\modGeneralSkillsAlwaysActive\content\scripts\local\general_skills_always_active.ws`
4. Start the game. That's it.

If you use other mods that also edit the same scripts, run Script Merger after installing. In most cases no merge is needed.

## Uninstallation

General skill bonuses are added to your character and stored in the save file, so remove the mod in this order:

1. **With the mod still installed**, load your save and reset your skills (for example with a Potion of Clearance). This removes all General skill bonuses cleanly and refunds your skill points.
2. Save the game and exit.
3. Delete the `modGeneralSkillsAlwaysActive` folder from `The Witcher 3\mods\`.
4. Start the game, spend your points again, and place General skills in slots as usual.

If you delete the mod without resetting your skills first, the bonuses of the General skills you had learned stay on the character, and the game will not let you remove them normally.

## Compatibility

Wraps these methods of `W3PlayerAbilityManager`: `IsSkillEquipped`, `EquipSkill`, `AddSkillInternal`, `ResetCharacterDev` and `NGEFixSkillPoints`, plus `OnSpawned` and `OnPlayerTickTimer` of `W3PlayerWitcher`. Other mods that wrap these with `@wrapMethod` will stack with this one. Mods that fully replace them through Script Merger may need a manual merge.

## Notes

- Trying to drag a General skill into a slot does nothing, because it is not needed.
- The mod stores one save fact per General skill (`gsaa_applied_<skill>`) to avoid applying a bonus twice.
