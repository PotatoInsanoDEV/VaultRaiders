// node e2e.mjs scene.lua out.png [gui options]: the real client AND the real server, with lag and copied tables
import fs from "node:fs"; import path from "node:path";
const P = "C:/Users/gabri/AppData/Local/Claude-Data/claude_pzs8sxrjxfjjc/scratch-workspaces/347540a1-1237-4599-a506-10e52324c1bd/b533349b-4382-4781-afef-f5796be33c07/scratch-2026-12-25-f32c0e/RobloxTreasureQuest";
const R = await import("file:///" + P + "/tools/preview/roblox.mjs");
const { Inst, LuaTable, service, sim, spawn } = R;
// Main with the two integration lines
const readReal = fs.readFileSync; fs.readFileSync = (f, ...a) => { let t = readReal(f, ...a); if (/Main\.client\.lua$/.test(String(f)) && typeof t === "string") { const n = t.replace('ForgePrompt = "Forge", ', "").replace(/(function Kit\.ClosePanel\(\)\r?\n\tshow\(nil\)\r?\nend)/, '$1\nfunction Kit.OpenForge()\n\tif data and data.Class and not Kit.Trading then\n\t\tshow("Forge")\n\tend\nend'); if (!process.env.PLAIN) { if (!n.includes("Kit.OpenForge")) throw new Error("integration lines do not fit"); t = n; } } return t; };
// Destroy as in Roblox: every descendant loses its Parent
const destroy = Inst.prototype.$Destroy; Inst.prototype.$Destroy = function () { const all = this.all(); destroy.call(this); for (const d of all) { d.parent = undefined; d.kids = []; } };
const copy = v => { if (!(v instanceof LuaTable)) return v; const t = new LuaTable(); t.arr = v.arr.map(copy); for (const [k, x] of v.map) t.map.set(k, copy(x)); return t; };
const lag = () => service("ReplicatedStorage").attrs.get("Lag") ?? .05;
const post = f => { const at = sim.now + lag(); const go = function* () { yield { until: at }; f(); }; go.gen = true; spawn(go); };
Object.defineProperty(sim, "sent", { set() {}, get() {} });
Inst.prototype.$FireServer = function (...a) { a = a.map(copy); post(() => this.event("OnServerEvent").fire(service("Players").p.LocalPlayer, ...a)); };
Inst.prototype.$FireClient = function (p, ...a) { if (p !== service("Players").p.LocalPlayer) return; a = a.map(copy); post(() => this.event("OnClientEvent").fire(...a)); };
Inst.prototype.$Loops = () => service("RunService").event("RenderStepped").list.length;
Inst.prototype.$Tweens = () => sim.tweens.size;
Inst.prototype.$FromClient = function (...a) { this.event("OnServerEvent").fire(service("Players").p.LocalPlayer, ...a); };
Inst.prototype.$BindToClose = Inst.prototype.$SetNetworkOwner = () => {};
Inst.prototype.$UserOwnsGamePassAsync = () => false;
Inst.prototype.$GetDataStore = function () { throw new Error("no store"); };
const market = service("MarketplaceService"); market.p.PromptGamePassPurchaseFinished = market.event("Finished");
const add = (dir, parent) => { for (const e of fs.readdirSync(dir, { withFileTypes: true })) { const s = new Inst(e.isDirectory() ? "Folder" : "ModuleScript"); s.p.Name = e.name.replace(/(\.server)?\.lua$/, ""); s.setParent(parent); const full = path.join(dir, e.name); if (e.isDirectory()) add(full, s); else s.source = full; } };
const server = new Inst("Folder"); server.p.Name = "Server"; server.setParent(service("ServerScriptService")); add(P + "/src/Server", server);
await import("file:///C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/blacksmith/gui_long.mjs");
