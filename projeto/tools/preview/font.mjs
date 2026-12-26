// Minimal TrueType reader: glyph outlines as line segments, em = 1.
import fs from "node:fs";
export class TTF {
  constructor(file) {
    const b = this.b = fs.readFileSync(file); this.t = {}; const n = b.readUInt16BE(4);
    for (let i = 0; i < n; i++) { const o = 12 + i * 16; this.t[b.toString("latin1", o, o + 4)] = b.readUInt32BE(o + 8); }
    this.em = b.readUInt16BE(this.t.head + 18); this.long = b.readInt16BE(this.t.head + 50); this.nh = b.readUInt16BE(this.t.hhea + 34);
    this.asc = b.readInt16BE(this.t.hhea + 4) / this.em; this.desc = b.readInt16BE(this.t.hhea + 6) / this.em;
    const c = this.t.cmap, k = b.readUInt16BE(c + 2); for (let i = 0; i < k; i++) { const o = c + b.readUInt32BE(c + 8 + i * 8); if (b.readUInt16BE(o) === 4) this.c = o; }
    this.cache = new Map();
  }
  gid(ch) { const b = this.b, o = this.c, s = b.readUInt16BE(o + 6); for (let i = 0; i < s; i += 2) { const end = b.readUInt16BE(o + 14 + i); if (ch > end) continue; const st = b.readUInt16BE(o + 16 + s + i); if (ch < st) return 0; const d = b.readInt16BE(o + 16 + s * 2 + i), ro = o + 16 + s * 3 + i, r = b.readUInt16BE(ro); if (!r) return (ch + d) & 65535; const g = b.readUInt16BE(ro + r + (ch - st) * 2); return g ? (g + d) & 65535 : 0; } return 0; }
  adv(g) { const i = Math.min(g, this.nh - 1); return this.b.readUInt16BE(this.t.hmtx + i * 4) / this.em; }
  loops(g) {
    const b = this.b, l = this.t.loca, at = i => this.long ? b.readUInt32BE(l + i * 4) : b.readUInt16BE(l + i * 2) * 2; let o = this.t.glyf + at(g); if (at(g) === at(g + 1)) return [];
    const nc = b.readInt16BE(o); o += 10;
    if (nc < 0) { const out = []; let f; do { f = b.readUInt16BE(o); const gi = b.readUInt16BE(o + 2); o += 4; let dx, dy; if (f & 1) { dx = b.readInt16BE(o); dy = b.readInt16BE(o + 2); o += 4; } else { dx = b.readInt8(o); dy = b.readInt8(o + 1); o += 2; } let m = [1, 0, 0, 1]; const r = () => { const v = b.readInt16BE(o) / 16384; o += 2; return v; }; if (f & 8) { const s = r(); m = [s, 0, 0, s]; } else if (f & 64) m = [r(), 0, 0, r()]; else if (f & 128) m = [r(), r(), r(), r()]; for (const lp of this.loops(gi)) out.push(lp.map(([x, y]) => [x * m[0] + y * m[2] + dx / this.em, x * m[1] + y * m[3] + dy / this.em])); } while (f & 32); return out; }
    const ends = []; for (let i = 0; i < nc; i++, o += 2) ends.push(b.readUInt16BE(o)); o += 2 + b.readUInt16BE(o); const n = ends[nc - 1] + 1, fl = []; while (fl.length < n) { const f = b[o++]; fl.push(f); if (f & 8) for (let r = b[o++]; r > 0; r--) fl.push(f); }
    const axis = (sh, same) => { let v = 0; return fl.map(f => { if (f & sh) { const d = b[o++]; v += f & same ? d : -d; } else if (!(f & same)) { v += b.readInt16BE(o); o += 2; } return v / this.em; }); }; const xs = axis(2, 16), ys = axis(4, 32);
    const out = []; let s = 0; for (const e of ends) { const p = []; for (let i = s; i <= e; i++) p.push([xs[i], ys[i], fl[i] & 1]); s = e + 1; if (p.length < 2) continue; const q = []; p.forEach((a, i) => { const c = p[(i + 1) % p.length]; q.push(a); if (!a[2] && !c[2]) q.push([(a[0] + c[0]) / 2, (a[1] + c[1]) / 2, 1]); }); while (!q[0][2]) q.push(q.shift()); const lp = []; for (let i = 0; i < q.length; i++) { const a = q[i]; if (a[2]) { lp.push([a[0], a[1]]); continue; } const p0 = lp[lp.length - 1], p2 = q[(i + 1) % q.length]; for (let k = 1; k < 6; k++) { const t = k / 6, u = 1 - t; lp.push([u * u * p0[0] + 2 * u * t * a[0] + t * t * p2[0], u * u * p0[1] + 2 * u * t * a[1] + t * t * p2[1]]); } } out.push(lp); }
    return out;
  }
  glyph(ch) { if (!this.cache.has(ch)) { const g = this.gid(ch.codePointAt(0)); this.cache.set(ch, { adv: this.adv(g), loops: this.loops(g) }); } return this.cache.get(ch); }
}
