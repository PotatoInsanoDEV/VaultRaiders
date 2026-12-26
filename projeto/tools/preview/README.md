# Offline preview

`node tools/preview/check.mjs [files]`: syntax and undefined-global check of the Luau sources.

`node tools/preview/run.mjs <scene.lua> <out.png> [--size 480x480] [--columns 3] [--jobs 2] [NAME=value ...]`
runs a client script in a stand-in for Roblox and draws it. The scene may yield and returns
`{ shots = { { from = Vector3, to = Vector3, fov = 40, time = 0 }, ... } }` (`time` = seconds after it
returned, so one effect can be drawn at several moments), or `{ image = canvas:image() }` for a painted texture.

Extra globals inside a scene: `module("Body")` requires a client ModuleScript by name, `client("Vfx")`
runs a LocalScript, `character(class, floorCFrame, attributes)` adds a player character,
`fire("PlayVFX", ...)` raises a remote on the client. `CLASS`, `SKIN`, `WEAPON`, `MODE`, `FRONT` come from the command line.

`node tools/preview/gui.mjs <scene.lua> <out.png> [--size 1280x720] [--touch] [--time 0,1.5] [--class Mage] [--mode "..."]`
`--world` also draws the workspace behind the GUI, e.g. `scenes/showcase.lua --world --mode "skill:VoidReaper:0.9"`.
draws the ScreenGuis (and heroes in ViewportFrames) of a scene, one picture per time. Scenes for it: `shop`, `spin`,
`portraits`, `prizes`, `hud_prizes`. They can change the save through `DATA` and answer remotes through `DATA.Replies`.

`node tools/preview/combat.mjs`: rules test of the real server combat on a simulated clock;
`combat.mjs balance 80` plays waves 1-4 with bots of every class; `combat.mjs skills` compares the 48 weapon skills.
`node tools/preview/trade.mjs`: the real TradeService with two simulated players (rules, races, abuse).
`node tools/preview/blacksmith.mjs`: levels and refines on the real BlacksmithService; also names the services that do not use it yet.
`scenes/play.lua` is the HUD in a fight, `scenes/trade.lua` the trade window, `scenes/select.lua` the class
screen (with `--noclass`); add `--touch --size 844x390` for a phone.

`scenes/city.lua` is the lobby with the real server builders: VIEW=spawn,shop,aerial,... or all, CLASS=Mage,
ONLY=Market builds one area besides ground and sky, LABELS=no, INFO=yes counts the parts, ART=no shows the plain look.

`scenes/folk.lua` is the row of townsfolk, `scenes/folk_town.lua` shows them at their places (ART=yes with the art),
`scenes/bubble.lua` their speech bubble.

Billboard and SurfaceGui (Front face) letters are drawn with another bold font: they show place and size only.
It is an approximation: no ScreenGui in run.mjs, no physics, simple light. Studio has the last word.

`scenes/skill.lua` is one weapon skill against three dummies: CLASS=Mage WEAPON=FrostFang [VIEW=side] [TIMES=0.3,0.6];
PIECE=dragon draws one piece of `src/Client/SkillArt/Kit.lua` alone (SCALE, ZOOM, HIGH). `scenes/motion.lua` MODE=SkillSpin shows a pose.

`scenes/auras.lua`: the 12 weapons of CLASS with their aura (MODE=still as in the shop, FRONT=back|edge, WEAPON=Id,Id).
`scenes/auras_hero.lua`: one hero wearing it in the game, or the swoosh of a move with MODE=Attack1|SkillSlam...
