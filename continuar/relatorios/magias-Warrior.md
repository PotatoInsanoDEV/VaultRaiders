STATUS: the 12 Warrior skills are drawn. Checked only in offline renders and an offline part count; nothing tested in real Studio.

FILES
- Changed: src/Client/SkillArt/Warrior.lua (only this source file; 16 own pieces, all named "warrior...").
- Contact sheet: C:/Users/gabri/AppData/Local/Claude-Data/claude_pzs8sxrjxfjjc/scratch-workspaces/347540a1-1237-4599-a506-10e52324c1bd/b533349b-4382-4781-afef-f5796be33c07/scratch-2026-12-25-f32c0e/RobloxTreasureQuest/prints/habilidades_warrior.png (1600x870, 4 columns, table order; Iron, Knight and Flame from the side, the others from the caster's camera).

IDEAS: Rusty = quake with short fangs. Iron = ghost blade through air rings. Soldier = two wind belts. Knight = standing half moon with golden back, floor cut. Redcliff = crown of blood, drops fly back to his chest. Frost = snowflake, 3 crystal waves, cage that breaks. Flame = comet and two walls of fire. Storm = lightning chain, a giant bolt sign on each prey. Void = tear in the air that slams shut. Solar = falling sun, blades of light, pillar. Dragon = dragon rises beside him and breathes over the road. Celestial = sky circle, 20 star swords, a giant one on the last tick.

VERIFIED
- check.mjs ok on the file. All 12 rendered and looked at, 3-6 moments each; I made small later trims (streaks, slabs, times), and after them most skills were seen again only in the one frame of the sheet.
- Awakened: Dragon, Celestial and Redcliff rendered; Celestial's cuts were made smaller afterwards and not rendered awakened again.
- Played without a character, quiet, full detail: no errors, no parts left. Peak visible parts / seconds until the end after the last hit: Rusty 29/1.19, Iron 20/0.84, Soldier 9/0.29, Knight 36/1.11, Redcliff 28/1.19, Frost 41/1.24, Flame 41/1.24, Storm 81/1.09, Void 47/0.87, Solar 74/1.39, Dragon 76/0.89, Celestial 78/1.29.
- Six of the heavier-looking pieces measured; largest is warriorCrown, 8748 triangles.

OVER THE TARGETS: Rusty peaks at 29 (goal 25), Dragon 76 and Celestial 78 (goal 60); means are 50 and 45. Solar ends 0.2 s late. To cut more: streaks in `strike`, `each` in CelestialEdge.

NOT DONE / NOT CHECKED: awakened casts of the other 9; Storm with no monster aimed was counted but not looked at; cast.stop in the middle; reduced detail for other players. The Warrior's second skills now in WeaponSkills (e.g. "Corte do Inverno", "Passo do Nada") are not in this file.

STUDIO TEST: (1) Dragon neck at the left edge of the caster's screen, mainly on a phone and with the camera zoomed in. (2) Frost and Redcliff near the camera: big shapes at the bottom of the screen. (3) Iron and Flame stopped by a wall: cut and fire walls follow the real distance, but the hit bursts are still spread over the full Range. (4) Frame rate of Storm, Dragon and Celestial with several players.