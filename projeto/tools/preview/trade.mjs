// node tools/preview/trade.mjs   two (and three) simulated players on the real TradeService: combat/trade.lua
process.argv[2] = "trade";
await import("./combat.mjs");
