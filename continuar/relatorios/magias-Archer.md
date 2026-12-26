STATUS: all 12 Archer skills are drawn. Nothing was tested in real Studio.

FILES
- src/Client/SkillArt/Archer.lua, the only source file changed. Its 24 own piece names all start with "archer". Kit, SkillFx and everything else are untouched.
- Contact sheet, 1600x900 with names: C:/Users/gabri/AppData/Local/Claude-Data/claude_pzs8sxrjxfjjc/scratch-workspaces/347540a1-1237-4599-a506-10e52324c1bd/b533349b-4382-4781-afef-f5796be33c07/scratch-2026-12-25-f32c0e/RobloxTreasureQuest/prints/habilidades_archer.png. It was rendered before a last cut of triangles in the dragon body and the cloud. I looked at the new pieces only on their own; they look the same, a little simpler.
- Original file and test scenes: C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/skill_archer

THE SKILLS
- Common: RustySword redone as five steel arrows that fall and stay planted (the hawks are gone, so only the falcon skill has a bird). IronSword is a drill arrow with air rings. SoldierSword bursts into steel splinters that stick in the floor.
- Rare: sapphire falcon that strikes each monster and rises; giant bat, then small bats carry the blood home; snow crystal and an ice block with the arrow frozen in it.
- Epic: phoenix that burns the line and climbs; ring of thunder clouds dropping lightning arrows.
- Legendary: 3D eye with lids that open, pupil jolting on every tick, small eyes around it; sun seal in the sky, pillar of light and a giant arrow.
- Mythic: nine winged dragons that hunt, bite and climb in a spiral; flowing star river with planets, running into a galaxy.

VERIFIED (offline preview only)
- check.mjs is ok. I looked at every skill over several moments, from behind the hero and/or from the side.
- Ran all 12 without a character and as a distant awakened hero (detail 0), plus repeated targets before the last part-count trims: no errors. All end within about 1.25 s of the last hit, except a few eye and sun bits just after.
- Awakened casts were looked at only for DragonFury and CelestialEdge.
- Peak visible parts at full detail: Common 29-35, Rare 24-41, Epic 37-66, Legendary 44-68, CelestialEdge 46, DragonFury 97 (nine different targets). Common, DragonFury and some Epic/Legendary are over your targets of 25 and 60; most of the excess is short-lived impact pieces. Distant casts show 11-55.
- Largest mesh of the 17 counted: the cloud, 10,692 triangles.

NOT DONE / NOT CHECKED: cast.stop on these skills, and how they look inside the Showcase.

STUDIO TEST: (1) DragonFury with nine monsters on a phone. (2) First cast after changing weapon: CelestialEdge bakes four river drawings, DragonFury the dragon. (3) River flicker: it swaps drawings every 0.045 s. (4) Vertical falls (storm arrows, sun pillar): check their orientation. (5) CelestialEdge near walls or a low ceiling: the galaxy sits 69 studs ahead and 25 up, so it may clip. (6) Stand under the galaxy or sun seal: they should turn to the camera and fade when close; this was added after the renders that showed the problem and not re-rendered from there.
