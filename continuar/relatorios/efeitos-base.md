STATUS: the base is finished; the four class agents can start. `check.mjs` is ok on all 155 files. Nothing was tested in real Studio.

FILES
- New: src/Client/SkillArt/Kit.lua, SkillArt/{Warrior,Mage,Archer,Tank}.lua (only RustySword in each), src/Client/SkillFx.lua, src/Client/SkillCasts.client.lua, tools/preview/scenes/skill.lua.
- Changed: Vfx.client.lua (basic blows and damage numbers only, now drawing through the Kit), Heroes/Motion.lua, HeroAnimator.client.lua. Outside my list: scenes vfx, motion, tank_views ("Ability" is gone) and the preview README.
- Originals: C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/skillbase/backup

FOR THE CLASS AGENTS (read the Kit.lua header first: example, cast fields, pieces, effects)
- Entry: `Skills.<id> = { energy = {Energy groups}, pieces = {Kit pieces}, play = function(cast) end }`. Own piece: `Art.draw(name, paint, {flat, solid})`; names are global, so prefix them with the class.
- Time with `cast.at(sec, f)` and `cast.hits(f, lead)`, never wait. Chain and Volley damage all lands at Contact (no Interval in the table), so keep jumps fast (Art.chain steps 0.03 s). Use `Art.preys(cast, count)` for targets.
- Effects: beam, breath, fall, bolt, chain, vortex, freeze, sun, dragon, blaze, fangs (kind "ice" too), rune, dome, blow, slash, thunder. For the camera use Art.shake/Art.thunder, not VfxKit (they respect quiet).
- Skills with no entry, or whose drawing errors, get a simple effect by Kind and element.
- Render: `node tools/preview/run.mjs tools/preview/scenes/skill.lua out.png --size 340x240 --columns 3 CLASS=Mage WEAPON=FrostFang VIEW=side` (25-60 s).

FOR THE SHOWCASE AGENT
- `SkillFx.play(...)` returns the cast; `cast.stop()` ends Kit pieces and later steps, but Energy effects already started finish alone. options = { quiet, drop = studs from origin to floor, default 2.8 }. `SkillFx.prepare` yields; Energy groups bake in the background.
- Pose: `Motion.act(class, "Skill"..Move, t, base, Motion.hold(skill))`. The Showcase must move its own hero in a Dash (Art.DASH_LEAD, Art.DASH_TIME).

VERIFIED by offline renders I looked at: the four RustySword skills; fallbacks for Dash, Vortex, Rain, Chain, Nova, Line and Spin; statuses (ice block, stars, flames, frost); play without a character on a far stage; cast.stop; fallback after an immediate and a delayed error. Warrior blow 3 looks the same as before; Archer 3, Tank 2 and Mage 1 render well but had no "before" picture. Damage numbers: code unchanged, not rendered.

NOT DONE / NOT CHECKED: the other 44 drawings (class agents). Not rendered: Blast, Volley and Ward fallbacks, awakened casts, final Warrior SkillCast and Archer SkillRaise poses after small angle fixes. Moves no skill uses (e.g. Mage Slam) reuse the nearest pose. Ultimate.client still has its own copies of line/circle/strand (not my file).

STUDIO TEST: (1) Dash against the arena's invisible walls (measured by hand from "WallSegment", since rays miss them), pillars, city walls and edges: the preview never exercised that code. (2) Dash as seen by a second player. (3) First cast right after changing weapon, on a phone (baking time). (4) Stunned is a plain boolean, so the ice block appears only near an Ice skill cast about 1 s before; otherwise stars.