// Offline stand-in for the parts of the Roblox engine the client visuals use:
// value types, instances, joints, tweens, tasks and events on a simulated clock.
import fs from "node:fs"; import path from "node:path"; import vm from "node:vm";
import { compile } from "./luau.mjs"; import { GLOBALS } from "./globals.mjs";

export const ROOT = path.resolve(import.meta.dirname, "../..");
const err = m => { throw new Error(m); };
const num = (v, d = 0) => v === undefined ? d : typeof v === "number" ? v : typeof v === "string" && v.trim() !== "" && !isNaN(v) ? Number(v) : err(`number expected, got ${typeName(v)}`);

// ------------------------------------------------------------------ value types
export class Vector3 {
  constructor(x, y, z) { this.X = x; this.Y = y; this.Z = z; }
  get Magnitude() { return Math.hypot(this.X, this.Y, this.Z); }
  get Unit() { const m = this.Magnitude; return new Vector3(this.X / m, this.Y / m, this.Z / m); }
  Dot(o) { return this.X * o.X + this.Y * o.Y + this.Z * o.Z; }
  Cross(o) { return new Vector3(this.Y * o.Z - this.Z * o.Y, this.Z * o.X - this.X * o.Z, this.X * o.Y - this.Y * o.X); }
  Lerp(o, t) { return new Vector3(this.X + (o.X - this.X) * t, this.Y + (o.Y - this.Y) * t, this.Z + (o.Z - this.Z) * t); }
  Min(o) { return new Vector3(Math.min(this.X, o.X), Math.min(this.Y, o.Y), Math.min(this.Z, o.Z)); }
  Max(o) { return new Vector3(Math.max(this.X, o.X), Math.max(this.Y, o.Y), Math.max(this.Z, o.Z)); }
  Abs() { return new Vector3(Math.abs(this.X), Math.abs(this.Y), Math.abs(this.Z)); }
  Angle(o) { return Math.acos(Math.max(-1, Math.min(1, this.Unit.Dot(o.Unit)))); }
  FuzzyEq(o, e = 1e-5) { return this.sub(o).Magnitude <= e; }
  add(o) { return new Vector3(this.X + o.X, this.Y + o.Y, this.Z + o.Z); }
  sub(o) { return new Vector3(this.X - o.X, this.Y - o.Y, this.Z - o.Z); }
  mul(o) { return typeof o === "number" ? new Vector3(this.X * o, this.Y * o, this.Z * o) : new Vector3(this.X * o.X, this.Y * o.Y, this.Z * o.Z); }
  div(o) { return typeof o === "number" ? new Vector3(this.X / o, this.Y / o, this.Z / o) : new Vector3(this.X / o.X, this.Y / o.Y, this.Z / o.Z); }
  neg() { return new Vector3(-this.X, -this.Y, -this.Z); }
  eq(o) { return o instanceof Vector3 && this.X === o.X && this.Y === o.Y && this.Z === o.Z; }
  toString() { return `${this.X}, ${this.Y}, ${this.Z}`; }
}
export class Vector2 {
  constructor(x, y) { this.X = x; this.Y = y; }
  get Magnitude() { return Math.hypot(this.X, this.Y); }
  get Unit() { const m = this.Magnitude; return new Vector2(this.X / m, this.Y / m); }
  Dot(o) { return this.X * o.X + this.Y * o.Y; } Cross(o) { return this.X * o.Y - this.Y * o.X; }
  Lerp(o, t) { return new Vector2(this.X + (o.X - this.X) * t, this.Y + (o.Y - this.Y) * t); }
  Min(o) { return new Vector2(Math.min(this.X, o.X), Math.min(this.Y, o.Y)); } Max(o) { return new Vector2(Math.max(this.X, o.X), Math.max(this.Y, o.Y)); }
  add(o) { return new Vector2(this.X + o.X, this.Y + o.Y); } sub(o) { return new Vector2(this.X - o.X, this.Y - o.Y); }
  mul(o) { return typeof o === "number" ? new Vector2(this.X * o, this.Y * o) : new Vector2(this.X * o.X, this.Y * o.Y); }
  div(o) { return typeof o === "number" ? new Vector2(this.X / o, this.Y / o) : new Vector2(this.X / o.X, this.Y / o.Y); }
  neg() { return new Vector2(-this.X, -this.Y); } eq(o) { return o instanceof Vector2 && this.X === o.X && this.Y === o.Y; }
  toString() { return `${this.X}, ${this.Y}`; }
}
export class Color3 {
  constructor(r, g, b) { this.R = r; this.G = g; this.B = b; }
  Lerp(o, t) { return new Color3(this.R + (o.R - this.R) * t, this.G + (o.G - this.G) * t, this.B + (o.B - this.B) * t); }
  ToHex() { return [this.R, this.G, this.B].map(v => Math.max(0, Math.min(255, Math.round(v * 255))).toString(16).padStart(2, "0")).join(""); }
  ToHSV() { const { R: r, G: g, B: b } = this, M = Math.max(r, g, b), m = Math.min(r, g, b), d = M - m; let h = 0; if (d) h = M === r ? ((g - b) / d + 6) % 6 : M === g ? (b - r) / d + 2 : (r - g) / d + 4; return [h / 6, M ? d / M : 0, M]; }
  eq(o) { return o instanceof Color3 && this.R === o.R && this.G === o.G && this.B === o.B; }
  toString() { return `${this.R}, ${this.G}, ${this.B}`; }
}
const I3 = [1, 0, 0, 0, 1, 0, 0, 0, 1];
export class CFrame {
  constructor(x = 0, y = 0, z = 0, r = I3) { this.X = x; this.Y = y; this.Z = z; this.r = r; }
  get Position() { return new Vector3(this.X, this.Y, this.Z); } get p() { return this.Position; }
  get Rotation() { return new CFrame(0, 0, 0, this.r); }
  get XVector() { const r = this.r; return new Vector3(r[0], r[3], r[6]); } get YVector() { const r = this.r; return new Vector3(r[1], r[4], r[7]); } get ZVector() { const r = this.r; return new Vector3(r[2], r[5], r[8]); }
  get RightVector() { return this.XVector; } get UpVector() { return this.YVector; } get LookVector() { return this.ZVector.neg(); }
  VectorToWorldSpace(v) { const r = this.r; return new Vector3(r[0] * v.X + r[1] * v.Y + r[2] * v.Z, r[3] * v.X + r[4] * v.Y + r[5] * v.Z, r[6] * v.X + r[7] * v.Y + r[8] * v.Z); }
  VectorToObjectSpace(v) { const r = this.r; return new Vector3(r[0] * v.X + r[3] * v.Y + r[6] * v.Z, r[1] * v.X + r[4] * v.Y + r[7] * v.Z, r[2] * v.X + r[5] * v.Y + r[8] * v.Z); }
  PointToWorldSpace(v) { return this.VectorToWorldSpace(v).add(this.Position); }
  PointToObjectSpace(v) { return this.VectorToObjectSpace(v.sub(this.Position)); }
  mul(o) {
    if (o instanceof Vector3) return this.PointToWorldSpace(o);
    if (!(o instanceof CFrame)) err("CFrame can only be multiplied by CFrame or Vector3");
    const a = this.r, b = o.r, r = new Array(9);
    for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) r[i * 3 + j] = a[i * 3] * b[j] + a[i * 3 + 1] * b[3 + j] + a[i * 3 + 2] * b[6 + j];
    const p = this.PointToWorldSpace(o.Position); return new CFrame(p.X, p.Y, p.Z, r);
  }
  add(v) { return new CFrame(this.X + v.X, this.Y + v.Y, this.Z + v.Z, this.r); } sub(v) { return this.add(v.neg()); }
  Inverse() { const r = this.r, t = [r[0], r[3], r[6], r[1], r[4], r[7], r[2], r[5], r[8]], p = new CFrame(0, 0, 0, t).VectorToWorldSpace(this.Position); return new CFrame(-p.X, -p.Y, -p.Z, t); }
  ToWorldSpace(o) { return this.mul(o); } ToObjectSpace(o) { return this.Inverse().mul(o); }
  GetComponents() { return [this.X, this.Y, this.Z, ...this.r]; }
  ToEulerAnglesXYZ() { const r = this.r; return [Math.atan2(-r[5], r[8]), Math.asin(Math.max(-1, Math.min(1, r[2]))), Math.atan2(-r[1], r[0])]; }
  ToEulerAnglesYXZ() { const r = this.r; return [Math.asin(Math.max(-1, Math.min(1, -r[5]))), Math.atan2(r[2], r[8]), Math.atan2(r[3], r[4])]; }
  ToOrientation() { return this.ToEulerAnglesYXZ(); }
  ToAxisAngle() { const r = this.r, a = Math.acos(Math.max(-1, Math.min(1, (r[0] + r[4] + r[8] - 1) / 2))); if (a < 1e-6) return [new Vector3(1, 0, 0), 0]; const v = new Vector3(r[7] - r[5], r[2] - r[6], r[3] - r[1]); return [v.Magnitude > 1e-6 ? v.Unit : new Vector3(0, 1, 0), a]; }
  Lerp(o, t) { const [axis, angle] = this.Rotation.Inverse().mul(o.Rotation).ToAxisAngle(); const p = this.Position.Lerp(o.Position, t); return new CFrame(p.X, p.Y, p.Z, this.Rotation.mul(axisAngle(axis, angle * t)).r); }
  Orthonormalize() { return this; }
  eq(o) { return o instanceof CFrame && this.GetComponents().every((v, i) => v === o.GetComponents()[i]); }
  toString() { return this.GetComponents().join(", "); }
}
function axisAngle(a, t) { a = a.Unit; const c = Math.cos(t), s = Math.sin(t), k = 1 - c, { X: x, Y: y, Z: z } = a; return new CFrame(0, 0, 0, [c + x * x * k, x * y * k - z * s, x * z * k + y * s, y * x * k + z * s, c + y * y * k, y * z * k - x * s, z * x * k - y * s, z * y * k + x * s, c + z * z * k]); }
const rx = a => axisAngle(new Vector3(1, 0, 0), a), ry = a => axisAngle(new Vector3(0, 1, 0), a), rz = a => axisAngle(new Vector3(0, 0, 1), a);
function basis(pos, x, y, z) { return new CFrame(pos.X, pos.Y, pos.Z, [x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z]); }
function lookAt(at, target, up = new Vector3(0, 1, 0)) {
  let z = at.sub(target); if (z.Magnitude < 1e-9) return new CFrame(at.X, at.Y, at.Z); z = z.Unit;
  let x = up.Cross(z); if (x.Magnitude < 1e-6) x = new Vector3(0, 0, z.Y > 0 ? -1 : 1).Cross(z); x = x.Unit; return basis(at, x, z.Cross(x), z);
}
class UDim { constructor(s = 0, o = 0) { this.Scale = s; this.Offset = o; } add(b) { return new UDim(this.Scale + b.Scale, this.Offset + b.Offset); } }
class UDim2 { constructor(x, y) { this.X = x; this.Y = y; } get Width() { return this.X; } get Height() { return this.Y; } add(b) { return new UDim2(this.X.add(b.X), this.Y.add(b.Y)); } Lerp(o, t) { const l = (a, b) => new UDim(a.Scale + (b.Scale - a.Scale) * t, a.Offset + (b.Offset - a.Offset) * t); return new UDim2(l(this.X, o.X), l(this.Y, o.Y)); } }
export class NumberSequence { constructor(k) { this.Keypoints = T(k); this.k = k; } at(t) { return sample(this.k, t, (a, b, f) => a + (b - a) * f); } }
export class ColorSequence { constructor(k) { this.Keypoints = T(k); this.k = k; } at(t) { return sample(this.k, t, (a, b, f) => a.Lerp(b, f)); } }
function sample(k, t, mix) { if (t <= k[0].Time) return k[0].Value; for (let i = 1; i < k.length; i++) if (t <= k[i].Time) return mix(k[i - 1].Value, k[i].Value, (t - k[i - 1].Time) / Math.max(1e-9, k[i].Time - k[i - 1].Time)); return k[k.length - 1].Value; }
class NumberRange { constructor(a, b = a) { this.Min = a; this.Max = b; } }
class Keypoint { constructor(t, v, e = 0) { this.Time = t; this.Value = v; this.Envelope = e; } }
class LuaRandom {
  constructor(seed) { this.s = (seed === undefined ? 12345 : Math.floor(seed)) >>> 0; }
  next() { this.s = (this.s + 0x6D2B79F5) >>> 0; let t = this.s; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }
  NextNumber(a = 0, b = 1) { return a + this.next() * (b - a); } NextInteger(a, b) { return a + Math.floor(this.next() * (b - a + 1)); }
  NextUnitVector() { const z = this.next() * 2 - 1, a = this.next() * Math.PI * 2, r = Math.sqrt(1 - z * z); return new Vector3(r * Math.cos(a), r * Math.sin(a), z); }
  Clone() { const r = new LuaRandom(0); r.s = this.s; return r; } Shuffle(t) { for (let i = t.arr.length - 1; i > 0; i--) { const j = Math.floor(this.next() * (i + 1)); [t.arr[i], t.arr[j]] = [t.arr[j], t.arr[i]]; } }
}
class Content { constructor(o, uri) { this.Object = o; this.Uri = uri; } }

// ------------------------------------------------------------------ Lua semantics
export class LuaTable {
  constructor() { this.arr = []; this.map = new Map(); this.meta = undefined; }
  get(k) { if (typeof k === "number") { const v = this.arr[k - 1]; if (v !== undefined) return v; } return this.map.get(k); }
  set(k, v) {
    if (typeof k === "number" && k >= 1 && k <= this.arr.length + 1 && Number.isInteger(k)) {
      if (k <= this.arr.length) { this.arr[k - 1] = v; if (v === undefined && k === this.arr.length) while (this.arr.length && this.arr[this.arr.length - 1] === undefined) this.arr.pop(); return; }
      if (v === undefined) { this.map.delete(k); return; }
      this.arr.push(v); this.map.delete(k); let n = k + 1; while (this.map.size && this.map.has(n)) { this.arr.push(this.map.get(n)); this.map.delete(n++); } return;
    }
    if (k === undefined || k !== k) err("table index is nil or NaN");
    if (v === undefined) this.map.delete(k); else this.map.set(k, v);
  }
}
export function T(arr = [], hash = [], tail) { const t = new LuaTable(); if (tail !== undefined) arr = arr.concat(M(tail)); while (arr.length && arr[arr.length - 1] === undefined) arr.pop(); t.arr = arr; for (const [k, v] of hash) t.set(k, v); return t; }
const F = v => Array.isArray(v) ? v[0] : v, M = v => Array.isArray(v) ? v : v === undefined ? [] : [v], B = v => v !== undefined && v !== false && v !== null;
let LINE = 0;
export function typeName(v) {
  if (v === undefined || v === null) return "nil"; if (typeof v === "object") { if (v instanceof LuaTable) return "table"; if (v instanceof Inst) return "Instance"; return v.enumType ? "EnumItem" : v.isSignal ? "RBXScriptSignal" : v.constructor.name.replace("Lua", ""); } return typeof v;
}
const bad = (op, a, b, line) => { LINE = line; err(`attempt to perform ${op} on ${typeName(a)} and ${typeName(b)}`); };
const arith = (op, js, f) => (a, b, line) => typeof a === "number" && typeof b === "number" ? f(a, b) : a !== undefined && a !== null && typeof a === "object" && a[js] && b !== undefined ? a[js](b) : js === "mul" && typeof a === "number" && b && typeof b === "object" && b.mul && !(b instanceof CFrame) ? b.mul(a) : bad(op, a, b, line);
const compare = (f, name) => (a, b, line) => typeof a === typeof b && (typeof a === "number" || typeof a === "string") ? f(a, b) : bad("comparison", a, b, line);
const eq = (a, b) => a === b || (a === undefined && b === null) || !!(a && b && typeof a === "object" && a.eq && a.eq(b));
const S = v => tostring(v);
export function tostring(v) {
  if (v === undefined || v === null) return "nil"; if (typeof v === "number") return Number.isInteger(v) ? String(v) : v === Infinity ? "inf" : v === -Infinity ? "-inf" : v !== v ? "nan" : String(+v.toPrecision(14));
  if (v instanceof LuaTable) return "table"; if (typeof v === "function") return "function"; return String(v);
}
const STR = {}; // string methods
function index(o, k, line) {
  if (o instanceof LuaTable) { const v = o.get(k); if (v !== undefined || !o.meta) return v; const m = o.meta.get("__index"); if (m === undefined) return undefined; return typeof m === "function" ? F(runSync(m, [o, k])) : index(m, k, line); }
  LINE = line;
  if (o === undefined || o === null) err(`attempt to index nil with '${tostring(k)}'`);
  if (o instanceof Inst) return o.read(k);
  if (typeof o === "string") return STR[k];
  const v = o[k]; if (v === undefined && !(k in Object(o))) err(`'${tostring(k)}' is not a valid member of ${typeName(o)}`); return v;
}
function assign(o, k, v, line) {
  if (o instanceof LuaTable) { o.set(k, v); return; } LINE = line;
  if (o === undefined || o === null) err(`attempt to index nil with '${tostring(k)}'`);
  if (o instanceof Inst) o.write(k, v); else err(`cannot assign '${k}' of ${typeName(o)}`);
}
function* call(f, line, args) { if (typeof f !== "function") { LINE = line; err(`attempt to call a ${typeName(f)} value`); } if (f.gen) return yield* f(...args); LINE = line; return f(...args); }
function* callMethod(o, k, line, args) {
  if (o instanceof LuaTable) { const f = index(o, k, line); if (typeof f !== "function") { LINE = line; err(`attempt to call missing method '${k}'`); } return f.gen ? yield* f(o, ...args) : f(o, ...args); }
  LINE = line; if (o === undefined || o === null) err(`attempt to index nil with '${k}'`);
  if (typeof o === "string") { const f = STR[k] || err(`string has no method ${k}`); return f(o, ...args); }
  const f = o instanceof Inst ? o.method(k) : o[k]; if (typeof f !== "function") err(`'${k}' is not a valid member of ${o instanceof Inst ? o.ClassName : typeName(o)}`);
  return f.gen ? yield* f.apply(o, args) : f.apply(o, args);
}
function runSync(f, args) { const r = f(...args); if (!f.gen) return r; const s = r.next(); if (!s.done) err("this callback cannot yield"); return s.value; }
function* iterate(o, line) {
  if (Array.isArray(o)) { const [f, s, c0] = o; if (f instanceof LuaTable) return yield* iterate(f, line); let c = c0; while (true) { const r = M(runSync(f, [s, c])); if (r[0] === undefined) return; c = r[0]; yield r; } }
  if (o instanceof LuaTable) { for (let i = 0; i < o.arr.length; i++) if (o.arr[i] !== undefined) yield [i + 1, o.arr[i]]; if (o.map.size) for (const e of [...o.map]) if (o.map.has(e[0])) yield [e[0], o.map.get(e[0])]; return; }
  if (o && o.isPairs) { if (!o.ordered) return yield* iterate(o.t, line); for (let i = 1; ; i++) { const v = o.t.get(i); if (v === undefined) return; yield [i, v]; } }
  if (typeof o === "function") return yield* iterate([o], line);
  LINE = line; err(`cannot iterate over ${typeName(o)}`);
}
const RT = {
  F, M, B, S, T, I: index, SET: assign, C: call, CM: callMethod, ITER: iterate, N: v => typeof v === "number" ? v : err(`'for' needs numbers, got ${typeName(v)}`),
  L: f => { f.gen = true; return f; }, P: (f, line) => { LINE = line; return typeof f === "function" ? f : err(`attempt to call a ${typeName(f)} value`); },
  add: arith("add", "add", (a, b) => a + b), sub: arith("sub", "sub", (a, b) => a - b), mul: arith("mul", "mul", (a, b) => a * b), div: arith("div", "div", (a, b) => a / b),
  idiv: arith("idiv", "idiv", (a, b) => Math.floor(a / b)), mod: arith("mod", "mod", (a, b) => a - Math.floor(a / b) * b), pow: arith("pow", "pow", (a, b) => Math.pow(a, b)),
  cat: (a, b, line) => (typeof a === "string" || typeof a === "number") && (typeof b === "string" || typeof b === "number") ? tostring(a) + tostring(b) : bad("concatenation", a, b, line),
  lt: compare((a, b) => a < b), le: compare((a, b) => a <= b), gt: compare((a, b) => a > b), ge: compare((a, b) => a >= b), eq, ne: (a, b) => !eq(a, b),
  neg: (a, line) => typeof a === "number" ? -a : a && a.neg ? a.neg() : bad("negation", a, a, line),
  len: (a, line) => a instanceof LuaTable ? a.arr.length : typeof a === "string" ? a.length : bad("length", a, a, line),
};

// ------------------------------------------------------------------ clock, tasks, signals
export const sim = { now: 0, dt: 1 / 60, threads: new Set(), tweens: new Set(), debris: [], frame: 0, prints: [], warned: new Set() };
function warnOnce(m) { if (!sim.warned.has(m)) { sim.warned.add(m); console.log("[warn] " + m); } }
class Signal {
  constructor() { this.isSignal = true; this.list = []; this.waiting = []; }
  Connect(f) { const c = { f, Connected: true, Disconnect: () => { c.Connected = false; this.list = this.list.filter(x => x !== c); } }; this.list.push(c); return c; }
  Once(f) { const c = this.Connect((...a) => { c.Disconnect(); spawn(f, a); }); return c; } ConnectParallel(f) { return this.Connect(f); }
  fire(...a) { for (const c of [...this.list]) if (c.Connected) spawn(c.f, a); const w = this.waiting; this.waiting = []; for (const t of w) resume(t, a.length > 1 ? a : a[0]); }
}
Signal.prototype.Wait = function* () { return yield { signal: this }; }; Signal.prototype.Wait.gen = true;
export function report(e) {
  const at = (e.stack || "").split("\n").map(l => /([\w/\\.-]+\.lua):\d+/.exec(l)).find(Boolean);
  console.log(`[error] ${e.luaAt || (at ? at[1] : "?") + ":" + LINE}: ${e.message}`); sim.failed = true; if (process.env.TRACE) console.log(e.stack);
}
let current = null;
function resume(thread, value) {
  const before = current; current = thread;
  try {
    const s = thread.gen.next(value);
    if (s.done) sim.threads.delete(thread); else if (s.value.signal) s.value.signal.waiting.push(thread); else { thread.at = s.value.until; sim.threads.add(thread); }
  } catch (e) { sim.threads.delete(thread); report(e); }
  current = before;
}
export function spawn(f, args = []) { if (!f.gen) { try { f(...args); } catch (e) { report(e); } return undefined; } const thread = { gen: f(...args) }; resume(thread); return thread; }
const G = {};
const gen = f => { f.gen = true; return f; };
const wait = gen(function* (t = 0) { const from = sim.now; yield { until: sim.now + Math.max(t, 1e-6) }; return sim.now - from; });
const later = (t, f, ...a) => { const thread = { gen: (function* () { return f.gen ? yield* f(...a) : f(...a); })(), at: sim.now + t }; sim.threads.add(thread); return thread; };

const EASE = {
  Linear: t => t, Quad: t => t * t, Cubic: t => t ** 3, Quart: t => t ** 4, Quint: t => t ** 5, Sine: t => 1 - Math.cos(t * Math.PI / 2), Exponential: t => t === 0 ? 0 : 2 ** (10 * t - 10), Circular: t => 1 - Math.sqrt(1 - t * t),
  Back: t => 2.70158 * t ** 3 - 1.70158 * t * t, Elastic: t => t === 0 || t === 1 ? t : -(2 ** (10 * t - 10)) * Math.sin((t * 10 - 10.75) * 2 * Math.PI / 3),
  Bounce: t => { t = 1 - t; const n = 7.5625, d = 2.75; return 1 - (t < 1 / d ? n * t * t : t < 2 / d ? n * (t -= 1.5 / d) * t + .75 : t < 2.5 / d ? n * (t -= 2.25 / d) * t + .9375 : n * (t -= 2.625 / d) * t + .984375); },
};
export function ease(t, style, dir) { const f = EASE[style.Name] || EASE.Linear; if (dir.Name === "In") return f(t); if (dir.Name === "Out") return 1 - f(1 - t); return t < .5 ? f(t * 2) / 2 : 1 - f(2 - t * 2) / 2; }
const mixValue = (a, b, t) => typeof a === "number" ? a + (b - a) * t : a && a.Lerp ? a.Lerp(b, t) : t >= 1 ? b : a;

// ------------------------------------------------------------------ instances
const PARENTS = { Part: "BasePart", MeshPart: "BasePart", WedgePart: "BasePart", CornerWedgePart: "BasePart", UnionOperation: "BasePart", TrussPart: "BasePart", BasePart: "PVInstance", Model: "PVInstance", WorldModel: "Model", Workspace: "Model", Motor6D: "JointInstance", Weld: "JointInstance", WeldConstraint: "Constraint_", SpecialMesh: "DataModelMesh", BlockMesh: "DataModelMesh", Script: "LuaSourceContainer", LocalScript: "LuaSourceContainer", ModuleScript: "LuaSourceContainer", PointLight: "Light", SpotLight: "Light", SurfaceLight: "Light", Frame: "GuiObject", TextLabel: "GuiObject", TextButton: "GuiObject", ImageLabel: "GuiObject", ImageButton: "GuiObject", ScrollingFrame: "GuiObject", CanvasGroup: "GuiObject", ViewportFrame: "GuiObject", TextBox: "GuiObject", ScreenGui: "LayerCollector", BillboardGui: "LayerCollector", SurfaceGui: "LayerCollector", ColorCorrectionEffect: "PostEffect", BloomEffect: "PostEffect", BlurEffect: "PostEffect", DepthOfFieldEffect: "PostEffect", SunRaysEffect: "PostEffect", Texture: "Decal" };
const isA = (c, want) => { for (let k = c; k; k = PARENTS[k]) if (k === want) return true; return want === "Instance"; };
const enumItem = (type, name) => Enum[type][name];
const DEFAULTS = {
  BasePart: () => ({ Size: new Vector3(4, 1.2, 2), CFrame: new CFrame(), Color: new Color3(.639, .635, .647), Transparency: 0, LocalTransparencyModifier: 0, Reflectance: 0, Material: enumItem("Material", "Plastic"), Anchored: false, CanCollide: true, CanQuery: true, CanTouch: true, CastShadow: true, Massless: false, PivotOffset: new CFrame(), AssemblyLinearVelocity: new Vector3(0, 0, 0), AssemblyAngularVelocity: new Vector3(0, 0, 0), TopSurface: 0, BottomSurface: 0, CollisionGroup: "Default", MaterialVariant: "", RootPriority: 0, CustomPhysicalProperties: undefined }),
  Part: () => ({ Shape: enumItem("PartType", "Block") }), MeshPart: () => ({ DoubleSided: false, TextureContent: undefined, MeshContent: undefined, MeshId: "", TextureID: "", RenderFidelity: 0, CollisionFidelity: 0 }), Model: () => ({ PrimaryPart: undefined, WorldPivot: new CFrame() }),
  JointInstance: () => ({ Part0: undefined, Part1: undefined, C0: new CFrame(), C1: new CFrame(), Enabled: true }), Motor6D: () => ({ Transform: new CFrame(), CurrentAngle: 0, DesiredAngle: 0, MaxVelocity: 0 }), WeldConstraint: () => ({ Part0: undefined, Part1: undefined, Enabled: true }),
  Attachment: () => ({ CFrame: new CFrame(), Visible: false }), Highlight: () => ({ Adornee: undefined, FillColor: new Color3(1, 0, 0), FillTransparency: .5, OutlineColor: new Color3(1, 1, 1), OutlineTransparency: 0, DepthMode: 0, Enabled: true }),
  Beam: () => ({ Attachment0: undefined, Attachment1: undefined, Color: new ColorSequence([new Keypoint(0, new Color3(1, 1, 1)), new Keypoint(1, new Color3(1, 1, 1))]), Transparency: new NumberSequence([new Keypoint(0, .5), new Keypoint(1, .5)]), Width0: 1, Width1: 1, CurveSize0: 0, CurveSize1: 0, Segments: 10, LightEmission: 0, LightInfluence: 0, FaceCamera: false, Texture: "", TextureLength: 1, TextureMode: 0, TextureSpeed: 1, ZOffset: 0, Enabled: true, Brightness: 1 }),
  Trail: () => ({ Attachment0: undefined, Attachment1: undefined, Color: new ColorSequence([new Keypoint(0, new Color3(1, 1, 1)), new Keypoint(1, new Color3(1, 1, 1))]), Transparency: new NumberSequence([new Keypoint(0, .5), new Keypoint(1, .5)]), WidthScale: new NumberSequence([new Keypoint(0, 1), new Keypoint(1, 1)]), Lifetime: 2, MinLength: .1, MaxLength: 0, LightEmission: 0, LightInfluence: 0, FaceCamera: false, Texture: "", TextureLength: 1, TextureMode: 0, Enabled: true, Brightness: 1 }),
  ParticleEmitter: () => ({ Texture: "", Color: new ColorSequence([new Keypoint(0, new Color3(1, 1, 1)), new Keypoint(1, new Color3(1, 1, 1))]), Size: new NumberSequence([new Keypoint(0, 1), new Keypoint(1, 1)]), Transparency: new NumberSequence([new Keypoint(0, 0), new Keypoint(1, 0)]), Rate: 20, Speed: new NumberRange(5, 5), Lifetime: new NumberRange(5, 10), SpreadAngle: new Vector2(0, 0), Rotation: new NumberRange(0, 0), RotSpeed: new NumberRange(0, 0), Drag: 0, Acceleration: new Vector3(0, 0, 0), LightEmission: 0, LightInfluence: 0, EmissionDirection: 0, LockedToPart: false, Enabled: true, ZOffset: 0, Squash: 0, Orientation: 0, VelocityInheritance: 0, TimeScale: 1, Brightness: 1, Shape: 0, ShapeStyle: 0, ShapeInOut: 0, ShapePartial: 1, FlipbookLayout: 0, FlipbookMode: 0, FlipbookFramerate: 0, FlipbookStartRandom: false, WindAffectsDrag: false }),
  Light: () => ({ Color: new Color3(1, 1, 1), Brightness: 1, Range: 8, Enabled: true, Shadows: false, Angle: 90, Face: 0 }), DataModelMesh: () => ({ Scale: new Vector3(1, 1, 1), Offset: new Vector3(0, 0, 0), VertexColor: new Vector3(1, 1, 1), MeshType: 0, MeshId: "", TextureId: "" }),
  Humanoid: () => ({ Health: 100, MaxHealth: 100, WalkSpeed: 16, HipHeight: 2, MoveDirection: new Vector3(0, 0, 0), RigType: 0, JumpPower: 50, JumpHeight: 7, AutoRotate: true, DisplayDistanceType: 0 }),
  Camera: () => ({ CFrame: new CFrame(), FieldOfView: 70, CameraType: 0, CameraSubject: undefined, Focus: new CFrame(), ViewportSize: new Vector2(1280, 720) }), Player: () => ({ Character: undefined, UserId: 1, DisplayName: "Player" }),
  PostEffect: () => ({ Enabled: true, Brightness: 0, Contrast: 0, Saturation: 0, TintColor: new Color3(1, 1, 1), Intensity: 0, Size: 0, Threshold: 0, Spread: 0, FarIntensity: 0, NearIntensity: 0, FocusDistance: 0, InFocusRadius: 0 }),
  Decal: () => ({ Texture: "", TextureContent: undefined, ColorMapContent: undefined, Color3: new Color3(1, 1, 1), Transparency: 0, Face: 0, ZIndex: 1 }),
};
const EVENTS = new Set("ChildAdded ChildRemoved DescendantAdded DescendantRemoving AncestryChanged Changed Destroying Touched Died HealthChanged Running StateChanged Activated MouseButton1Click MouseEnter MouseLeave InputBegan InputEnded InputChanged CharacterAdded CharacterRemoving CharacterAppearanceLoaded PlayerAdded PlayerRemoving Heartbeat RenderStepped Stepped PreSimulation PostSimulation PreRender PreAnimation OnClientEvent OnServerEvent Event Completed Triggered PromptShown PromptHidden PromptTriggered FocusLost AttributeChanged TouchTap".split(" "));
const STRICT = ["BasePart", "JointInstance", "Highlight", "Beam", "Trail", "ParticleEmitter", "Light", "Attachment", "Camera"];
export class Inst {
  constructor(cls) {
    this.ClassName = cls; this.kids = []; this.parent = undefined; this.attrs = new Map(); this.events = new Map(); this.p = { Name: cls, Archivable: true };
    const chain = []; for (let k = cls; k; k = PARENTS[k]) chain.unshift(k); for (const k of chain) if (DEFAULTS[k]) Object.assign(this.p, DEFAULTS[k]());
    this.strict = STRICT.some(k => isA(cls, k)); this.known = this.strict ? new Set([...Object.keys(this.p), "Position", "Orientation", "Rotation", "WorldPosition", "WorldCFrame", "Axis", "SecondaryAxis"]) : null;
  }
  event(k) { if (!this.events.has(k)) this.events.set(k, new Signal()); return this.events.get(k); }
  toString() { return this.p.Name; }
  read(k) {
    if (k === "Parent") return this.parent; if (k === "ClassName") return this.ClassName;
    if (this.p.CFrame instanceof CFrame) {
      if (k === "Position") return this.p.CFrame.Position; if (k === "Orientation" || k === "Rotation") { const [x, y, z] = this.p.CFrame.ToOrientation(); return new Vector3(x, y, z).mul(180 / Math.PI); }
      if (this.ClassName === "Attachment" || this.ClassName === "Bone") { const base = this.parent instanceof Inst && this.parent.p.CFrame || new CFrame(); if (k === "WorldCFrame") return base.mul(this.p.CFrame); if (k === "WorldPosition") return base.mul(this.p.CFrame).Position; }
    }
    if (k in this.p && (this.p[k] !== undefined || this.known?.has(k))) return this.p[k];
    if (EVENTS.has(k)) return this.event(k);
    const kid = this.kids.find(c => c.p.Name === k); if (kid) return kid;
    const m = this["$" + k]; if (m) return m;
    if (this.strict && !this.known.has(k)) err(`'${k}' is not a valid member of ${this.ClassName} '${this.p.Name}'`);
    if (["Folder", "Model", "Workspace"].includes(this.ClassName) && !(k in this.p)) err(`'${k}' is not a valid member of ${this.ClassName} '${this.p.Name}'`);
    return this.p[k];
  }
  method(k) { return this["$" + k] || err(`'${k}' is not a valid member of ${this.ClassName} '${this.p.Name}'`); }
  write(k, v) {
    if (k === "Parent") return this.setParent(v);
    if (k === "Position" && this.p.CFrame instanceof CFrame) { if (!(v instanceof Vector3)) err("Position needs a Vector3, got " + typeName(v)); const c = this.p.CFrame; this.p.CFrame = new CFrame(v.X, v.Y, v.Z, this.ClassName === "Attachment" ? c.r : c.r); this.changed(k); return; }
    if ((k === "Orientation" || k === "Rotation") && this.p.CFrame instanceof CFrame) { const d = Math.PI / 180, c = this.p.CFrame; this.p.CFrame = ry(v.Y * d).mul(rx(v.X * d)).mul(rz(v.Z * d)).add(c.Position); return; }
    if ((k === "WorldPosition" || k === "WorldCFrame") && this.parent) { const local = this.parent.p.CFrame.Inverse(); if (k === "WorldCFrame") this.p.CFrame = local.mul(v); else { const q = local.mul(v); this.p.CFrame = new CFrame(q.X, q.Y, q.Z, this.p.CFrame.r); } return; }
    if (this.known && !this.known.has(k)) err(`'${k}' is not a valid member of ${this.ClassName} '${this.p.Name}'`);
    const old = this.p[k];
    if (this.strict && old !== undefined && old !== 0 && v !== undefined && typeof old !== typeof v) err(`${this.ClassName}.${k} needs ${typeName(old)}, got ${typeName(v)}`);
    if (this.strict && typeof old === "object" && old && v && typeof v === "object" && old.constructor !== v.constructor && !(old instanceof Inst)) err(`${this.ClassName}.${k} needs ${typeName(old)}, got ${typeName(v)}`);
    if (k === "Size" && isA(this.ClassName, "BasePart")) v = v.Max(new Vector3(.001, .001, .001));
    this.p[k] = v; if (this.ClassName === "WeldConstraint" && (k === "Part0" || k === "Part1") && this.p.Part0 && this.p.Part1) this.offset = this.p.Part0.p.CFrame.ToObjectSpace(this.p.Part1.p.CFrame);
    if (!eq(old, v)) this.changed(k);
  }
  changed(k) { const s = this.events.get("prop:" + k); if (s) s.fire(); if (k === "Health") this.events.get("HealthChanged")?.fire(this.p.Health); }
  setParent(v) {
    if (this.dead && v) err(`the Parent of ${this.p.Name} is locked (it was destroyed)`);
    if (v === this.parent) return; if (this.parent) { this.parent.kids = this.parent.kids.filter(c => c !== this); this.parent.events.get("ChildRemoved")?.fire(this); }
    this.parent = v; if (v) { v.kids.push(this); v.events.get("ChildAdded")?.fire(this); for (let a = v; a; a = a.parent) { const s = a.events.get("DescendantAdded"); if (s) for (const d of [this, ...this.all()]) s.fire(d); } }
    for (const d of [this, ...this.all()]) d.events.get("AncestryChanged")?.fire(this, v);
  }
  *walk() { for (const c of this.kids) { yield c; yield* c.walk(); } }
  all() { return [...this.walk()]; }
  under(a) { for (let k = this.parent; k; k = k.parent) if (k === a) return true; return false; }
  $IsA(c) { return isA(this.ClassName, c); } $GetChildren() { return T([...this.kids]); } $GetDescendants() { return T(this.all()); }
  $FindFirstChild(n, deep) { return deep ? this.all().find(c => c.p.Name === n) : this.kids.find(c => c.p.Name === n); }
  $FindFirstChildOfClass(c) { return this.kids.find(k => k.ClassName === c); } $FindFirstChildWhichIsA(c, deep) { return (deep ? this.all() : this.kids).find(k => isA(k.ClassName, c)); }
  $FindFirstAncestor(n) { for (let k = this.parent; k; k = k.parent) if (k.p.Name === n) return k; } $FindFirstAncestorOfClass(n) { for (let k = this.parent; k; k = k.parent) if (k.ClassName === n) return k; } $FindFirstAncestorWhichIsA(n) { for (let k = this.parent; k; k = k.parent) if (isA(k.ClassName, n)) return k; }
  $IsDescendantOf(a) { return this.under(a); } $IsAncestorOf(a) { return a.under(this); } $GetFullName() { return (this.parent ? this.parent.$GetFullName() + "." : "") + this.p.Name; }
  $GetAttribute(k) { return this.attrs.get(k); } $GetAttributes() { return T([], [...this.attrs]); }
  $SetAttribute(k, v) { if (v !== undefined && typeof v === "object" && !(v instanceof Vector3 || v instanceof Vector2 || v instanceof Color3 || v instanceof CFrame || v instanceof UDim2)) err(`attribute ${k}: ${typeName(v)} is not supported`); if (eq(this.attrs.get(k), v)) return; if (v === undefined) this.attrs.delete(k); else this.attrs.set(k, v); this.events.get("attr:" + k)?.fire(); this.events.get("AttributeChanged")?.fire(k); }
  $GetAttributeChangedSignal(k) { return this.event("attr:" + k); } $GetPropertyChangedSignal(k) { return this.event("prop:" + k); }
  $Destroy() { for (const d of [this, ...this.all()]) { d.dead = false; d.events.get("Destroying")?.fire(); } this.setParent(undefined); for (const d of [this, ...this.all()]) d.dead = true; } $ClearAllChildren() { for (const c of [...this.kids]) c.$Destroy(); } $Remove() { this.setParent(undefined); }
  $Clone() {
    const made = new Map(); const copy = o => { const n = new Inst(o.ClassName); n.p = { ...o.p }; n.attrs = new Map(o.attrs); n.geometry = o.geometry; n.source = o.source; made.set(o, n); for (const c of o.kids) if (c.p.Archivable) { const k = copy(c); k.parent = n; n.kids.push(k); } return n; };
    const root = copy(this); for (const n of made.values()) for (const k of ["Part0", "Part1", "Attachment0", "Attachment1", "Adornee", "PrimaryPart"]) if (n.p[k] && made.has(n.p[k])) n.p[k] = made.get(n.p[k]); for (const [o, n] of made) n.offset = o.offset; return root;
  }
  $GetPivot() { if (isA(this.ClassName, "BasePart")) return this.p.CFrame.mul(this.p.PivotOffset); if (this.p.PrimaryPart) return this.p.PrimaryPart.$GetPivot(); const [cf] = this.$GetBoundingBox(); return this.p.WorldPivot.eq(new CFrame()) ? cf : this.p.WorldPivot; }
  $PivotTo(cf) { if (!(cf instanceof CFrame)) err("PivotTo needs a CFrame, got " + typeName(cf)); if (isA(this.ClassName, "BasePart")) { this.p.CFrame = cf.mul(this.p.PivotOffset.Inverse()); return; } const from = this.$GetPivot().Inverse(); for (const d of this.all()) if (isA(d.ClassName, "BasePart")) d.p.CFrame = cf.mul(from.mul(d.p.CFrame)); this.p.WorldPivot = cf; }
  $GetBoundingBox() { let lo = new Vector3(1e9, 1e9, 1e9), hi = lo.neg(); for (const d of this.all()) if (isA(d.ClassName, "BasePart")) { const c = d.p.CFrame, s = d.p.Size, r = c.r, e = new Vector3(...[0, 1, 2].map(i => (Math.abs(r[i * 3]) * s.X + Math.abs(r[i * 3 + 1]) * s.Y + Math.abs(r[i * 3 + 2]) * s.Z) / 2)); lo = lo.Min(c.Position.sub(e)); hi = hi.Max(c.Position.add(e)); } if (lo.X > 1e8) return [new CFrame(), new Vector3(0, 0, 0)]; const m = lo.add(hi).div(2); return [new CFrame(m.X, m.Y, m.Z), hi.sub(lo)]; }
  $GetExtentsSize() { return this.$GetBoundingBox()[1]; } $GetScale() { return this.scale || 1; } $ScaleTo(s) { const k = s / (this.scale || 1), at = this.$GetPivot(); this.scale = s; for (const d of this.all()) if (isA(d.ClassName, "BasePart")) { const rel = at.ToObjectSpace(d.p.CFrame); d.p.CFrame = at.mul(new CFrame(rel.X * k, rel.Y * k, rel.Z * k, rel.r)); d.p.Size = d.p.Size.mul(k); } else for (const c of ["C0", "C1"]) if (d.p[c]) d.p[c] = new CFrame(d.p[c].X * k, d.p[c].Y * k, d.p[c].Z * k, d.p[c].r); }
  $GetMass() { return 1; } $ApplyImpulse() {} $Emit(n = 16) { (this.queue ||= []).push(n); } $Clear() { this.particles = []; } $BreakJoints() {}
  $Fire(...a) { this.event("Event").fire(...a); } $FireServer(...a) { sim.sent = [this.p.Name, ...a]; } $FireClient(p, ...a) { this.event("OnClientEvent").fire(...a); } $FireAllClients(...a) { this.event("OnClientEvent").fire(...a); } $InvokeServer() { return undefined; }
  $Play() {} $Stop() {} $Pause() {} $Cancel() {} $GetState() { return enumItem("HumanoidStateType", "Running"); } $MoveTo() {} $LoadAnimation() { return new Inst("AnimationTrack"); }
  // services
  $GetService(n) { return service(n); } $GetPlayers() { return T(this.kids.filter(k => k.ClassName === "Player")); } $GetPlayerFromCharacter(c) { return this.kids.find(k => k.p.Character === c); }
  $BindToRenderStep(n, p, f) { bound.set(n, { p, f }); } $UnbindFromRenderStep(n) { bound.delete(n); } $IsStudio() { return true; } $IsClient() { return true; } $IsServer() { return false; } $IsRunning() { return true; }
  $AddItem(o, t = 10) { sim.debris.push({ o, at: sim.now + t }); }
  $Create(o, info, goal) { const t = new Inst("Tween"); Object.assign(t, { o, info, goal: M(0) && [...goal.map] }); for (const [k] of t.goal) o.read(k); t.$Play = () => { t.from = t.goal.map(([k]) => o.read(k)); t.start = sim.now + (info.delay || 0); sim.tweens.add(t); }; t.$Cancel = () => sim.tweens.delete(t); t.$Pause = t.$Cancel; return t; }
  $BulkMoveTo(parts, frames) { parts.arr.forEach((q, i) => { q.p.CFrame = frames.arr[i]; }); } $Raycast(from, dir, params) { return raycast(from, dir, params); } $GetPartBoundsInRadius() { return T(); } $GetPartBoundsInBox() { return T(); }
  $WorldToViewportPoint() { return [new Vector3(0, 0, 1), true]; } $WorldToScreenPoint() { return [new Vector3(0, 0, 1), true]; } $GetServerTimeNow() { return sim.now; }
  $CreateEditableMesh() { return new EditableMesh(); } $CreateEditableImage(o) { const s = o ? o.get("Size") : new Vector2(512, 512); if (s.X > 1024 || s.Y > 1024) err("EditableImage: at most 1024x1024"); return new EditableImage(s); }
  $CreateMeshPartAsync(content) { const part = new Inst("MeshPart"); part.geometry = content.Object.finish(); part.p.Size = part.geometry.size; return part; }
  $CreateDataModelContentAsync(c, second) { if (c instanceof Inst) c = second; return [enumItem("CreateContentResult", "Success"), new Content(c.Object)]; } $PreloadAsync() {} $GetMouseLocation() { return new Vector2(0, 0); } $SetCore() {} $SetCoreGuiEnabled() {} $GetTagged() { return T(); } $AddTag() {} $HasTag() { return false; } $GetInstanceAddedSignal() { return new Signal(); } $GenerateGUID() { return "guid" + sim.frame; }
}
Inst.prototype.$WaitForChild = gen(function* (n, timeout = 5) { const end = sim.now + timeout; while (true) { const c = this.$FindFirstChild(n); if (c) return c; if (sim.now > end) { warnOnce(`${this.$GetFullName()}:WaitForChild("${n}") gave up`); return undefined; } yield { until: sim.now + .05 }; } });
const bound = new Map(), services = new Map();
export function service(n) { if (!services.has(n)) { const s = n === "Workspace" ? workspace : new Inst(n); s.p.Name = n; services.set(n, s); if (n !== "Workspace") { s.parent = game; game.kids.push(s); } } return services.get(n); }
function raycast(from, dir, params) { // boxes only: finds the first solid part along the ray, among those of an Include list if there is one
  const outside = params?.p.FilterType?.Name === "Exclude", solid = params?.p.RespectCanCollide === true;
  const list = params?.p.FilterDescendantsInstances?.arr, inside = d => { for (let k = d; k; k = k.parent) if (list.includes(k)) return true; return false; };
  let best = null; for (const d of workspace.walk()) if (isA(d.ClassName, "BasePart") && (solid ? d.p.CanCollide : d.p.CanQuery) && (list ? inside(d) !== outside : d.p.Transparency < 1)) { const c = d.p.CFrame, o = c.PointToObjectSpace(from), v = c.VectorToObjectSpace(dir), h = d.p.Size.mul(.5); let lo = 0, hi = 1, axis = 1; for (const [a, i] of [["X", 0], ["Y", 1], ["Z", 2]]) { if (Math.abs(v[a]) < 1e-9) { if (Math.abs(o[a]) > h[a]) lo = 2; continue; } let t0 = (-h[a] - o[a]) / v[a], t1 = (h[a] - o[a]) / v[a]; if (t0 > t1) [t0, t1] = [t1, t0]; if (t0 > lo) { lo = t0; axis = i; } hi = Math.min(hi, t1); } if (lo <= hi && lo > 0 && (!best || lo < best.t)) best = { t: lo, d, axis, v }; }
  if (!best) return undefined; const n = [0, 0, 0]; n[best.axis] = -Math.sign([best.v.X, best.v.Y, best.v.Z][best.axis]); return { Instance: best.d, Position: from.add(dir.mul(best.t)), Normal: best.d.p.CFrame.VectorToWorldSpace(new Vector3(...n)), Distance: dir.Magnitude * best.t, Material: best.d.p.Material };
}

class EditableMesh {
  constructor() { this.v = []; this.n = []; this.uv = []; this.c = []; this.f = []; }
  AddVertex(p) { if (!(p instanceof Vector3) || !isFinite(p.X + p.Y + p.Z)) err(`AddVertex: bad position ${tostring(p)}`); return this.v.push(p); }
  AddNormal(p) { return this.n.push(p); } AddUV(p) { return this.uv.push(p); } AddColor(c, a) { if (!(c instanceof Color3)) err("AddColor needs a Color3, got " + typeName(c)); return this.c.push([c, num(a, 1)]); }
  AddTriangle(a, b, c) { if (a === b || b === c || a === c) err("AddTriangle: repeated vertex"); for (const i of [a, b, c]) if (!this.v[i - 1]) err("AddTriangle: unknown vertex " + i); if (this.f.length >= 20000) err("EditableMesh: more than 20,000 triangles"); if (this.v.length > 60000) err("EditableMesh: more than 60,000 vertices"); return this.f.push({ v: [a, b, c] }); }
  SetFaceNormals(f, l) { this.f[f - 1].n = l.arr; } SetFaceUVs(f, l) { this.f[f - 1].uv = l.arr; } SetFaceColors(f, l) { this.f[f - 1].c = l.arr; }
  Destroy() {} snapshot() { return this; } FaceCount() { return this.f.length; }
  finish() {
    if (!this.f.length) err("mesh without faces"); let lo = this.v[0], hi = lo; for (const p of this.v) { lo = lo.Min(p); hi = hi.Max(p); }
    const mid = lo.add(hi).div(2), out = { size: hi.sub(lo).Max(new Vector3(.001, .001, .001)), pos: [], nor: [], uv: [], col: [], count: this.f.length };
    for (const f of this.f) for (let i = 0; i < 3; i++) { const p = this.v[f.v[i] - 1].sub(mid), n = f.n ? this.n[f.n[i] - 1] : new Vector3(0, 1, 0), u = f.uv ? this.uv[f.uv[i] - 1] : { X: 0, Y: 0 }, [c, a] = f.c ? this.c[f.c[i] - 1] : [{ R: 1, G: 1, B: 1 }, 1]; out.pos.push(p.X, p.Y, p.Z); out.nor.push(n.X, n.Y, n.Z); out.uv.push(u.X, u.Y); out.col.push(c.R, c.G, c.B, a); }
    sim.triangles = (sim.triangles || 0) + this.f.length; return out;
  }
}
export class EditableImage {
  constructor(size) { this.Size = size; this.w = size.X; this.h = size.Y; this.d = new Uint8Array(this.w * this.h * 4); }
  WritePixelsBuffer(at, size, buf) { for (let y = 0; y < size.Y; y++) for (let x = 0; x < size.X; x++) { const s = (y * size.X + x) * 4, t = ((y + at.Y) * this.w + x + at.X) * 4; for (let k = 0; k < 4; k++) this.d[t + k] = buf.b[s + k]; } }
  ReadPixelsBuffer(at, size) { const b = new Buf(size.X * size.Y * 4); for (let y = 0; y < size.Y; y++) for (let x = 0; x < size.X; x++) for (let k = 0; k < 4; k++) b.b[(y * size.X + x) * 4 + k] = this.d[((y + at.Y) * this.w + x + at.X) * 4 + k]; return b; }
  Destroy() {} snapshot() { return this; }
}
class Buf { constructor(n) { this.b = new Uint8Array(n); this.view = new DataView(this.b.buffer); } }

// ------------------------------------------------------------------ libraries
const Enum = new Proxy({}, { get: (t, type) => t[type] ||= new Proxy({}, { get: (e, name) => typeof name !== "string" ? undefined : name === "GetEnumItems" ? () => T(Object.values(e)) : (e[name] ||= { enumType: type, Name: name, Value: type === "RenderPriority" ? { First: 0, Input: 100, Camera: 200, Character: 300, Last: 2000 }[name] : 0, EnumType: type, toString: () => `Enum.${type}.${name}` }), has: () => true }), has: () => true });
const lib = o => T([], Object.entries(o));
const mathLib = { pi: Math.PI, huge: Infinity };
for (const k of ["sin", "cos", "tan", "asin", "acos", "atan2", "sqrt", "abs", "floor", "ceil", "exp", "sign", "sinh", "cosh", "tanh"]) mathLib[k] = (...a) => { for (const v of a) if (typeof v !== "number") err(`math.${k}: number expected, got ${typeName(v)}`); return Math[k](...a); };
const nums = (k, a) => { for (const v of a) if (typeof v !== "number") err(`math.${k}: number expected, got ${typeName(v)}`); };
Object.assign(mathLib, { atan: (a, b) => b === undefined ? Math.atan(a) : Math.atan2(a, b), rad: a => a * Math.PI / 180, deg: a => a * 180 / Math.PI, pow: Math.pow, round: a => Math.sign(a) * Math.floor(Math.abs(a) + .5), log: (a, b) => b ? Math.log(a) / Math.log(b) : Math.log(a), log10: Math.log10, fmod: (a, b) => a % b, modf: a => [Math.trunc(a), a - Math.trunc(a)], lerp: (a, b, t) => a + (b - a) * t, map: (x, a, b, c, d) => c + (x - a) / (b - a) * (d - c), min: (...a) => { nums("min", a); return Math.min(...a); }, max: (...a) => { nums("max", a); return Math.max(...a); }, clamp: (v, a, b) => { nums("clamp", [v, a, b]); if (a > b) err("math.clamp: max must be >= min"); return Math.min(b, Math.max(a, v)); } });
const mathRandom = new LuaRandom(7); mathLib.random = (a, b) => a === undefined ? mathRandom.next() : b === undefined ? mathRandom.NextInteger(1, a) : mathRandom.NextInteger(a, b); mathLib.randomseed = () => {};
const pnoise = (x, y = 0, z = 0) => { const h = (a, b, c) => { let n = Math.imul(a, 374761393) ^ Math.imul(b, 668265263) ^ Math.imul(c, 2147483647); n = Math.imul(n ^ (n >>> 13), 1274126177); return ((n ^ (n >>> 16)) >>> 0) / 4294967296 * 2 - 1; }; const f = t => t * t * (3 - 2 * t), X = Math.floor(x), Y = Math.floor(y), Z = Math.floor(z), l = (a, b, t) => a + (b - a) * t; const g = (i, j, k) => h(X + i, Y + j, Z + k), u = f(x - X), v = f(y - Y), w = f(z - Z); return .6 * l(l(l(g(0, 0, 0), g(1, 0, 0), u), l(g(0, 1, 0), g(1, 1, 0), u), v), l(l(g(0, 0, 1), g(1, 0, 1), u), l(g(0, 1, 1), g(1, 1, 1), u), v), w); }; mathLib.noise = pnoise;
const cmp = f => f ? (a, b) => B(F(runSync(f, [a, b]))) : (a, b) => a < b;
const tableLib = {
  insert: (t, a, b) => { if (b === undefined) t.set(t.arr.length + 1, a); else t.arr.splice(a - 1, 0, b); }, remove: (t, i) => i === undefined ? t.arr.pop() : t.arr.splice(i - 1, 1)[0], concat: (t, s = "", i = 1, j = t.arr.length) => t.arr.slice(i - 1, j).map(tostring).join(s),
  sort: (t, f) => { const c = cmp(f); t.arr.sort((a, b) => c(a, b) ? -1 : c(b, a) ? 1 : 0); }, find: (t, v, from = 1) => { for (let i = from - 1; i < t.arr.length; i++) if (eq(t.arr[i], v)) return i + 1; }, clear: t => { t.arr = []; t.map.clear(); }, clone: t => { const n = T([...t.arr]); n.map = new Map(t.map); n.meta = t.meta; return n; }, create: (n, v) => T(v === undefined ? [] : Array(n).fill(v)), freeze: t => t, unpack: (t, i = 1, j = t.arr.length) => t.arr.slice(i - 1, j), pack: (...a) => T(a, [["n", a.length]]), move: (a, f, e, t, b = a) => { const s = a.arr.slice(f - 1, e); s.forEach((v, i) => b.set(t + i, v)); return b; }, maxn: t => t.arr.length, isfrozen: () => false,
};
const luaPattern = (p, flags = "") => { let o = ""; for (let i = 0; i < p.length; i++) { const c = p[i]; if (c === "%") { const n = p[++i], m = { a: "A-Za-z", d: "0-9", l: "a-z", s: "\\s", u: "A-Z", w: "A-Za-z0-9", x: "0-9A-Fa-f", p: "!-\\/:-@\\[-`{-~" }[n.toLowerCase()]; o += m ? (o.lastIndexOf("[") > o.lastIndexOf("]") ? m : (n === n.toLowerCase() ? `[${m}]` : `[^${m}]`)) : "\\" + n; } else if (c === "-" && o.lastIndexOf("[") <= o.lastIndexOf("]")) o += "*?"; else o += "/{}|".includes(c) ? "\\" + c : c; } return new RegExp(o, flags); };
Object.assign(STR, { upper: s => s.toUpperCase(), lower: s => s.toLowerCase(), len: s => s.length, sub: (s, i, j = -1) => { if (i < 0) i = Math.max(1, s.length + i + 1); if (i === 0) i = 1; if (j < 0) j = s.length + j + 1; return s.slice(i - 1, j); }, rep: (s, n, sep = "") => Array(Math.max(0, n)).fill(s).join(sep), reverse: s => [...s].reverse().join(""), byte: (s, i = 1) => s.charCodeAt(i - 1), char: (...a) => String.fromCharCode(...a), split: (s, d = ",") => T(s.split(d)), find: (s, p, i = 1, plain) => { if (plain) { const k = s.indexOf(p, i - 1); return k < 0 ? undefined : [k + 1, k + p.length]; } const m = luaPattern(p).exec(s.slice(i - 1)); return m ? [m.index + i, m.index + i + m[0].length - 1, ...m.slice(1)] : undefined; }, match: (s, p) => { const m = luaPattern(p).exec(s); return m ? (m.length > 1 ? m.slice(1) : m[0]) : undefined; }, gmatch: (s, p) => { const l = [...s.matchAll(luaPattern(p, "g"))]; let i = 0; return () => { const m = l[i++]; return m ? (m.length > 1 ? m.slice(1) : m[0]) : undefined; }; }, gsub: (s, p, r) => { let n = 0; const o = s.replace(luaPattern(p, "g"), (...m) => { n++; const g = m.slice(0, m.findIndex(x => typeof x === "number")); return typeof r === "function" ? tostring(F(runSync(r, g.length > 1 ? g.slice(1) : g))) : r instanceof LuaTable ? tostring(r.get(g[1] ?? g[0])) : r.replace(/%(\d)/g, (_, d) => g[d]); }); return [o, n]; }, format: (f, ...a) => { let i = 0; return f.replace(/%([-0+ #]*)(\d*)(?:\.(\d+))?([dsfgxXcqiu%*])/g, (_, fl, w, pr, c) => { if (c === "%") return "%"; const v = a[i++]; let s = c === "d" || c === "i" ? String(Math.trunc(num(v))) : c === "f" ? num(v).toFixed(pr ?? 6) : c === "g" ? String(+num(v).toPrecision(pr || 6)) : c === "x" ? num(v).toString(16) : c === "X" ? num(v).toString(16).toUpperCase() : tostring(v); if (w) s = fl.includes("-") ? s.padEnd(+w) : s.padStart(+w, fl.includes("0") ? "0" : " "); return s; }); } });
const seq = (Cls) => (a, b) => a instanceof LuaTable ? new Cls(a.arr) : new Cls([new Keypoint(0, a), new Keypoint(1, b === undefined ? a : b)]);
const V3 = (x, y, z) => new Vector3(num(x), num(y), num(z)), V2 = (x, y) => new Vector2(num(x), num(y));
const col = v => new Color3(...v);
const bufferLib = { create: n => new Buf(n), len: b => b.b.length, fromstring: s => { const b = new Buf(s.length); for (let i = 0; i < s.length; i++) b.b[i] = s.charCodeAt(i); return b; }, tostring: b => String.fromCharCode(...b.b), fill: (b, o, v, n = b.b.length - o) => { b.b.fill(v, o, o + n); }, copy: (t, o, s, so = 0, n = s.b.length - so) => { t.b.set(s.b.subarray(so, so + n), o); } };
for (const [k, m, n] of [["u8", "Uint8", 1], ["i8", "Int8", 1], ["u16", "Uint16", 2], ["i16", "Int16", 2], ["u32", "Uint32", 4], ["i32", "Int32", 4], ["f32", "Float32", 4], ["f64", "Float64", 8]]) { bufferLib["read" + k] = (b, o) => { if (o < 0 || o + n > b.b.length || !Number.isInteger(o)) err("buffer access out of bounds"); return b.view["get" + m](o, true); }; bufferLib["write" + k] = (b, o, v) => { if (o < 0 || o + n > b.b.length || !Number.isInteger(o)) err("buffer access out of bounds"); b.view["set" + m](o, v, true); }; }
export const game = new Inst("DataModel"); export const workspace = new Inst("Workspace"); workspace.parent = game; game.kids.push(workspace); game.p.Name = "game"; workspace.p.Gravity = 196.2;
const camera = new Inst("Camera"); camera.setParent(workspace); workspace.p.CurrentCamera = camera; workspace.p.Terrain = new Inst("Terrain");
const print = (...a) => console.log("[print] " + a.map(tostring).join(" "));
Object.assign(G, {
  game, workspace, Enum, print, warn: (...a) => console.log("[warn] " + a.map(tostring).join(" ")), error: m => { const e = new Error(tostring(m)); e.value = m; throw e; }, assert: (v, m, ...r) => B(v) ? [v, m, ...r] : err(tostring(m ?? "assertion failed")),
  Vector3: lib({ new: V3, zero: V3(), one: V3(1, 1, 1), xAxis: V3(1), yAxis: V3(0, 1), zAxis: V3(0, 0, 1), min: (a, ...b) => b.reduce((x, y) => x.Min(y), a), max: (a, ...b) => b.reduce((x, y) => x.Max(y), a) }), Vector2: lib({ new: V2, zero: V2(), one: V2(1, 1), xAxis: V2(1, 0), yAxis: V2(0, 1) }),
  Color3: lib({ new: (r, g, b) => new Color3(num(r), num(g), num(b)), fromRGB: (r, g, b) => new Color3(num(r) / 255, num(g) / 255, num(b) / 255), fromHex: h => { h = h.replace("#", ""); return col([0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16) / 255)); }, fromHSV: (h, s, v) => { const f = n => { const k = (n + h * 6) % 6; return v - v * s * Math.max(0, Math.min(k, 4 - k, 1)); }; return col([f(5), f(3), f(1)]); } }),
  CFrame: lib({ identity: new CFrame(), new: (...a) => a[0] instanceof Vector3 ? (a[1] instanceof Vector3 ? lookAt(a[0], a[1]) : new CFrame(a[0].X, a[0].Y, a[0].Z)) : a.length === 12 ? new CFrame(a[0], a[1], a[2], a.slice(3)) : a.length <= 3 ? new CFrame(num(a[0]), num(a[1]), num(a[2])) : err("CFrame.new: unsupported arguments"), Angles: (x, y, z) => rx(num(x)).mul(ry(num(y))).mul(rz(num(z))), fromEulerAnglesXYZ: (x, y, z) => rx(x).mul(ry(y)).mul(rz(z)), fromEulerAnglesYXZ: (x, y, z) => ry(y).mul(rx(x)).mul(rz(z)), fromOrientation: (x, y, z) => ry(y).mul(rx(x)).mul(rz(z)), fromAxisAngle: axisAngle, lookAt, lookAlong: (at, d, up) => lookAt(at, at.add(d), up), fromMatrix: (p, x, y, z) => basis(p, x, y, z || x.Cross(y).Unit) }),
  UDim: lib({ new: (s, o) => new UDim(s, o) }), UDim2: lib({ new: (a, b, c, d) => a instanceof UDim ? new UDim2(a, b) : new UDim2(new UDim(num(a), num(b)), new UDim(num(c), num(d))), fromScale: (x, y) => new UDim2(new UDim(num(x)), new UDim(num(y))), fromOffset: (x, y) => new UDim2(new UDim(0, num(x)), new UDim(0, num(y))) }),
  Random: lib({ new: s => new LuaRandom(s) }), TweenInfo: lib({ new: (t = 1, s = Enum.EasingStyle.Quad, d = Enum.EasingDirection.Out, n = 0, r = false, delay = 0) => ({ Time: t, s, d, n, r, delay }) }),
  NumberRange: lib({ new: (a, b) => new NumberRange(num(a), b) }), NumberSequence: lib({ new: seq(NumberSequence) }), NumberSequenceKeypoint: lib({ new: (t, v, e) => new Keypoint(t, v, e) }), ColorSequence: lib({ new: seq(ColorSequence) }), ColorSequenceKeypoint: lib({ new: (t, v) => new Keypoint(t, v) }),
  Rect: lib({ new: (a, b, c, d) => ({ a, b, c, d }) }), Content: lib({ fromObject: o => new Content(o), fromUri: u => new Content(undefined, u), none: new Content() }), Font: lib({ new: () => ({}), fromEnum: () => ({}), fromName: () => ({}) }), RaycastParams: lib({ new: () => new Inst("RaycastParams") }), OverlapParams: lib({ new: () => new Inst("OverlapParams") }), PhysicalProperties: lib({ new: () => ({}) }), BrickColor: lib({ new: () => ({ Color: new Color3(.6, .6, .6) }) }), Ray: lib({ new: (o, d) => ({ Origin: o, Direction: d }) }), DateTime: lib({ now: () => ({ UnixTimestamp: 0 }) }),
  math: lib(mathLib), table: lib(tableLib), string: lib(STR), buffer: lib(bufferLib), bit32: lib({ band: (...a) => a.reduce((x, y) => x & y) >>> 0, bor: (...a) => a.reduce((x, y) => x | y) >>> 0, bxor: (...a) => a.reduce((x, y) => x ^ y) >>> 0, lshift: (a, n) => (a << n) >>> 0, rshift: (a, n) => a >>> n }), os: lib({ clock: () => sim.now, time: () => Math.floor(sim.now), date: () => "" }), utf8: lib({ char: (...a) => String.fromCodePoint(...a) }), debug: lib({ traceback: () => "", profilebegin: () => {}, profileend: () => {} }),
  task: lib({ spawn: (f, ...a) => f.gen === undefined && typeof f !== "function" ? (resume(f), f) : spawn(f, a), defer: (f, ...a) => later(0, f, ...a), delay: (t, f, ...a) => later(num(t), typeof f === "function" ? f : err("task.delay needs a function, got " + typeName(f)), ...a), wait, cancel: t => { if (t) sim.threads.delete(t); } }), coroutine: lib({ running: () => current, wrap: f => (...a) => spawn(f, a), create: f => ({ gen: f() }), yield: gen(function* () { return yield { signal: new Signal() }; }), resume: t => { resume(t); return true; } }),
  wait, spawn: f => later(0, f), delay: (t, f) => later(t, f), tick: () => sim.now, time: () => sim.now, type: v => { const t = typeName(v); return ["nil", "table", "number", "string", "boolean", "function"].includes(t) ? t : "userdata"; }, typeof: typeName, tostring, tonumber: (v, b) => { if (typeof v === "number") return v; if (typeof v !== "string") return undefined; const n = b ? parseInt(v, b) : v.trim() === "" ? NaN : Number(v); return isNaN(n) ? undefined : n; },
  pairs: t => t instanceof LuaTable ? { isPairs: true, t } : err("pairs: table expected, got " + typeName(t)), ipairs: t => t instanceof LuaTable ? { isPairs: true, ordered: true, t } : err("ipairs: table expected, got " + typeName(t)), next: (t, k) => { const all = [...iterate(t)]; const i = k === undefined ? 0 : all.findIndex(e => e[0] === k) + 1; return all[i]; }, select: (n, ...a) => n === "#" ? a.length : a.slice(n - 1), unpack: tableLib.unpack, setmetatable: (t, m) => { t.meta = m; return t; }, getmetatable: t => t.meta, rawget: (t, k) => t.get(k), rawset: (t, k, v) => { t.set(k, v); return t; }, rawequal: (a, b) => a === b, rawlen: t => t.arr.length,
  pcall: gen(function* (f, ...a) { try { const r = f.gen ? yield* f(...a) : f(...a); return [true, ...M(r)]; } catch (e) { return [false, e.value !== undefined ? e.value : e.message]; } }), xpcall: gen(function* (f, h, ...a) { try { return [true, ...M(f.gen ? yield* f(...a) : f(...a))]; } catch (e) { return [false, F(runSync(h, [e.message]))]; } }),
  Instance: lib({ new: (c, parent) => { if (typeof c !== "string") err("Instance.new needs a class name"); const o = new Inst(c); if (parent) o.setParent(parent); return o; } }), _G: T(), shared: T(),
});
G.require = gen(function* (m) {
  if (!(m instanceof Inst) || m.ClassName !== "ModuleScript") err(`require: ModuleScript expected, got ${m instanceof Inst ? m.ClassName : typeName(m)}`);
  if (m.loading) err(`require loop at ${m.p.Name}`); if (!m.loaded) { m.loading = true; m.result = F(yield* load(m.source, m)); m.loading = false; m.loaded = true; if (m.result === undefined) err(`${m.p.Name} did not return a value`); } return m.result;
});
function load(file, script, extra = {}) {
  const rel = path.relative(ROOT, path.resolve(ROOT, file)).replaceAll("\\", "/"); const { js, problems } = compile(fs.readFileSync(path.resolve(ROOT, file), "utf8"), rel, new Set([...GLOBALS, ...Object.keys(extra)])); problems.forEach(p => { console.log("[lint] " + p); });
  const names = Object.keys(RT); const f = new vm.Script(`(function(G,${names.join(",")}){${js}})`, { filename: rel }).runInThisContext(); return f(Object.assign(Object.create(G), { script }, extra), ...names.map(n => RT[n]))(script);
}
export function addTree(dir, parent) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, e.name); if (e.isDirectory()) { const init = ["init.lua", "init.client.lua"].find(n => fs.existsSync(path.join(full, n))); const f = new Inst(init === "init.lua" ? "ModuleScript" : init ? "LocalScript" : "Folder"); f.p.Name = e.name; if (init) f.source = path.join(full, init); f.setParent(parent); addTree(full, f); continue; }
    if (!e.name.endsWith(".lua") || e.name.startsWith("init.")) continue; const s = new Inst(/\.client\.lua$/.test(e.name) ? "LocalScript" : /\.server\.lua$/.test(e.name) ? "Script" : "ModuleScript"); s.p.Name = e.name.replace(/(\.client|\.server)?\.lua$/, ""); s.source = full; s.setParent(parent);
  }
}
export const folder = (name, parent, cls = "Folder") => { const f = new Inst(cls); f.p.Name = name; f.setParent(parent); return f; };
const player = new Inst("Player");
export function boot() {
  addTree(path.join(ROOT, "src/Shared"), folder("Modules", service("ReplicatedStorage"))); const scripts = folder("PlayerScripts", player); addTree(path.join(ROOT, "src/Client"), folder("Client", scripts));
  player.p.Name = "Player"; player.setParent(service("Players")); service("Players").p.LocalPlayer = player; folder("PlayerGui", player, "PlayerGui"); service("Lighting").p.ClockTime = 14; service("UserInputService").p.TouchEnabled = false; service("Workspace");
  const remotes = folder("Remotes", service("ReplicatedStorage")); const list = fs.readFileSync(path.join(ROOT, "src/Shared/RemoteNames.lua"), "utf8"); for (const m of list.matchAll(/"(\w+)"/g)) folder(m[1], remotes, list.indexOf("Functions") > 0 && m.index > list.indexOf("Functions") ? "RemoteFunction" : "RemoteEvent");
}
// helpers that only preview scenes get
const helpers = {
  client: gen(function* (name) { const s = player.kids[0].kids[0].all().find(c => c.p.Name === name && c.ClassName === "LocalScript") || err("no client script " + name); const thread = { gen: load(s.source, s) }; resume(thread); }),
  module: gen(function* (name) { const all = [...player.kids[0].all(), ...service("ReplicatedStorage").all()]; return yield* G.require(all.find(c => c.p.Name === name && c.ClassName === "ModuleScript") || err("no module " + name)); }),
  // stand-in for a player's character: root part 3 studs above `floor`, invisible avatar
  character: (cls, floor, attrs) => { const c = new Inst("Model"); c.p.Name = "Player"; const root = new Inst("Part"); Object.assign(root.p, { Name: "HumanoidRootPart", Size: V3(2, 2, 1), Transparency: 1, Anchored: true, CFrame: floor.mul(new CFrame(0, 3, 0)) }); root.setParent(c); c.p.PrimaryPart = root; new Inst("Humanoid").setParent(c); if (attrs) for (const [k, v] of attrs.map) c.attrs.set(k, v); c.attrs.set("Class", cls); c.setParent(workspace); let owner = player; if (player.p.Character) { owner = new Inst("Player"); owner.p.UserId = 2; owner.setParent(service("Players")); } owner.p.Character = c; owner.event("CharacterAdded").fire(c); return c; },
  fire: (name, ...a) => service("ReplicatedStorage").$FindFirstChild("Remotes").$FindFirstChild(name).event("OnClientEvent").fire(...a),
};
export function runScene(file, vars = {}) { const s = new Inst("LocalScript"); s.p.Name = "Scene"; const out = {}; const thread = { gen: (function* () { out.result = F(yield* load(file, s, { CLASS: undefined, SKIN: undefined, WEAPON: undefined, MODE: undefined, FRONT: undefined, ...helpers, ...vars })); out.done = true; })() }; resume(thread); return out; }

// ------------------------------------------------------------------ stepping
export function solveJoints() {
  const next = new Map(), child = new Set();
  for (const j of workspace.walk()) { const weld = j.ClassName === "WeldConstraint"; if (!weld && !isA(j.ClassName, "JointInstance")) continue; const { Part0: a, Part1: b } = j.p; if (!a || !b || j.p.Enabled === false) continue; const rel = weld ? j.offset : j.p.C0.mul(j.p.Transform || new CFrame()).mul(j.p.C1.Inverse()); if (!next.has(a)) next.set(a, []); next.get(a).push([b, rel]); child.add(b); }
  const seen = new Set(); const visit = a => { if (seen.has(a)) return; seen.add(a); for (const [b, rel] of next.get(a) || []) if (!seen.has(b)) { b.p.CFrame = a.p.CFrame.mul(rel); visit(b); } }; for (const a of next.keys()) if (!child.has(a)) visit(a);
}
const between = r => r.Min + Math.random() * (r.Max - r.Min);
function effects(dt) {
  for (const d of workspace.walk()) {
    if (d.ClassName === "Trail") { const a = d.p.Attachment0, b = d.p.Attachment1; d.path = (d.path || []).filter(q => sim.now - q.t < d.p.Lifetime); if (d.p.Enabled && a && b && a.parent && b.parent) { const A = a.read("WorldPosition"), C = b.read("WorldPosition"), l = d.path[d.path.length - 1]; if (!l || l.a.sub(A).Magnitude + l.b.sub(C).Magnitude > .05) d.path.push({ a: A, b: C, t: sim.now }); } }
    if (d.ClassName === "ParticleEmitter" && d.parent) {
      const holder = d.parent, cf = holder.ClassName === "Attachment" ? holder.read("WorldCFrame") : holder.p.CFrame; if (!cf) continue; d.particles ||= []; let n = (d.queue || []).reduce((a, b) => a + b, 0); d.queue = []; if (d.p.Enabled) { d.debt = (d.debt || 0) + d.p.Rate * dt; const k = Math.floor(d.debt); d.debt -= k; n += k; }
      for (let i = 0; i < n; i++) { const s = d.p.SpreadAngle, dir = cf.mul(rz((Math.random() * 2 - 1) * s.X * Math.PI / 180)).mul(rx((Math.random() * 2 - 1) * s.Y * Math.PI / 180)).UpVector; let at = cf.Position; if (isA(holder.ClassName, "BasePart")) at = cf.mul(holder.p.Size.mul(new Vector3(Math.random() - .5, Math.random() - .5, Math.random() - .5))); d.particles.push({ at, v: dir.mul(between(d.p.Speed)), life: between(d.p.Lifetime), age: 0, rot: between(d.p.Rotation), spin: between(d.p.RotSpeed) }); }
      for (const q of d.particles) { q.age += dt; q.v = q.v.add(d.p.Acceleration.mul(dt)).mul(Math.pow(.5, d.p.Drag * dt)); q.at = q.at.add(q.v.mul(dt)); q.rot += q.spin * dt; } d.particles = d.particles.filter(q => q.age < q.life);
    }
  }
}
export function step(dt = sim.dt) {
  sim.now += dt; sim.frame++; const rs = service("RunService");
  for (const { f } of [...bound.values()].sort((a, b) => a.p - b.p)) spawn(f, [dt]); rs.events.get("RenderStepped")?.fire(dt); rs.events.get("PreRender")?.fire(dt); rs.events.get("Stepped")?.fire(sim.now, dt); rs.events.get("PreSimulation")?.fire(dt); solveJoints();
  for (const t of [...sim.tweens]) { const k = Math.min(1, Math.max(0, (sim.now - t.start) / Math.max(t.info.Time, 1e-6))); if (sim.now < t.start) continue; const e = ease(k, t.info.s, t.info.d); t.goal.forEach(([key, v], i) => { t.o.write(key, mixValue(t.from[i], v, e)); }); if (k >= 1) { if (t.info.n !== 0) { t.start = sim.now; continue; } sim.tweens.delete(t); t.event("Completed").fire(); } }
  for (const t of [...sim.threads]) if (t.at !== undefined && t.at <= sim.now) { t.at = undefined; const s = sim.now; sim.threads.delete(t); resume(t, undefined); }
  rs.events.get("Heartbeat")?.fire(dt); rs.events.get("PostSimulation")?.fire(dt); solveJoints(); effects(dt);
  const due = sim.debris.filter(d => d.at <= sim.now); if (due.length) { sim.debris = sim.debris.filter(d => d.at > sim.now); for (const d of due) if (!d.o.dead) d.o.$Destroy(); }
}
export { isA, F };
