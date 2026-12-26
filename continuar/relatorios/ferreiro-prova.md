BLACKSMITH REVIEW: 4 problems proven and fixed, no duplication of gold or materials found. Offline only, not run in Studio.
I ran the real client windows (Main, Blacksmith, SkillAltar, Trade, Spin, Passives) against the real BlacksmithService, ShopService and SkillAltarService, with lag and copied saves. The Main in that test already had the two lines below.
FILES CHANGED: src/Client/Blacksmith.client.lua, src/Server/Services/BlacksmithService.lua, tools/preview/combat/blacksmith.lua, tools/preview/scenes/blacksmith.lua. WeaponPower is unchanged.
FIXED
1. Paying more than the button said: with gold arriving during lag, "+4" bought 45 levels, because the client sent "max". It now sends the exact number shown (MÁXIMO too), so the price shown is the most he pays. RequestLevelWeapon now accepts any whole number 1-50, or "max".
2. Double refine: any unrelated warning (e.g. a refused trade) unlocked the button, and a second click refined twice (+3 to +5). Blacksmith notices now carry a 4th argument, "Blacksmith", and the window reacts only to those.
3. On a phone (844x390) the "chegou ao nível" messages covered the REFINAR and FORJAR tabs, the weapon name and the level row. Successful orders no longer send a Notify; the window shows the result. Refusals still do.
4. Small print: the 11-12 px texts are now 12-14. Endless spin tweens are cancelled on close, and 10 million gold or more is shortened so it stays off the X. The label is now "Habilidades", since weapons have two.
HELD UP: 40 random purchases and refines +1 to +10 cost what the button said; NaN, huge and junk arguments; old saves; 5 s of lag; resizing mid-blow; selling the weapon mid-blow. Kit.Busy was right after 8 other prompts, walking away and a trade. After 10 more openings, no render loops or pictures were left behind.
TESTS: blacksmith.mjs 169 passed, 0 failed, 0 not wired; trade.mjs 183/0; check.mjs ok (170 files). Looked at 844x390, 360x640 and 1280x720 (+7 celebration).
ALREADY WIRED by the server agent: Combat, Skill, Shop, Trade, Weapon and EnemySpawner. Do NOT run wire.py any more.
STILL TO INTEGRATE in Main.client.lua (the FORJAR tab cannot reach the recipes without line 2):
1. In PromptTriggered: `local names = { ShopPrompt = "Shop", GuildBoardPrompt = "Guild" }`
2. After `function Kit.ClosePanel() ... end`: `function Kit.OpenForge() if data and data.Class and not Kit.Trading then show("Forge") end end`
OPEN
- The window promises a new glow at +4, +7 and +10, but nothing in src/Client reads the "WeaponRefine" attribute yet. WeaponAura/WeaponGlow must, or the promise is false.
- Trade.client (line 167) and the shop in Main (line 561) still show plain BaseDamage. The server already sends Level and Refine in the trade entries; a +10 weapon should show them. The shop should show `WeaponPower.Damage(data, id)` for owned weapons and warn before selling an improved one.
- After 4 s without an answer the window says to try again. If the first order then arrives late, a retry buys a second time; each one is paid correctly.
- The e2e log ends "WITH ERRORS": the stand-in has no TextBox:ReleaseFocus (Trade.client line 389). It is not a game bug.
- Studio still needs to confirm real touch, scrolling and the frame rate with 12 weapon pictures. prints/ferreiro.png shows the older labels.
- Rerun: `node e2e.mjs e2e.lua out.png --nohero` in C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/blacksmith (about 2.5 min).