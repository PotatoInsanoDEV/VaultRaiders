STATUS: all 5 parts are written and render well offline. Nothing has run in Studio yet.
NEW (src/Client): SkillCard.lua, SkillIcons.lua (48 skill icons, 10 element marks), Showcase.lua, ShowStage.lua (stage, dummies, damage numbers), SkinLook.lua (skin look taken out of SkinAura, shared with Showcase).
CHANGED, mine: Main.client (shop, forge and look rows with skill line and VER; mirror with skill card; new-weapon toast), Spin.client (a picture per skin, VER AO VIVO, touchable wheel prizes, result screens), SkillBar.client, HudKit, HeroArt, ClassSelect, Trade.client, SkinAura.client.
CHANGED, not mine (small): Arena/Mood.lua (Mood.current()), tools/preview/gui.mjs (--world, GetGuiInset stub), tools/preview/README.md, scenes/arena.lua (guard for the removed ClassData Ability). Scenes: new skill_icons, skill_card, showcase; extended shop, spin, play, select, trade.
Q button: icon and element light from attribute WeaponSkill, cooldown from skill.Cooldown, pulse plus card for 3.5 s when the skill changes. Hover (0.25 s) or hold (0.4 s) shows the card; holding does not cast.
Class screen: shows the starting weapon's skill with VER; hats no longer reach the title at 1284x577.
Trade: weapon rows show the skill that travels with the weapon (entry.Skill).
PRINTS: C:/Users/gabri/AppData/Local/Claude-Data/claude_pzs8sxrjxfjjc/scratch-workspaces/347540a1-1237-4599-a506-10e52324c1bd/b533349b-4382-4781-afef-f5796be33c07/scratch-2026-12-25-f32c0e/RobloxTreasureQuest/prints/previa_loja.png, previa_capsulas.png, previa_demonstracao.png (same folder).
VERIFIED: check.mjs ok on the 14 client files. Looked at renders of shop, HUD with toast, class screen and Showcase at 1280x720, 1284x577, touch 844x390 and 390x844; forge at 1284x577 and 390x844; capsules at 1280x720, 844x390, 390x844; wheel and prize card at three sizes; trade at 1280x720 and 844x390.
VERIFIED: Showcase seen with all 4 classes, about 10 of 48 skills, plus weapon and skin modes. close() called by script gives back camera type and class screen and removes its GUI; only effect pool folders stay (SkillShapes, EnergyLocal, VfxLocal).
NOT TESTED: hover/hold on Q (no input offline); Showcase closing by death, damage, respawn or straying; the CORRIDA camera fix (not re-rendered); weapon rows in the trade bag column (only the "VOCÊ RECEBE" one was seen); trade at 390x844; performance on a real phone.
KNOWN: upright phone has no mirror in the shop (no room), so VER is the preview there. Small secondary text in the trade window is still 12 px.
STUDIO TEST:
1. VER from shop, forge, capsules, result and class screen; leave with VOLTAR, by dying and by taking damage: camera, controls, prompts and HUD must come back.
2. Swap a skill at the altar and equip another weapon: Q must change icon, pulse and use the new cooldown.
3. On a phone: tap Q casts, hold Q only shows the card, letting go does not cast.
4. Capsule panel: the 8 skin portraits are baked one at a time; watch memory and stutter on first opening.
5. Showcase: Dash and Chain skills, hero joints on the anchored rig, Highlight count (about 31 max), lighting back to normal after closing.
6. New weapon in battle: toast with icon and skill name; trade a weapon with a swapped skill and compare the skill shown on both sides.