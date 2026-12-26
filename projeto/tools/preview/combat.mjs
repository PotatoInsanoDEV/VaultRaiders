// node tools/preview/combat.mjs                         rules and timing of the real CombatService
// node tools/preview/combat.mjs rules "aim"             only the tests with this word in their name
// node tools/preview/combat.mjs balance [runs] [class]  a new player of each class against waves 1 to 4
// node tools/preview/combat.mjs skills [class]          every weapon skill on one boss and on a crowd
// Without a word or a class the work is shared by up to three processes.
// node tools/preview/combat.mjs loot            drops, shop, forge and events; `loot 0` = hours until the first good weapons
// (trade.mjs runs combat/trade.lua through this file)
// Runs the server scripts in the offline stand-in, on its simulated clock.
import fs from "node:fs"; import path from "node:path"; import { spawn as launch } from "node:child_process";
import { boot, runScene, step, sim, service, workspace, spawn, Inst, LuaTable, CFrame, Vector3, ROOT, T } from "./roblox.mjs";
const [mode = "rules", ...rest] = process.argv.slice(2), CLASSES = ["Warrior", "Mage", "Archer", "Tank"];
const runs = rest.find(a => /^\d+$/.test(a)) ?? "8", only = rest.find(a => !/^\d+$/.test(a)) ?? "";

const shares = only ? undefined : { rules: ["1/6", "2/6", "3/6", "4/6", "5/6", "6/6"], balance: CLASSES, skills: CLASSES }[mode];
if (shares) {
  const waiting = [...shares]; let worst = 0;
  const work = async () => {
    for (let share; (share = waiting.shift());) await new Promise(done => {
      const child = launch(process.execPath, [path.join(import.meta.dirname, "combat.mjs"), mode, runs, share]); let text = "";
      child.stdout.on("data", d => { text += d; }); child.stderr.on("data", d => { text += d; });
      child.on("close", code => { process.stdout.write(text); worst = Math.max(worst, code ?? 1); done(); });
    });
  };
  await Promise.all([work(), work(), work()]); process.exit(worst);
}

// ---------------------------------------------------------------- what a server has and the pictures do not need
const proto = Inst.prototype, players = service("Players"), sent = {}; // [remote name] = messages, the oldest first
const write = proto.write;
proto.write = function (k, v) {
  if (this.ClassName !== "Humanoid" || (k !== "Health" && k !== "MaxHealth")) return write.call(this, k, v);
  if (k === "MaxHealth") { write.call(this, k, v); if (this.p.Health > v) this.write("Health", v); return; }
  const before = this.p.Health; write.call(this, k, Math.max(0, Math.min(v, this.p.MaxHealth)));
  if (before > 0 && this.p.Health <= 0) this.event("Died").fire();
};
proto.$TakeDamage = function (n) { this.write("Health", this.p.Health - n); };
proto.$MoveTo = function (at) { this.goal = at; };
proto.$SetNetworkOwner = proto.$BindToClose = () => {};
proto.$UserOwnsGamePassAsync ??= () => false; // passives.mjs brings its own shop
const market = service("MarketplaceService"); market.p.PromptGamePassPurchaseFinished ??= market.event("Finished");
proto.$FireClient = function (player, ...a) { (sent[this.p.Name] ??= []).push({ to: player, a, at: sim.now }); };
proto.$FireAllClients = function (...a) { (sent[this.p.Name] ??= []).push({ a, at: sim.now }); this.event("OnClientEvent").fire(...a); };
proto.$LoadCharacter = function () {
  this.p.Character?.$Destroy();
  const body = new Inst("Model"), root = new Inst("Part"); body.p.Name = this.p.Name;
  Object.assign(root.p, { Name: "HumanoidRootPart", Size: new Vector3(2, 2, 1), CFrame: new CFrame(0, 3, 0) }); root.setParent(body); body.p.PrimaryPart = root;
  new Inst("Humanoid").setParent(body); this.p.Character = body; body.setParent(workspace); this.event("CharacterAdded").fire(body);
};

// Humanoids walk to their goal in a straight line; monsters keep out of each other.
function walk(dt) {
  const crowd = [];
  for (const model of workspace.kids) {
    const human = model.kids.find(c => c.ClassName === "Humanoid"), root = model.p.PrimaryPart; if (!human || !root || human.p.Health <= 0) continue;
    const at = root.p.CFrame, monster = model.attrs.has("Archetype");
    if (human.goal) {
      const way = new Vector3(human.goal.X - at.X, 0, human.goal.Z - at.Z), far = way.Magnitude;
      if (far > .05) root.p.CFrame = at.add(way.mul(Math.min(1, human.p.WalkSpeed * dt / far)));
    }
    if (monster) { for (const other of crowd) { const gap = root.p.CFrame.Position.sub(other.p.CFrame.Position), flat = new Vector3(gap.X, 0, gap.Z), d = flat.Magnitude; if (d > .01 && d < 4) root.p.CFrame = root.p.CFrame.add(flat.mul((4 - d) / d)); } crowd.push(root); }
  }
}

// ---------------------------------------------------------------- helpers of the Lua side
let ids = 100, forced;
const tools = {
  join: name => { const p = new Inst("Player"); p.p.Name = name; p.p.UserId = ++ids; p.setParent(players); players.event("PlayerAdded").fire(p); return p; },
  // `keepBody` leaves Player.Character set, the worst case for blows still on their way
  leave: (p, keepBody) => { players.event("PlayerRemoving").fire(p); const body = p.p.Character; p.setParent(undefined); if (!keepBody) { p.p.Character = undefined; body?.$Destroy(); } },
  send: (p, name, ...a) => { service("ReplicatedStorage").$FindFirstChild("Remotes").$FindFirstChild(name).event("OnServerEvent").fire(p, ...a); },
  sent: (name, from = 0) => T((sent[name] ?? []).slice(1 + (sent[name] ?? []).findLastIndex(s => s.at < from)).map(s => T([], [["to", s.to], ["at", s.at], ["args", T([...s.a])]]))),
  bare: model => { for (const d of model.all()) if (d !== model.p.PrimaryPart && d.ClassName !== "Humanoid") d.$Destroy(); return model; }, // no ornaments: much faster
  failed: () => sim.failed === true,
  say: text => { console.log(text); },
  // a test may put `loaded` in the place of math.random: every share it rolls is then the number given to dice()
  dice: v => { forced = v; }, loaded: (a, b) => { const r = Math.random(); return a === undefined ? forced ?? r : b === undefined ? 1 + Math.floor(r * a) : a + Math.floor(r * (b - a + 1)); },
  RUNS: Number(runs), ONLY: only,
};

function addScripts(dir, parent) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, e.name), s = new Inst(e.isDirectory() ? "Folder" : "ModuleScript"); // the Scripts too, so that a test can start one
    s.p.Name = e.name.replace(/(\.server)?\.lua$/, ""); s.setParent(parent); if (e.isDirectory()) addScripts(full, s); else s.source = full;
  }
}

const log = console.log, QUIET = /Lugar ainda não publicado|no drawings here/;
console.log = m => { if (!QUIET.test(m)) log(m); };
boot(); players.kids = []; // the picture player is not part of the test
const server = new Inst("Folder"); server.p.Name = "Server"; server.setParent(service("ServerScriptService")); addScripts(path.join(ROOT, "src/Server"), server);
const run = runScene(path.join(import.meta.dirname, "combat", mode + ".lua"), tools);
while (!run.done && sim.threads.size) { walk(sim.dt); step(); }
if (!run.done || !(run.result instanceof LuaTable)) { console.log("the test did not finish"); process.exit(1); }
const bad = run.result.get("failed") || sim.failed; console.log(run.result.get("summary") + (sim.failed ? "  WITH SCRIPT ERRORS" : "")); process.exit(bad ? 1 : 0);
