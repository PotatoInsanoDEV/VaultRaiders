ALTAR DAS RUNAS: place and window finished and checked offline only (nothing was run in Studio).

FILES
- New: src/Client/Arena/Town/Altar.lua, src/Client/SkillAltar.client.lua, tools/preview/scenes/altar.lua, prints/altar_cidade.png, prints/altar_janela.png
- Mine, edited: src/Shared/CityPlan.lua (plaza at (45,0,-26), street, CityPlan.Altar), src/Server/World/CityBuilder.lua (buildAltar, prompt "SkillAltarPrompt"), src/Client/Arena/City.lua ("Altar" in Areas)
- NOT mine, edited: src/Client/HeroArt.lua, two added functions: HeroArt.arm(class, weapon, wanted) and HeroArt.weapon(parent, class, weapon, lean, ready). Blacksmith.client.lua now uses HeroArt.weapon too, so do not remove it.
- Moved in the city to make room: Cobalt stall to (56.5,-10.5), crates to (36,-40.5), one lamp to polar(322,28.5), Lilac tree to (53,-16.5), bed to (30.5,-43); bed at (56,-12) removed.

WINDOW: list, two slots with turning weapon + SkillCard, VER (Showcase.open), arrows carrying the two skills, price, 0.7 s hold button. After a swap: exchange animation, then "TROCAR DE VOLTA". With fewer than two weapons it shows Loja / Forja / Portais with example weapons.

VERIFIED
- check.mjs: 6 Luau files ok. The scene file only gets "unknown global" notes for the preview globals.
- Place (run.mjs): spawn, near, aerial, forge, back, side; all 4 classes on the pedestals; ART=no plain look. Full city about 380 client parts and 205k triangles baked (before: 335 and 194k).
- Window (gui.mjs): 1280x720, 844x390 and 390x844, in a mix of classes and modes, not every combination. No overflow lines in the final pictures.
- Scripted: a short press does not send; without an answer the button comes back after 4 s; closes on distance, death, shop prompt, portal prompt and trade; hides behind Showcase and returns; falls back to the "two weapons" page if a weapon is lost. Kit.Busy was right in each case.
- The swap pictures use a faked UpdateInventory. Window and real SkillAltarService were not run together. combat.mjs 1810/0 and trade.mjs 158/0 failed; trade.mjs includes altar rules.

NOT DONE / KNOWN
- No keeper NPC (optional). On 390x844 the last number of long facts in the compact SkillCard ("Dano 44 x7 • 13s") touches the card edge; that is in SkillCard.lua, not mine.
- VER was checked only for the Showcase interface (gui.mjs does not draw its 3D stage).

STUDIO TEST
1. Prompt appears and is reachable; walk around the disc, pedestals and monoliths (collisions), and around the moved stall, tree and lamp.
2. Real swap: gold falls, Q skill changes if the equipped weapon was used, still there after rejoining.
3. Hold button with touch, mouse (leaving the button cancels) and gamepad; VER, then VOLTAR returns to the window.
4. Frame rate near the altar on a phone; pedestal weapons change after changing class.