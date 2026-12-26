// Software renderer for preview scenes: sun with shadows, neon glow, smooth
// normals, vertex colours, textures, toon outlines, beams, trails, particles.
import zlib from "node:zlib"; import fs from "node:fs";
import { Vector3, Color3, CFrame, workspace, service, isA, EditableImage } from "./roblox.mjs"; import { TTF } from "./font.mjs";
let lettering; // Bangers is not on every computer: the nearest bold face stands in

const V = (x, y, z) => new Vector3(x, y, z);
const shapes = {};
function geometry(build) { const g = { pos: [], nor: [], uv: [], col: [], count: 0 }; build((ps, ns) => { for (let i = 0; i < 3; i++) { g.pos.push(...ps[i]); g.nor.push(...ns[i]); g.uv.push(0, 0); g.col.push(1, 1, 1, 1); } g.count++; }); return g; }
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], minus = (a, b) => a.map((v, i) => v - b[i]), unit = a => { const m = Math.hypot(...a) || 1; return a.map(v => v / m); };
const flat = (add, ...ps) => { const n = unit(cross(minus(ps[1], ps[0]), minus(ps[2], ps[0]))); for (let i = 2; i < ps.length; i++) add([ps[0], ps[i - 1], ps[i]], [n, n, n]); };
const h = .5;
shapes.Block = geometry(add => { flat(add, [-h, -h, h], [h, -h, h], [h, h, h], [-h, h, h]); flat(add, [h, -h, -h], [-h, -h, -h], [-h, h, -h], [h, h, -h]); flat(add, [h, -h, h], [h, -h, -h], [h, h, -h], [h, h, h]); flat(add, [-h, -h, -h], [-h, -h, h], [-h, h, h], [-h, h, -h]); flat(add, [-h, h, h], [h, h, h], [h, h, -h], [-h, h, -h]); flat(add, [-h, -h, -h], [h, -h, -h], [h, -h, h], [-h, -h, h]); });
shapes.Wedge = geometry(add => { flat(add, [-h, -h, h], [h, -h, h], [h, h, h], [-h, h, h]); flat(add, [-h, h, h], [h, h, h], [h, -h, -h], [-h, -h, -h]); flat(add, [-h, -h, -h], [h, -h, -h], [h, -h, h], [-h, -h, h]); flat(add, [-h, -h, -h], [-h, -h, h], [-h, h, h]); flat(add, [h, -h, h], [h, -h, -h], [h, h, h]); });
shapes.Ball = geometry(add => { const P = (i, j) => { const a = i / 24 * Math.PI * 2, b = j / 14 * Math.PI; return [Math.sin(b) * Math.cos(a) * h, Math.cos(b) * h, Math.sin(b) * Math.sin(a) * h]; }; for (let i = 0; i < 24; i++) for (let j = 0; j < 14; j++) { const q = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)], n = q.map(unit); if (j) add([q[0], q[1], q[2]], [n[0], n[1], n[2]]); add([q[0], q[2], q[3]], [n[0], n[2], n[3]]); } });
shapes.Cylinder = geometry(add => { for (let i = 0; i < 28; i++) { const a = i / 28 * Math.PI * 2, b = (i + 1) / 28 * Math.PI * 2, A = [Math.cos(a) * h, Math.sin(a) * h], C = [Math.cos(b) * h, Math.sin(b) * h], na = unit([0, ...A]), nb = unit([0, ...C]); add([[-h, ...A], [-h, ...C], [h, ...C]], [na, nb, nb]); add([[-h, ...A], [h, ...C], [h, ...A]], [na, nb, na]); flat(add, [h, 0, 0], [h, ...A], [h, ...C]); flat(add, [-h, 0, 0], [-h, ...C], [-h, ...A]); } });
shapes.Cone = geometry(add => { for (let i = 0; i < 28; i++) { const a = i / 28 * Math.PI * 2, b = (i + 1) / 28 * Math.PI * 2, A = [Math.cos(a) * h, -h, Math.sin(a) * h], C = [Math.cos(b) * h, -h, Math.sin(b) * h], na = unit([A[0], .25, A[2]]), nb = unit([C[0], .25, C[2]]); add([A, [0, h, 0], C], [na, unit([na[0] + nb[0], .5, na[2] + nb[2]]), nb]); flat(add, [0, -h, 0], A, C); } });

const mul = (m, v) => [m[0] * v[0] + m[1] * v[1] + m[2] * v[2], m[3] * v[0] + m[4] * v[1] + m[5] * v[2], m[6] * v[0] + m[7] * v[1] + m[8] * v[2]];

export function render({ from, to, fov = 40, up }, { width = 640, height = 640, ss = 2 } = {}) {
  const W = width * ss, H = height * ss, N = W * H;
  const color = new Float32Array(N * 3), glow = new Float32Array(N * 3), depth = new Float32Array(N).fill(1e9), ids = new Uint16Array(N);
  const eye = from, z = from.sub(to).Unit, x = (Math.abs(z.Y) > .999 ? V(1, 0, 0) : V(0, 1, 0).Cross(z)).Unit, y = z.Cross(x);
  const view = (px, py, pz) => { px -= eye.X; py -= eye.Y; pz -= eye.Z; return [px * x.X + py * x.Y + pz * x.Z, px * y.X + py * y.Y + pz * y.Z, px * z.X + py * z.Y + pz * z.Z]; };
  const f = H / 2 / Math.tan(fov * Math.PI / 360);
  const L = service("Lighting").p, sunDir = unit(L.SunDirection ? [L.SunDirection.X, L.SunDirection.Y, L.SunDirection.Z] : [-.45, .8, -.55]);
  const c3 = (c, d) => c ? [c.R, c.G, c.B] : d, sky = c3(L.PreviewSky, [.42, .62, .88]), skyLow = c3(L.PreviewHorizon, [.8, .88, .95]), ambient = c3(L.PreviewAmbient, [.5, .5, .58]), sunColor = c3(L.PreviewSun, [.72, .68, .6]);
  for (let j = 0; j < H; j++) { const t = Math.min(1, j / H * 1.15); for (let i = 0; i < W; i++) { const k = (j * W + i) * 3; for (let q = 0; q < 3; q++) color[k + q] = sky[q] + (skyLow[q] - sky[q]) * t; } }

  // gather triangles in world space
  const solid = [], soft = [], lights = [], outlines = new Map();
  for (const d of workspace.walk()) if (d.ClassName === "Highlight" && d.p.Enabled) { const t = d.p.Adornee || d.parent; if (t) for (const o of [t, ...t.all()]) if (isA(o.ClassName, "BasePart")) { outlines.set(o, d); } }
  const groups = [...new Set(outlines.values())];
  for (const d of workspace.walk()) {
    if (isA(d.ClassName, "Light") && d.p.Enabled && d.p.Brightness > 0 && d.parent) { const cf = d.parent.ClassName === "Attachment" ? d.parent.read("WorldCFrame") : d.parent.p.CFrame; if (cf) lights.push({ p: [cf.X, cf.Y, cf.Z], c: d.p.Color, r: d.p.Range, b: d.p.Brightness }); continue; }
    if (!isA(d.ClassName, "BasePart")) continue; const p = d.p, transparency = 1 - (1 - p.Transparency) * (1 - p.LocalTransparencyModifier); if (transparency >= .995) continue;
    let g = d.geometry, size = p.Size, cf = p.CFrame, scale, tint = [p.Color.R, p.Color.G, p.Color.B];
    if (g) scale = [size.X / g.size.X, size.Y / g.size.Y, size.Z / g.size.Z];
    else { const m = d.kids.find(k => k.ClassName === "SpecialMesh"); g = d.p.Name === "ToonCone" || d.ClassName === "MeshPart" ? shapes.Cone : m && m.p.MeshType.Name === "Sphere" ? shapes.Ball : d.ClassName === "WedgePart" ? shapes.Wedge : shapes[p.Shape?.Name] || shapes.Block; scale = [size.X, size.Y, size.Z]; if (m) scale = [size.X * m.p.Scale.X, size.Y * m.p.Scale.Y, size.Z * m.p.Scale.Z]; else if (p.Shape?.Name === "Ball") scale = Array(3).fill(Math.min(...scale)); }
    const image = p.TextureContent?.Object instanceof EditableImage ? p.TextureContent.Object : null;
    const mat = p.Material.Name, neon = mat === "Neon", field = mat === "ForceField", id = outlines.has(d) ? groups.indexOf(outlines.get(d)) + 1 : 0;
    const job = { g, r: cf.r, o: [cf.X, cf.Y, cf.Z], scale, tint, alpha: (1 - transparency) * (field ? .35 : 1), neon, field, image, id, two: p.DoubleSided || field, shiny: ["Metal", "SmoothPlastic", "Foil", "DiamondPlate"].includes(mat) ? (mat === "SmoothPlastic" ? .16 : .3) : .03, decals: d.kids.filter(k => isA(k.ClassName, "Decal")) };
    let clear = job.alpha < .995; if (!clear) for (let i = 3; i < g.col.length; i += 4) if (g.col[i] < .995) { clear = true; break; }
    (clear ? soft : solid).push(job);
  }
  const expand = job => { const { g, r, o, scale } = job, P = new Float32Array(g.count * 9), Nn = new Float32Array(g.count * 9); for (let i = 0; i < g.count * 3; i++) { const v = mul(r, [g.pos[i * 3] * scale[0], g.pos[i * 3 + 1] * scale[1], g.pos[i * 3 + 2] * scale[2]]), n = unit(mul(r, [g.nor[i * 3] / scale[0], g.nor[i * 3 + 1] / scale[1], g.nor[i * 3 + 2] / scale[2]])); for (let k = 0; k < 3; k++) { P[i * 3 + k] = v[k] + o[k]; Nn[i * 3 + k] = n[k]; } } job.P = P; job.N = Nn; };
  solid.forEach(expand); soft.forEach(expand);

  // sun shadow map around the camera target
  const S = 1024, reach = Math.min(90, Math.max(8, from.sub(to).Magnitude * .75)), sh = new Float32Array(S * S).fill(1e9), sz = sunDir, sx = unit(cross([0, 1, 0], sz)), sy = cross(sz, sx), T0 = [to.X, to.Y, to.Z];
  const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2], sun = (X, Y, Z) => { const d = [X - T0[0], Y - T0[1], Z - T0[2]]; return [(dot(d, sx) / reach * .5 + .5) * S, (dot(d, sy) / reach * .5 + .5) * S, -dot(d, sz)]; };
  for (const j of solid) if (!j.neon) for (let t = 0; t < j.g.count; t++) { const q = [0, 1, 2].map(i => sun(j.P[t * 9 + i * 3], j.P[t * 9 + i * 3 + 1], j.P[t * 9 + i * 3 + 2])); fill(q, S, S, (k, a, b, c) => { const d = a * q[0][2] + b * q[1][2] + c * q[2][2]; if (d < sh[k]) sh[k] = d; }); }
  const eps = reach * .006, TAP = [-.7, -.7, .7, -.7, -.7, .7, .7, .7], half = S / reach * .5;
  const lit = (X, Y, Z, nx, ny, nz) => { const dx = X + nx * eps - T0[0], dy = Y + ny * eps - T0[1], dz = Z + nz * eps - T0[2], u = (dx * sx[0] + dy * sx[1] + dz * sx[2]) * half + S / 2, v = (dx * sy[0] + dy * sy[1] + dz * sy[2]) * half + S / 2, d = -(dx * sz[0] + dy * sz[1] + dz * sz[2]) - eps; let sum = 0; for (let t = 0; t < 8; t += 2) { const i = Math.round(u + TAP[t]), k = Math.round(v + TAP[t + 1]); if (i < 0 || k < 0 || i >= S || k >= S || d <= sh[k * S + i]) sum++; } return sum / 4; };

  const O = [0, 0, 0]; // colour that shade() leaves behind
  function shade(j, X, Y, Z, nx, ny, nz, r, g, b, ex, ey, ez, facing) {
    if (j.neon) { O[0] = r * 1.05; O[1] = g * 1.05; O[2] = b * 1.05; return; }
    const nl = nx * sunDir[0] + ny * sunDir[1] + nz * sunDir[2], day = nl > 0 ? nl * lit(X, Y, Z, nx, ny, nz) : 0, hemi = .82 + .18 * ny;
    let R = r * (ambient[0] * hemi + sunColor[0] * day), G = g * (ambient[1] * hemi + sunColor[1] * day), B = b * (ambient[2] * hemi + sunColor[2] * day);
    for (const l of lights) { const dx = l.p[0] - X, dy = l.p[1] - Y, dz = l.p[2] - Z, m = Math.sqrt(dx * dx + dy * dy + dz * dz); if (m < l.r) { const k = Math.max(.15, (nx * dx + ny * dy + nz * dz) / (m || 1)) * (1 - m / l.r) ** 2 * Math.min(l.b, 5) * .6; R += r * l.c.R * k; G += g * l.c.G * k; B += b * l.c.B * k; } }
    let hx = ex + sunDir[0], hy = ey + sunDir[1], hz = ez + sunDir[2]; const hm = Math.sqrt(hx * hx + hy * hy + hz * hz) || 1, nh = (nx * hx + ny * hy + nz * hz) / hm;
    const extra = (day > 0 && nh > 0 ? nh ** 28 * j.shiny * 1.6 * day : 0) + (1 - Math.max(0, facing)) ** 3 * j.shiny * .5; O[0] = R + extra; O[1] = G + extra; O[2] = B + extra;
  }
  const texel = (im, u, v) => { u = Math.max(0, Math.min(1, u)) * im.w - .5; v = Math.max(0, Math.min(1, v)) * im.h - .5; const i = Math.floor(u), k = Math.floor(v), a = u - i, b = v - k, o = [0, 0, 0, 0]; for (const [p, q, w] of [[i, k, (1 - a) * (1 - b)], [i + 1, k, a * (1 - b)], [i, k + 1, (1 - a) * b], [i + 1, k + 1, a * b]]) { const s = (Math.min(im.h - 1, Math.max(0, q)) * im.w + Math.min(im.w - 1, Math.max(0, p))) * 4; for (let m = 0; m < 4; m++) o[m] += im.d[s + m] / 255 * w; } return o; };
  function fill(q, w, hh, put) { // screen-space triangle, corners [x, y, ...]
    const [A, C, D] = q, area = (C[0] - A[0]) * (D[1] - A[1]) - (C[1] - A[1]) * (D[0] - A[0]); if (Math.abs(area) < 1e-9 || !isFinite(area)) return;
    const x0 = Math.max(0, Math.floor(Math.min(A[0], C[0], D[0]))), x1 = Math.min(w - 1, Math.ceil(Math.max(A[0], C[0], D[0]))), y0 = Math.max(0, Math.floor(Math.min(A[1], C[1], D[1]))), y1 = Math.min(hh - 1, Math.ceil(Math.max(A[1], C[1], D[1])));
    for (let j = y0; j <= y1; j++) for (let i = x0; i <= x1; i++) { const X = i + .5, Y = j + .5, b = ((X - A[0]) * (D[1] - A[1]) - (Y - A[1]) * (D[0] - A[0])) / area, c = ((C[0] - A[0]) * (Y - A[1]) - (C[1] - A[1]) * (X - A[0])) / area, a = 1 - b - c; if (a >= -1e-6 && b >= -1e-6 && c >= -1e-6) put(j * w + i, a, b, c); }
  }
  // one triangle: corners { p: world, n, c: rgba, uv }
  function triangle(j, corners, clear) {
    let poly = corners.map(c => ({ ...c, v: view(...c.p) })); const near = -.15; const out = []; // clip against the near plane
    for (let i = 0; i < 3; i++) { const a = poly[i], b = poly[(i + 1) % 3], ia = a.v[2] < near, ib = b.v[2] < near; if (ia) out.push(a); if (ia !== ib) { const t = (near - a.v[2]) / (b.v[2] - a.v[2]), m = (p, q) => p.map((k, s) => k + (q[s] - k) * t); out.push({ p: m(a.p, b.p), n: m(a.n, b.n), c: m(a.c, b.c), uv: m(a.uv, b.uv), v: m(a.v, b.v) }); } }
    for (let i = 2; i < out.length; i++) {
      const t = [out[0], out[i - 1], out[i]], s = t.map(c => [W / 2 + c.v[0] * f / -c.v[2], H / 2 - c.v[1] * f / -c.v[2], 1 / -c.v[2]]);
      const front = (s[1][0] - s[0][0]) * (s[2][1] - s[0][1]) - (s[1][1] - s[0][1]) * (s[2][0] - s[0][0]) < 0; if (!front && !j.two && !j.flat) continue;
      const [A, B, D] = s, area = (B[0] - A[0]) * (D[1] - A[1]) - (B[1] - A[1]) * (D[0] - A[0]); if (Math.abs(area) < 1e-9 || !isFinite(area)) continue;
      const x0 = Math.max(0, Math.floor(Math.min(A[0], B[0], D[0]))), x1 = Math.min(W - 1, Math.ceil(Math.max(A[0], B[0], D[0]))), y0 = Math.max(0, Math.floor(Math.min(A[1], B[1], D[1]))), y1 = Math.min(H - 1, Math.ceil(Math.max(A[1], B[1], D[1])));
      const q0 = t[0], q1 = t[1], q2 = t[2], p0 = q0.p, p1 = q1.p, p2 = q2.p, n0 = q0.n, n1 = q1.n, n2 = q2.n, c0 = q0.c, c1 = q1.c, c2 = q2.c, u0 = q0.uv, u1 = q1.uv, u2 = q2.uv, tint = j.tint, turn = front ? 1 : -1;
      for (let jy = y0; jy <= y1; jy++) for (let ix = x0; ix <= x1; ix++) {
        const X = ix + .5, Y = jy + .5, b = ((X - A[0]) * (D[1] - A[1]) - (Y - A[1]) * (D[0] - A[0])) / area; if (b < -1e-6) continue; const c = ((B[0] - A[0]) * (Y - A[1]) - (B[1] - A[1]) * (X - A[0])) / area, a = 1 - b - c; if (a < -1e-6 || c < -1e-6) continue;
        const k = jy * W + ix, d = 1 / (a * A[2] + b * B[2] + c * D[2]); if (d >= depth[k]) continue; const wa = a * A[2] * d, wb = b * B[2] * d, wc = c * D[2] * d;
        const px = p0[0] * wa + p1[0] * wb + p2[0] * wc, py = p0[1] * wa + p1[1] * wb + p2[1] * wc, pz = p0[2] * wa + p1[2] * wb + p2[2] * wc;
        let nx = n0[0] * wa + n1[0] * wb + n2[0] * wc, ny = n0[1] * wa + n1[1] * wb + n2[1] * wc, nz = n0[2] * wa + n1[2] * wb + n2[2] * wc; const nm = turn / (Math.sqrt(nx * nx + ny * ny + nz * nz) || 1); nx *= nm; ny *= nm; nz *= nm;
        let r = c0[0] * wa + c1[0] * wb + c2[0] * wc, g = c0[1] * wa + c1[1] * wb + c2[1] * wc, bl = c0[2] * wa + c1[2] * wb + c2[2] * wc, alpha = c0[3] * wa + c1[3] * wb + c2[3] * wc;
        const u = u0[0] * wa + u1[0] * wb + u2[0] * wc, v = u0[1] * wa + u1[1] * wb + u2[1] * wc;
        if (j.image) { const x4 = texel(j.image, u, v), i4 = 1 - x4[3]; r *= x4[0] * x4[3] + tint[0] * i4; g *= x4[1] * x4[3] + tint[1] * i4; bl *= x4[2] * x4[3] + tint[2] * i4; } else if (!j.flat) { r *= tint[0]; g *= tint[1]; bl *= tint[2]; }
        let ex = eye.X - px, ey = eye.Y - py, ez = eye.Z - pz; const em = Math.sqrt(ex * ex + ey * ey + ez * ez) || 1; ex /= em; ey /= em; ez /= em; const facing = Math.abs(nx * ex + ny * ey + nz * ez);
        if (j.field) alpha *= .25 + 1.6 * (1 - facing) ** 2; if (j.sprite) alpha *= j.sprite(u, v); alpha = Math.min(1, alpha * (j.flat ? 1 : j.alpha)); if (alpha <= .003) continue;
        if (j.flat) { O[0] = r; O[1] = g; O[2] = bl; } else shade(j, px, py, pz, nx, ny, nz, r, g, bl, ex, ey, ez, facing);
        if (!clear) { depth[k] = d; ids[k] = j.id; } const q = k * 3, keep = 1 - alpha * (j.flat ? 1 - j.emission : 1);
        for (let m = 0; m < 3; m++) { color[q + m] = color[q + m] * keep + O[m] * alpha; glow[q + m] = clear ? glow[q + m] * keep + (j.neon || j.flat ? O[m] * alpha * (j.flat ? j.emission * .6 : 1) : 0) : j.neon ? O[m] : 0; }
      }
    }
  }
  const corner = (j, t, i) => { const a = t * 9 + i * 3, b = (t * 3 + i) * 4, u = (t * 3 + i) * 2, g = j.g; return { p: [j.P[a], j.P[a + 1], j.P[a + 2]], n: [j.N[a], j.N[a + 1], j.N[a + 2]], c: [g.col[b], g.col[b + 1], g.col[b + 2], g.col[b + 3]], uv: [g.uv[u], g.uv[u + 1]] }; };
  for (const j of solid) for (let t = 0; t < j.g.count; t++) triangle(j, [0, 1, 2].map(i => corner(j, t, i)), false);

  // toon outlines: dark rim just outside each highlighted group
  if (groups.length) {
    const ring = []; const R = Math.max(1, Math.round(1.6 * ss * height / 640)); for (let a = -R; a <= R; a++) for (let b = -R; b <= R; b++) if (a * a + b * b <= R * R + .5) ring.push([a, b]);
    const src = ids.slice(), dep = depth.slice(); for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) { const k = j * W + i; let hit = 0; for (const [a, b] of ring) { const u = i + a, v = j + b; if (u < 0 || v < 0 || u >= W || v >= H) continue; const m = v * W + u; if (src[m] && src[m] !== src[k] && dep[m] < dep[k]) { hit = m; break; } } if (hit) { const c = groups[src[hit] - 1].p, a = 1 - c.OutlineTransparency; const o = [c.OutlineColor.R, c.OutlineColor.G, c.OutlineColor.B]; for (let q = 0; q < 3; q++) { color[k * 3 + q] = color[k * 3 + q] * (1 - a) + o[q] * a; glow[k * 3 + q] *= 1 - a; } depth[k] = Math.min(depth[k], dep[hit]); } }
  }

  // see-through things, far to near
  const queue = []; const far = ps => { let s = 0; for (const p of ps) s -= view(...p)[2]; return s / ps.length; };
  for (const j of soft) for (let t = 0; t < j.g.count; t++) { const c = [0, 1, 2].map(i => corner(j, t, i)); queue.push([far(c.map(k => k.p)), j, c]); }
  const arr = v => [v.X, v.Y, v.Z], quad = (j, ps, cs, uvs) => { const n = [0, 1, 0], c = ps.map((p, i) => ({ p: arr(p), n, c: cs[i], uv: uvs ? uvs[i] : [0, 0] })); const d = far(c.map(k => k.p)); queue.push([d, j, [c[0], c[1], c[2]]], [d, j, [c[0], c[2], c[3]]]); };
  const rgba = (c, a) => [c.R, c.G, c.B, a], now = service("RunService").simNow?.() ?? 0;
  const sprites = { sparkles: (u, v) => { const a = Math.abs(u * 2 - 1), b = Math.abs(v * 2 - 1); return Math.max(0, 1 - Math.hypot(a, b)) ** 3 + Math.max(0, 1 - a * 9) * Math.max(0, 1 - b) + Math.max(0, 1 - b * 9) * Math.max(0, 1 - a); }, soft: (u, v) => Math.max(0, 1 - Math.hypot(u * 2 - 1, v * 2 - 1)) ** 1.5 * .7 };
  for (const d of workspace.walk()) {
    if (d.ClassName === "Beam" && d.p.Enabled && d.p.Attachment0?.parent && d.p.Attachment1?.parent) {
      const a = d.p.Attachment0.read("WorldCFrame"), b = d.p.Attachment1.read("WorldCFrame"), p0 = a.Position, p3 = b.Position, p1 = p0.add(a.XVector.mul(d.p.CurveSize0)), p2 = p3.sub(b.XVector.mul(d.p.CurveSize1)), n = Math.max(1, d.p.Segments), at = t => p0.mul((1 - t) ** 3).add(p1.mul(3 * t * (1 - t) ** 2)).add(p2.mul(3 * t * t * (1 - t))).add(p3.mul(t ** 3)); const j = { flat: true, emission: d.p.LightEmission, two: true, alpha: 1, tint: [1, 1, 1] }; let last;
      for (let i = 0; i <= n; i++) { const t = i / n, q = at(t), dir = at(Math.min(1, t + .01)).sub(at(Math.max(0, t - .01))), w = d.p.Width0 + (d.p.Width1 - d.p.Width0) * t; let s = d.p.FaceCamera ? dir.Cross(eye.sub(q)) : a.YVector.Lerp(b.YVector, t); s = s.Magnitude > 1e-6 ? s.Unit.mul(w / 2) : V(0, 0, 0); const c = rgba(d.p.Color.at(t), 1 - d.p.Transparency.at(t)), now2 = [q.sub(s), q.add(s), c]; if (last && w + d.p.Width0 > .01) quad(j, [last[0], last[1], now2[1], now2[0]], [last[2], last[2], c, c]); last = now2; }
    }
    if (d.ClassName === "Trail" && d.path?.length > 1) { const j = { flat: true, emission: d.p.LightEmission, two: true, alpha: 1, tint: [1, 1, 1] }, end = d.path[d.path.length - 1].t; let last; for (let i = d.path.length - 1; i >= 0; i--) { const q = d.path[i], t = Math.min(1, (end - q.t) / d.p.Lifetime), w = d.p.WidthScale.at(t), m = q.a.add(q.b).div(2), c = rgba(d.p.Color.at(t), 1 - d.p.Transparency.at(t)), e = [m.add(q.a.sub(m).mul(w)), m.add(q.b.sub(m).mul(w)), c]; if (last) quad(j, [last[0], last[1], e[1], e[0]], [last[2], last[2], c, c]); last = e; } }
    if (d.ClassName === "ParticleEmitter") for (const q of d.particles || []) { const t = q.age / q.life, s = d.p.Size.at(t) / 2, r = q.rot * Math.PI / 180, a = x.mul(Math.cos(r) * s).add(y.mul(Math.sin(r) * s)), b = y.mul(Math.cos(r) * s).sub(x.mul(Math.sin(r) * s)), c = rgba(d.p.Color.at(t), 1 - d.p.Transparency.at(t)); if (s < .01) continue; quad({ flat: true, emission: d.p.LightEmission, two: true, alpha: 1, tint: [1, 1, 1], sprite: d.p.Texture.includes("sparkles") ? sprites.sparkles : sprites.soft }, [q.at.sub(a).sub(b), q.at.add(a).sub(b), q.at.add(a).add(b), q.at.sub(a).add(b)], [c, c, c, c], [[0, 1], [1, 1], [1, 0], [0, 0]]); }
  }
  queue.sort((a, b) => b[0] - a[0]); for (const [, j, c] of queue) triangle(j, c, true);

  // lettering on billboards: size, place and overlap, not the exact font
  for (const d of workspace.walk()) {
    if (d.ClassName !== "BillboardGui" || d.p.Enabled === false || !d.p.Size || !isA(d.parent?.ClassName || "", "BasePart")) continue;
    const at = d.parent.p.CFrame.Position.add(d.p.StudsOffsetWorldSpace || V(0, 0, 0)), v = view(at.X, at.Y, at.Z), far = -v[2]; if (far < .5 || far > (d.p.MaxDistance || 1e9)) continue;
    const k = f / far, bw = d.p.Size.X.Scale * k + d.p.Size.X.Offset * ss, bh = d.p.Size.Y.Scale * k + d.p.Size.Y.Offset * ss, bx = W / 2 + v[0] * k - bw / 2, by = H / 2 - v[1] * k - bh / 2;
    for (const t of d.kids) { if (t.ClassName !== "TextLabel" || !t.p.Text) continue; lettering ||= new TTF("C:/Windows/Fonts/impact.ttf");
      const x0 = bx + (t.p.Position?.X.Scale || 0) * bw, y0 = by + (t.p.Position?.Y.Scale || 0) * bh, w = t.p.Size.X.Scale * bw, hh = t.p.Size.Y.Scale * bh, glyphs = [...String(t.p.Text)].map(c => lettering.glyph(c)), wide = glyphs.reduce((a, g) => a + g.adv, 0), size = Math.min(hh * .95, w / wide), edges = []; let pen = x0 + (w - wide * size) / 2; const base = y0 + hh / 2 + size * .36;
      for (const g of glyphs) { for (const lp of g.loops) lp.forEach((p, n) => { const q = lp[(n + 1) % lp.length]; edges.push([pen + p[0] * size, base - p[1] * size, pen + q[0] * size, base - q[1] * size]); }); pen += g.adv * size; }
      const X0 = Math.max(0, Math.floor(x0 - 6)), X1 = Math.min(W, Math.ceil(x0 + w + 6)), Y0 = Math.max(0, Math.floor(y0 - 6)), Y1 = Math.min(H, Math.ceil(y0 + hh + 6)), mw = X1 - X0, mh = Y1 - Y0; if (mw < 1 || mh < 1) continue;
      const mask = new Uint8Array(mw * mh); for (let j = 0; j < mh; j++) { const y = Y0 + j + .5, cuts = []; for (const e of edges) if ((e[1] <= y) !== (e[3] <= y)) cuts.push([e[0] + (y - e[1]) / (e[3] - e[1]) * (e[2] - e[0]), e[3] > e[1] ? 1 : -1]); cuts.sort((a, b) => a[0] - b[0]); let turn = 0; for (let n = 0; n + 1 < cuts.length; n++) { turn += cuts[n][1]; if (turn) for (let i = Math.max(0, Math.ceil(cuts[n][0] - X0 - .5)); i < Math.min(mw, cuts[n + 1][0] - X0 - .5); i++) mask[j * mw + i] = 1; } }
      const R = Math.max(1, Math.round((t.kids.find(c => c.ClassName === "UIStroke")?.p.Thickness || 0) * ss * height / 720)), c = t.p.TextColor3 || new Color3(1, 1, 1), ramp = t.kids.find(c => c.ClassName === "UIGradient")?.p.Color;
      for (let j = 0; j < mh; j++) for (let i = 0; i < mw; i++) { const q = (Y0 + j) * W + X0 + i; if (depth[q] < far) continue; let ink = mask[j * mw + i] ? 2 : 0; if (!ink) for (let b = -R; b <= R && !ink; b++) for (let a = -R; a <= R; a++) if (a * a + b * b <= R * R + .5 && mask[(j + b) * mw + i + a] && i + a >= 0 && i + a < mw) { ink = 1; break; } if (!ink) continue; const g = ink === 2 && ramp ? ramp.at(Math.max(0, Math.min(1, (Y0 + j - y0) / hh))) : c, o = ink === 2 ? [g.R * c.R, g.G * c.G, g.B * c.B] : [.09, .05, .08]; for (let m = 0; m < 3; m++) { color[q * 3 + m] = o[m]; glow[q * 3 + m] = 0; } }
    }
  }

  // lettering on flat plates (SurfaceGui on the Front face)
  for (const d of workspace.walk()) {
    if (d.ClassName !== "SurfaceGui" || d.p.Enabled === false || !isA(d.parent?.ClassName || "", "BasePart")) continue;
    const cf = d.parent.p.CFrame, size = d.parent.p.Size, n = cf.ZVector.mul(-1), right = cf.XVector.mul(-1), mid = cf.Position.add(n.mul(size.Z / 2)); if (eye.sub(mid).Dot(n) <= 0) continue;
    for (const t of d.kids) { if (t.ClassName !== "TextLabel" || !t.p.Text) continue; lettering ||= new TTF("C:/Windows/Fonts/impact.ttf");
      const w = t.p.Size.X.Scale * size.X, hh = t.p.Size.Y.Scale * size.Y, glyphs = [...String(t.p.Text)].map(c => lettering.glyph(c)), wide = glyphs.reduce((a, g) => a + g.adv, 0), k = Math.min(hh * .95, w / wide), stroke = (t.kids.find(c => c.ClassName === "UIStroke")?.p.Thickness || 0) / (d.p.PixelsPerStud || 50), c = t.p.TextColor3 || new Color3(1, 1, 1);
      const x0 = -size.X / 2 + (t.p.Position?.X.Scale || 0) * size.X + (w - wide * k) / 2, y0 = size.Y / 2 - (t.p.Position?.Y.Scale || 0) * size.Y - hh / 2 - k * .36, edges = []; let pen = x0; for (const g of glyphs) { for (const lp of g.loops) lp.forEach((p, m) => { const q = lp[(m + 1) % lp.length]; edges.push([pen + p[0] * k, y0 + p[1] * k, pen + q[0] * k, y0 + q[1] * k]); }); pen += g.adv * k; }
      const spot = (a, b) => { const p = mid.add(right.mul(a)).add(cf.YVector.mul(b)), v = view(p.X, p.Y, p.Z); return v[2] > -.2 ? null : [W / 2 + v[0] * f / -v[2], H / 2 - v[1] * f / -v[2]]; }, box = [[x0 - stroke, y0 - stroke - k * .1], [pen + stroke, y0 - stroke - k * .1], [pen + stroke, y0 + hh], [x0 - stroke, y0 + hh]].map(q => spot(...q)); if (box.some(q => !q)) continue;
      const X0 = Math.max(0, Math.floor(Math.min(...box.map(q => q[0])))), X1 = Math.min(W, Math.ceil(Math.max(...box.map(q => q[0])))), Y0 = Math.max(0, Math.floor(Math.min(...box.map(q => q[1])))), Y1 = Math.min(H, Math.ceil(Math.max(...box.map(q => q[1])))), up = eye.sub(mid).Dot(n);
      for (let j = Y0; j < Y1; j++) for (let i = X0; i < X1; i++) { const ray = x.mul((i + .5 - W / 2) / f).add(y.mul((H / 2 - j - .5) / f)).sub(z), s = -up / ray.Dot(n); if (!(s > 0) || depth[j * W + i] < s) continue; const at = eye.add(ray.mul(s)).sub(mid), a = at.Dot(right), b = at.Dot(cf.YVector); let turn = 0, near = 1e9;
        for (const e of edges) { if ((e[1] <= b) !== (e[3] <= b) && e[0] + (b - e[1]) / (e[3] - e[1]) * (e[2] - e[0]) > a) turn += e[3] > e[1] ? 1 : -1; const ux = e[2] - e[0], uy = e[3] - e[1], q = Math.max(0, Math.min(1, ((a - e[0]) * ux + (b - e[1]) * uy) / (ux * ux + uy * uy || 1))); near = Math.min(near, Math.hypot(a - e[0] - ux * q, b - e[1] - uy * q)); }
        if (!turn && near > stroke) continue; const q = (j * W + i) * 3, o = turn ? [c.R, c.G, c.B] : [.09, .05, .08]; for (let m = 0; m < 3; m++) { color[q + m] = o[m]; glow[q + m] = 0; } }
    }
  }

  // bloom, downsample
  const out = new Float32Array(width * height * 3), g = new Float32Array(width * height * 3); for (let j = 0; j < height; j++) for (let i = 0; i < width; i++) for (let q = 0; q < 3; q++) { let s = 0, b = 0; for (let a = 0; a < ss; a++) for (let c = 0; c < ss; c++) { const k = ((j * ss + a) * W + i * ss + c) * 3 + q; s += Math.min(color[k], 1.4); b += Math.min(glow[k], 1.2); } out[(j * width + i) * 3 + q] = s / ss / ss; g[(j * width + i) * 3 + q] = b / ss / ss; }
  let b = g; const R = Math.max(2, Math.round(height / 90)); for (let pass = 0; pass < 2; pass++) for (const [dx, dy] of [[1, 0], [0, 1]]) { const n = new Float32Array(b.length); for (let j = 0; j < height; j++) for (let i = 0; i < width; i++) for (let q = 0; q < 3; q++) { let s = 0; for (let k = -R; k <= R; k++) { const u = Math.min(width - 1, Math.max(0, i + k * dx)), v = Math.min(height - 1, Math.max(0, j + k * dy)); s += b[(v * width + u) * 3 + q]; } n[(j * width + i) * 3 + q] = s / (2 * R + 1); } b = n; }
  const px = new Uint8Array(width * height * 3); for (let i = 0; i < px.length; i++) px[i] = Math.max(0, Math.min(255, Math.round((out[i] + b[i] * .4) * 255))); return { width, height, px };
}

export function sheet(images, columns) { // tiles pictures left to right, top to bottom
  const c = Math.min(columns || Math.ceil(Math.sqrt(images.length)), images.length), rows = Math.ceil(images.length / c), w = Math.max(...images.map(i => i.width)), hh = Math.max(...images.map(i => i.height)), o = { width: w * c, height: hh * rows, px: new Uint8Array(w * c * hh * rows * 3) };
  images.forEach((im, n) => { const ox = n % c * w, oy = Math.floor(n / c) * hh; for (let j = 0; j < im.height; j++) o.px.set(im.px.subarray(j * im.width * 3, (j + 1) * im.width * 3), ((oy + j) * o.width + ox) * 3); }); return o;
}
export function png({ width, height, px }, file) {
  const raw = Buffer.alloc((width * 3 + 1) * height); for (let j = 0; j < height; j++) Buffer.from(px.buffer, px.byteOffset + j * width * 3, width * 3).copy(raw, j * (width * 3 + 1) + 1);
  const chunk = (t, d) => { const b = Buffer.alloc(d.length + 12); b.writeUInt32BE(d.length); b.write(t, 4, "latin1"); d.copy(b, 8); b.writeUInt32BE(zlib.crc32(b.subarray(4, d.length + 8)), d.length + 8); return b; }; const head = Buffer.alloc(13); head.writeUInt32BE(width); head.writeUInt32BE(height, 4); head[8] = 8; head[9] = 2;
  fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk("IHDR", head), chunk("IDAT", zlib.deflateSync(raw)), chunk("IEND", Buffer.alloc(0))]));
}
export function imageOf(im) { const px = new Uint8Array(im.w * im.h * 3); for (let i = 0; i < im.w * im.h; i++) { const a = im.d[i * 4 + 3] / 255, back = ((i % im.w >> 4) + (Math.floor(i / im.w) >> 4)) % 2 ? 90 : 130; for (let q = 0; q < 3; q++) px[i * 3 + q] = im.d[i * 4 + q] * a + back * (1 - a); } return { width: im.w, height: im.h, px }; }
