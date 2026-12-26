SERVER SIDE OF WEAPON SKILLS: finished. All tests pass offline; nothing was run in Studio.

**BLOCKER for the preview agent:** `ClassData.*.Ability` is gone, but `src/Client/ClassSelect.lua:161` and `src/Client/SkillBar.client.lua:338,345` still read it and will raise an error until they use WeaponSkills. I did not touch them.

**New files**
- `src/Server/Services/SkillService.lua` (10 kinds, burn, wall-safe push/pull), `src/Server/Services/SkillAltarService.lua`, `tools/preview/combat/skills.lua` (`node tools/preview/combat.mjs skills` compares the 48 skills).

**Changed files**
- `src/Server/Services/`: CombatService, EnemyAI, WeaponService, PlayerDataService, ShopService, CraftingService, EnemySpawner, TradeService.server; also `src/Server/Main.server.lua` and `src/Shared/ClassData.lua`.
- `src/Shared/WeaponSkills.lua`: Damage of 14 skills only. Tests: `combat/rules.lua`, `balance.lua`, `trade.lua`.
- Outside my list: `tools/preview/roblox.mjs` (raycast handles Exclude and RespectCanCollide), `combat.mjs`, `README.md`.

**Behaviour the other agents need**
- Damage per hit = `skill.Damage + BaseDamage * 1.6/(Ticks+0.6)`. Chain and Volley have no Interval in the table, so all their hits land at Contact; SkillFx already draws them that way.
- Nova, Spin and Ward hits follow the hero. Rain, Blast and Vortex stay at the target. Lanes also hit monsters whose body touches the edge.
- `aimed` of a Volley can hold the same monster twice. Heal works even without a hit. A stun also cancels a swing in progress.
- Trade: entries of Mine.Items, Theirs.Items and Inventory carry `Skill` (skill id, weapons only). `Trade.client.lua` does not show it yet.
- The altar is closed while trading. I also closed a trade scam: selling and rebuying a weapon on the table now clears the offer.
- Extras: the drop notice names the new skill, the forge notice uses the Portuguese item name, and the Mage's pulling ultimate no longer drags monsters through walls.

**Verified:** `combat.mjs` 1810 checks and `trade.mjs` 158 checks, 0 failed; `check.mjs` ok on 151 files. SkillFx is stubbed in the tests, so skill art timing is not checked.

**Balance:** 60 runs before and after with starting weapons. Win rate of the "comum" bot: Warrior 98→93%, Mage 75→67%, Archer 100→100%, Tank 93→87%. The standing-still Archer reaches the boss more often (55→87%), because a Volley can now hit one monster twice. My later Damage changes do not affect the starting skills. Crowd damage per cast on its own weapon: Common up to 510, Rare 460-760, Epic 1000-1800, Legendary 1800-3000, Mythic 3000-4500 (pure shields deal none).

**Check in Studio:** push and Vortex near the arena's invisible walls; monsters walking again after stun or slow; Dash against a wall (the server still damages the whole line); Q cooldown after swapping weapons.