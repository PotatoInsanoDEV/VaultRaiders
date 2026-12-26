BLACKSMITH WINDOW: finished and checked in the offline preview only, not in Studio.

Files (under RobloxTreasureQuest)
- src/Client/Blacksmith.client.lua (new)
- tools/preview/scenes/blacksmith.lua (new). Modes: Level, Refine, Cap, Peak, Poor, Strike, Most, Ignite, Awaken, Quick, Refused. Optional 2nd word = weapon, 3rd = refine.
- prints/ferreiro.png (level blow, refine, +10 celebration, three phone views)

Integration lines for Main.client.lua (I did not edit it)
1. In PromptTriggered, remove `ForgePrompt = "Forge"` from `names`: `local names = { ShopPrompt = "Shop", GuildBoardPrompt = "Guild" }`
2. After `function Kit.ClosePanel()`: `function Kit.OpenForge() if data and data.Class and not Kit.Trading then show("Forge") end end`
3. Optional way back from the recipes panel: a button that calls `Kit.OpenBlacksmith("Level")`. Tabs are "Level", "Refine", "Forge".
Without line 1 my window still wins, because it closes Main's panel. Without line 2 the FORJAR tab only shows a notice, so the recipes cannot be reached from the prompt.

Behaviour to know
- If gold or the cap allows fewer than 10 levels, the second button shows the real number ("+6") and sends "max". This matches BlacksmithService as I read it.
- Up to 5 quick clicks on +1 wait in line, one request at a time. Buttons unlock on a "warning" Notify, or after 4 s without an answer.
- "Where to find" is read from EnemyData, DungeonData and SpinData.

Verified
- check.mjs is ok. I looked at pictures at 1280x720, 1284x577, touch 844x390 and 390x844, plus 1024x768 and 360x640, and all four classes appear among them.
- Against a made-up server in the scene: 4 quick clicks sent 4 requests (level 12 to 16), and a refusal left the level unchanged.
- Closes on distance (also covers portals), trade, another station's prompt and death. Kit.Busy was right each time. The FORJAR hook was tested with a stub, and losing the selected weapon keeps the window open.

Open points
- Not run together with the real BlacksmithService. Real touch, scrolling and frame rate need a Studio test, especially the live 3D thumbnail per owned weapon.
- Each level also raises the server's "chegou ao nível" toast over the window. You may want to drop that text for single levels.
- For the Tank, the picture shows only the mace, not the shield (HeroArt.weapon works that way).
- No sounds: I found no sound assets in src.