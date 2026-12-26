// node tools/preview/stack.mjs <out.png> <a.png> <b.png> ... : pictures made by run.mjs, one under the other
import fs from "node:fs"; import zlib from "node:zlib"; import { sheet, png } from "./render.mjs";
const read = f => { const b = fs.readFileSync(f), w = b.readUInt32BE(16), h = b.readUInt32BE(20), d = []; for (let o = 8; o < b.length;) { const n = b.readUInt32BE(o); if (b.toString("latin1", o + 4, o + 8) === "IDAT") d.push(b.subarray(o + 8, o + 8 + n)); o += n + 12; } const raw = zlib.inflateSync(Buffer.concat(d)), px = new Uint8Array(w * h * 3); for (let y = 0; y < h; y++) px.set(raw.subarray(y * (w * 3 + 1) + 1, (y + 1) * (w * 3 + 1)), y * w * 3); return { width: w, height: h, px }; };
const [out, ...files] = process.argv.slice(2); png(sheet(files.map(read), 1), out);
