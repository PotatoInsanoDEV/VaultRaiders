MIRA: aim, floor marks, crosshair and hold-to-attack are written; they need the SkillBar and Main edits below. Not tried in Studio.
Root: C:/Users/gabri/AppData/Local/Claude-Data/claude_pzs8sxrjxfjjc/scratch-workspaces/347540a1-1237-4599-a506-10e52324c1bd/b533349b-4382-4781-afef-f5796be33c07/scratch-2026-12-25-f32c0e/RobloxTreasureQuest
NEW (no other project file touched): src/Client/Aim.lua, src/Client/AimMarks.client.lua, src/Client/Attack.client.lua, tools/preview/scenes/aim.lua, prints/mira.png
**Main.client.lua**
- Delete lines 811-845: `enemyFrom`, `enemyAt` and the whole `UserInputService.InputBegan:Connect(...)` that fires RequestAttack. Keep the `UserInputService` local (`touch` uses it).
- Lines 868-869, texts: "Segure o botão de ataque para bater. Segure um poder e arraste para mirar." / "Segure o clique para atacar. Segure Q, C ou R para mirar e solte para usar; F desperta."
**SkillBar.client.lua** (it has NO second slot yet; its owner must create one, called `second` here)
- Top: `local Aim = require(script.Parent:WaitForChild("Aim"))`
- Delete `useAbility`, `useUltimate`, `lastAbility`, and the two lines `ability.button.Activated:Connect(useAbility)` and `ultimate.button.Activated:Connect(useUltimate)`. Put instead:
  `Aim.button(ability.button, "First") Aim.button(second.button, "Second") Aim.button(ultimate.button, "Ultimate")`
- `local KEYS = { [Enum.KeyCode.F] = useAwakening }`
- `local AIMED = { [Enum.KeyCode.Q] = "First", [Enum.KeyCode.C] = "Second", [Enum.KeyCode.R] = "Ultimate" }`
- In the existing InputBegan: `if AIMED[input.KeyCode] and not processed and shownClass then Aim.press(AIMED[input.KeyCode]) end`
- New: `UserInputService.InputEnded:Connect(function(input) if AIMED[input.KeyCode] then Aim.release(AIMED[input.KeyCode]) end end)`
- Delete the `if touch then` branch that calls `rest(0.4)` (card on hold clashes with hold-to-aim) and `ability.told`; keep the mouse hover card.
- Notify now brings `(text, kind, seconds)`: use `seconds` as the cooldown, handle kind "ability2" and the refusal "Segunda habilidade em recarga (Ns)". Aim listens to Notify itself, so it needs no call.
- New buttons must be TextButtons directly in "VaultSkillBar": the attack button looks for a free place around them.
**HeroAnimator.client.lua:31** reads only `WeaponSkill`; the second skill needs `WeaponSkill2`.
VERIFIED offline: check.mjs ok on the 3 client files. 45 of 45 checks pass (clamp, ray/projection from 4 camera angles, circle, lane, Volley/Chain order, target choice, drag, cancel, release, turning the hero, cooldown, third-cast size). I matched Aim by reading the current CombatService/SkillService: monster bodies count, range does not grow with passives except Chain/Volley, ultimates do not grow.
RENDERED and viewed: Blast, Line, Dash with ghost, Chain, Volley, Archer ultimate, Buff with and without Party, Nova, idle mark, drag-back, cast burst, stepped floor, phone 844x390 and 390x844. In mira.png the idle tile, and outside it the Nova, drag-back and cast shots, predate the final target-rule alignment.
NOT VERIFIED: real mouse, touch or gamepad input; right-click cancel; the hold-to-attack loop and its requests; cursor hiding; frame rate; flicker in motion; first-person and top views as pictures; Rain, Vortex, Spin, Ward and the other ultimates as pictures; phone layout with a second skill button.
PREVIEW: I rendered with a patched copy of gui.mjs, C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/mira/gui2.mjs. It adds src/Server to ServerScriptService and sets camera.ViewportSize to --size. The stock gui.mjs lacks both, so scenes/aim.lua will not reproduce the arena shots until they are added. MODE=test works with the stock run.mjs.
OPEN: large areas (Archer ultimate, Party) still tint much of the floor; judge that in Studio. The attribute SkillReach keeps the size of the last cast, so other clients should not use it to predict the next one (Aim counts casts itself).