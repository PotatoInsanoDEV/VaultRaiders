// node tools/preview/check.mjs [files...]   syntax and undefined-global check
import fs from "node:fs"; import path from "node:path"; import { compile } from "./luau.mjs"; import { GLOBALS } from "./globals.mjs";
const root = path.resolve(import.meta.dirname, "../..");
const walk = d => fs.readdirSync(d, { withFileTypes: true }).flatMap(e => e.isDirectory() ? walk(path.join(d, e.name)) : e.name.endsWith(".lua") ? [path.join(d, e.name)] : []);
const files = process.argv.length > 2 ? process.argv.slice(2) : walk(path.join(root, "src"));
let bad = 0;
for (const f of files) {
  try { for (const m of compile(fs.readFileSync(f, "utf8"), path.relative(root, path.resolve(f)), GLOBALS).problems) { console.log(m); bad++; } }
  catch (e) { console.log(e.message); bad++; }
}
console.log(bad ? `${bad} problem(s)` : `ok: ${files.length} files`); process.exit(bad ? 1 : 0);
