PASSIVE TREE: panel, server rules and VIP nodes work in the offline preview. Nothing was run in Studio.
Files: src/Shared/PassiveTree.lua (12 nodes per branch, 2 of them VIP), src/Shared/VipData.lua (GamePassId = 0), src/Server/Services/PassiveService.lua, VipService.lua, src/Client/Passives.client.lua, PassiveArt.lua, tools/preview/scenes/passives.lua, tools/preview/combat/passives.lua, tools/preview/passives.mjs.
Already wired by others: CombatService (speed, attack reach, damage/critical, cooldowns, NextCast), SkillService (Reach), EnemySpawner/LootData (gold, luck, OnLevel), Aim/Attack (reach).
STILL TO INSERT (check first whether it is there by now)
1. SkillFx.lua and SkillCasts.client.lua, with the requires: local PassiveTree = require(Modules:WaitForChild("PassiveTree"))
2. SkillFx.play, after the "if not skill" block: skill = PassiveTree.Enlarge(skill, options and options.reach or 1)
3. SkillCasts PlayVFX handler, before rememberIce: local reach = character and character:GetAttribute("SkillReach") or 1 ; skill = PassiveTree.Enlarge(skill, reach) ; end the play call with: aimed, { reach = reach })
   Without this the hit area grows but the drawing does not, and the dash stays short.
4. SkillBar Notify handler: third argument cooldown (CombatService sends it): cooldown or shownSkill.Cooldown / cooldown or info.Ultimate.Cooldown
5. Optional, CombatService ultimate: ultimate.Radius * PassiveService.Stats(player).SkillReach (its drawing needs the same factor)
6. Optional, PlayerDataService defaultData: Passives = {}
Verified: passives.mjs 281 passed. Balance: whole Damage branch +66% on average, skill area up to +50%, reset 25 gold per point.
Studio checks: touch scrolling, hiding of chat and player list, first-paint time on a phone.
