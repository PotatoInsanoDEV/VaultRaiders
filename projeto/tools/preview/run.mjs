// node tools/preview/run.mjs <scene.lua> <out.png> [--size 640x640] [--columns 3] [--ss 1]
// The scene is a client script that may yield. It returns either
//   { shots = { { from = Vector3, to = Vector3, fov = 40, time = 0 }, ... } }  (time = seconds after the scene returns)
// The shots are shared between --jobs processes (default 2).
// or { image = canvas:image() } to look at a painted texture.
import { boot, runScene, step, sim, workspace, LuaTable, Vector3, report, addTree, folder, service, ROOT } from "./roblox.mjs"; import { render, sheet, png, imageOf } from "./render.mjs";
import { spawn } from "node:child_process"; import fs from "node:fs"; import os from "node:os"; import path from "node:path";
const [scene, out, ...rest] = process.argv.slice(2); const opt = (n, d) => { const i = rest.indexOf("--" + n); return i < 0 ? d : rest[i + 1]; };
const [width, height] = opt("size", "640x640").split("x").map(Number), ss = Number(opt("ss", 2));
const only = opt("only"), jobs = only ? 1 : Number(opt("jobs", 2)), started = performance.now();
const dir = jobs > 1 ? fs.mkdtempSync(path.join(os.tmpdir(), "vr-preview-")) : out; // helpers leave their pictures here; this process is the first worker
const helpers = Array.from({ length: jobs - 1 }, (_, w) => new Promise(done => spawn(process.execPath, [process.argv[1], scene, dir, ...rest, "--only", `${w + 1}/${jobs}`], { stdio: ["ignore", "ignore", "inherit"] }).on("exit", done)));
boot(); addTree(path.join(ROOT, "src/Server"), folder("Server", service("ServerScriptService"))); // scenes may require the real builders
const vars = {}; rest.forEach((a, i) => { const m = /^([A-Z]+)=(.*)$/.exec(a); if (m) vars[m[1]] = m[2]; }); const run = runScene(scene, vars); const camera = workspace.p.CurrentCamera;
const limit = sim.now + 60; while (!run.done && !sim.failed && sim.now < limit) step();
if (!run.done || !(run.result instanceof LuaTable)) { console.log("the scene did not finish or returned nothing"); await Promise.all(helpers); if (jobs > 1) fs.rmSync(dir, { recursive: true }); process.exit(1); }
const image = run.result.get("image"), pictures = [];
if (image) { if (only) process.exit(0); pictures.push(imageOf(image)); }
else {
  const base = sim.now, shots = run.result.get("shots").arr.map((s, i) => ({ i, from: s.get("from"), to: s.get("to"), fov: s.get("fov") || 40, time: s.get("time") || 0 }));
  const [w, workers] = (only || `0/${jobs}`).split("/").map(Number), order = [...shots].sort((a, b) => a.time - b.time).filter((_, k) => k % workers === w);
  if (order[0]) camera.p.CFrame = look(order[0]);
  for (const s of order) { while (sim.now < base + s.time - 1e-9) step(); step(1e-4); pictures[s.i] = render(s, { width, height, ss }); if (only) fs.writeFileSync(path.join(out, s.i + ".raw"), pictures[s.i].px); }
  if (only) process.exit(sim.failed ? 1 : 0);
  if ((await Promise.all(helpers)).some(Boolean)) sim.failed = true;
  for (const s of shots) { const f = path.join(dir, s.i + ".raw"); if (!pictures[s.i] && fs.existsSync(f)) pictures[s.i] = { width, height, px: new Uint8Array(fs.readFileSync(f)) }; }
}
if (jobs > 1) { await Promise.all(helpers); fs.rmSync(dir, { recursive: true }); }
function look(s) { const z = s.from.sub(s.to).Unit, x = new Vector3(0, 1, 0).Cross(z).Unit, y = z.Cross(x); return new camera.p.CFrame.constructor(s.from.X, s.from.Y, s.from.Z, [x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z]); }
const meshes = [...workspace.walk()].filter(d => d.geometry), placed = meshes.reduce((sum, d) => sum + d.geometry.count, 0);
png(sheet(pictures.filter(Boolean), Number(opt("columns", 0))), out); console.log(`${out}  ${pictures.length} picture(s), ${sim.triangles || 0} mesh triangles baked, ${placed} placed in ${meshes.length} parts, ${Math.round(performance.now() - started)} ms${sim.failed ? "  WITH ERRORS" : ""}`); process.exit(sim.failed ? 1 : 0);
