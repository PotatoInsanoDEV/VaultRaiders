// node tools/preview/blacksmith.mjs   the real BlacksmithService with simulated players: combat/blacksmith.lua
process.argv[2] = "blacksmith";
await import("./combat.mjs");
