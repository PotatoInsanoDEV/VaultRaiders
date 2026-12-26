// node tools/preview/passives.mjs   the passive tree on the real services, with and without VIP: combat/passives.lua
import { Inst, service } from "./roblox.mjs";
Inst.prototype.$UserOwnsGamePassAsync = function (user, pass) { // the test puts the answer here: number of a user -> true, false or "error"
  const answer = this.attrs.get("Owner" + user); this.attrs.set("Asked", (this.attrs.get("Asked") || 0) + 1);
  if (answer === "error") throw new Error("HTTP 500"); return answer === true && pass === 777;
};
const market = service("MarketplaceService"); market.p.PromptGamePassPurchaseFinished = market.event("Finished");
process.argv[2] = "passives";
await import("./combat.mjs");
