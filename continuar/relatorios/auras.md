WEAPON AURAS: code finished and checked in the offline preview only. Nothing has run in Roblox Studio yet.
Root: C:/Users/gabri/AppData/Local/Claude-Data/claude_pzs8sxrjxfjjc/scratch-workspaces/347540a1-1237-4599-a506-10e52324c1bd/b533349b-4382-4781-afef-f5796be33c07/scratch-2026-12-25-f32c0e/RobloxTreasureQuest
FILES (relative to the root)
- New: src/Client/WeaponAura.lua, src/Client/WeaponGlow.client.lua, tools/preview/scenes/auras.lua and auras_hero.lua, prints/auras_armas.png (all 48: Warrior, Mage, Archer, Tank; two rows each, weakest to strongest).
- New, not in the brief: src/Client/Auras/Halo.lua (flame/smoke outlines) and Pieces.lua (dragon, runes, stars, swoosh...).
- Edited: src/Client/Heroes/Arsenal.lua (Arsenal.drawing(class, id); tier 3+ light named "WeaponLight"), tools/preview/README.md (2 lines). HeroDresser unchanged: its LookVersion signal was enough.
- HeroArt.lua (live=false) and Showcase.lua (live=true, mine=true) already call wear(); I did not edit them.
CHECKED
- check.mjs ok on my 5 source files plus HeroArt and Showcase. I looked at live renders of all 48 weapons.
- live=false: KnightBlade and tiers 3-5 for all classes (no FlameEdge), plus HeroArt portraits. Fixed a still lightning arc that crossed the Mage's and Archer's faces.
- Simulated client, Tank: 5 weapon changes, two quick changes in a row and hero removal left no ghost pieces. At 90 studs it is simplified, at 140 all hidden.
- Swoosh seen on Warrior Attack1/2, Mage and Tank SkillSlam. It is a baked curved mesh, not a Trail, because a Trail showed hard corners.
LIMITS / NOT CHECKED
- Archer has no visible swoosh: the bow does not swing, so the aura only flares up.
- The Warrior's swoosh crosses his face for a few frames in Attack1. In HeroArt's Archer pose the bow itself is close to the face (that pose is not mine).
- StormCleaver arcs flicker, so the final sheet caught it between arcs. They do show in earlier renders.
- Not checked: several players at once, the reduced version for other players, Showcase with the aura, an idle Tank after the last outline change, commons and other rares in live=false.
STUDIO TEST
- Delay the first time each weapon appears: a class's 12 weapons bake about 100k-170k triangles in total. This is the main phone risk; memory and FPS are unmeasured.
- Neon and bloom: SolarBrand, CelestialEdge and FrostFang may look too white.
- Free pieces (dragon, orbit, runes) must stay on the weapon while running. In Showcase, check that the flames follow the hand.
- Change weapons quickly, and view another player at about 50, 90 and 130 studs.