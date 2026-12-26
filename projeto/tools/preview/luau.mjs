// Small Luau front end: parses the game's scripts, reports syntax errors and
// undefined globals, and compiles them to JavaScript for offline previews.
// Every Lua function becomes a generator so task.wait and :Wait() can suspend it.
// A call returns a plain value, or a JS array for several values.

const KEYWORDS = new Set(["and","break","do","else","elseif","end","false","for","function","if","in","local","nil","not","or","repeat","return","then","true","until","while"]);
const PUNCT = ["...","..=","//=","==","~=","<=",">=","->","::","..","+=","-=","*=","/=","%=","^=","//","+","-","*","/","%","^","#","<",">","=","(",")","{","}","[","]",";",":",",",".","?","|","&","@"];

export class LuaError extends Error {}

function lex(src, file) {
  const tokens = []; let i = 0, line = 1;
  const fail = m => { throw new LuaError(`${file}:${line}: ${m}`); };
  const longBracket = at => { const m = /^\[(=*)\[/.exec(src.slice(at, at + 40)); return m ? m[1].length : -1; };
  const readLong = level => {
    const close = "]" + "=".repeat(level) + "]", start = i + level + 2, stop = src.indexOf(close, start);
    if (stop < 0) fail("unfinished long string or comment");
    const text = src.slice(start, stop); line += text.split("\n").length - 1; i = stop + close.length; return text.replace(/^\r?\n/, "");
  };
  const escape = () => {
    const c = src[i++];
    const map = { n: "\n", t: "\t", r: "\r", a: "\x07", b: "\b", f: "\f", v: "\v", "\\": "\\", '"': '"', "'": "'", "`": "`", "{": "{", "\n": "\n" };
    if (c === "x") { const h = src.slice(i, i + 2); i += 2; return String.fromCharCode(parseInt(h, 16)); }
    if (c === "z") { while (/\s/.test(src[i])) { if (src[i] === "\n") line++; i++; } return ""; }
    if (c === "u") { const e = src.indexOf("}", i); const h = src.slice(i + 1, e); i = e + 1; return String.fromCodePoint(parseInt(h, 16)); }
    if (/\d/.test(c)) { let d = c; while (d.length < 3 && /\d/.test(src[i])) d += src[i++]; return String.fromCharCode(+d); }
    if (!(c in map)) fail("bad escape \\" + c);
    if (c === "\n") line++;
    return map[c];
  };
  while (true) {
    while (i < src.length && /\s/.test(src[i])) { if (src[i] === "\n") line++; i++; }
    if (i >= src.length) break;
    const c = src[i];
    if (src.startsWith("--", i)) {
      i += 2; const level = longBracket(i);
      if (level >= 0) readLong(level); else while (i < src.length && src[i] !== "\n") i++;
      continue;
    }
    if (/[A-Za-z_]/.test(c)) {
      const m = /^[A-Za-z_0-9]+/.exec(src.slice(i, i + 200))[0]; i += m.length;
      tokens.push({ t: KEYWORDS.has(m) ? "kw" : "name", v: m, line }); continue;
    }
    if (/\d/.test(c) || (c === "." && /\d/.test(src[i + 1]))) {
      const m = /^(0[xX][0-9a-fA-F_]+|0[bB][01_]+|(\d[\d_]*)?(\.[\d_]*)?([eE][+-]?\d+)?)/.exec(src.slice(i, i + 80))[0];
      i += m.length; tokens.push({ t: "num", v: Number(m.replace(/_/g, "")), line }); continue;
    }
    if (c === '"' || c === "'") {
      i++; let s = "";
      while (src[i] !== c) { if (i >= src.length || src[i] === "\n") fail("unfinished string"); if (src[i] === "\\") { i++; s += escape(); } else s += src[i++]; }
      i++; tokens.push({ t: "str", v: s, line }); continue;
    }
    if (c === "`") {
      i++; const parts = []; let s = "";
      while (src[i] !== "`") {
        if (i >= src.length) fail("unfinished template string");
        if (src[i] === "\\") { i++; s += escape(); }
        else if (src[i] === "{") {
          let depth = 1, j = i + 1; while (depth) { if (src[j] === "{") depth++; else if (src[j] === "}") depth--; j++; if (j > src.length) fail("unfinished template string"); }
          parts.push(s, src.slice(i + 1, j - 1)); s = ""; i = j;
        } else s += src[i++];
      }
      i++; parts.push(s); tokens.push({ t: "tpl", v: parts, line }); continue;
    }
    if (c === "[") { const level = longBracket(i); if (level >= 0) { const at = line; tokens.push({ t: "str", v: readLong(level), line: at }); continue; } }
    const p = PUNCT.find(p => src.startsWith(p, i));
    if (!p) fail("unexpected character " + JSON.stringify(c));
    i += p.length; tokens.push({ t: "op", v: p, line });
  }
  tokens.push({ t: "eof", v: "<end of file>", line });
  return tokens;
}

const BINARY = { or: [1, 1], and: [2, 2], "<": [3, 3], ">": [3, 3], "<=": [3, 3], ">=": [3, 3], "~=": [3, 3], "==": [3, 3], "..": [9, 8], "+": [10, 10], "-": [10, 10], "*": [11, 11], "/": [11, 11], "//": [11, 11], "%": [11, 11], "^": [14, 13] };
const NAMES = { "+": "add", "-": "sub", "*": "mul", "/": "div", "//": "idiv", "%": "mod", "^": "pow", "..": "cat", "<": "lt", "<=": "le", ">": "gt", ">=": "ge", "==": "eq", "~=": "ne" };
// Functions whose bodies only call these stay ordinary JS functions (much faster).
const PURE = new Set(["math", "Vector2", "Vector3", "Color3", "CFrame", "typeof", "type", "buffer", "bit32", "UDim2", "UDim"]);

export function compile(src, file, known) {
  const tokens = lex(src, file); let p = 0, ids = 0;
  const problems = [];
  const peek = () => tokens[p];
  const at = v => tokens[p].v === v && tokens[p].t !== "str" && tokens[p].t !== "num" && tokens[p].t !== "tpl";
  const fail = (m, tok = peek()) => { throw new LuaError(`${file}:${tok.line}: ${m}`); };
  const take = v => at(v) ? (p++, true) : false;
  const expect = (v, open) => { if (!take(v)) fail(`expected '${v}'${open ? ` (to close '${open.v}' at line ${open.line})` : ""}, got '${peek().v}'`); };
  const name = () => { const t = tokens[p]; if (t.t !== "name") fail(`expected a name, got '${t.v}'`); p++; return t.v; };

  let scope = null, fn = null;
  const open = () => { scope = { vars: new Map(), up: scope, fn }; };
  const close = () => { scope = scope.up; };
  const declare = n => { const js = `${n}$${++ids}`; scope.vars.set(n, js); fn.locals++; if (fn.locals > 60000) fail("too many locals"); return js; };
  const find = n => { for (let s = scope; s; s = s.up) if (s.vars.has(n)) { return s.vars.get(n); } return null; };
  const impure = () => { fn.pure = false; };

  // ---- types are parsed only to be skipped
  function type() {
    take("|") || take("&");
    simpleType();
    while (true) { if (take("?")) continue; if (at("|") || at("&")) { p++; simpleType(); continue; } break; }
  }
  function simpleType() {
    const t = peek();
    if (t.t === "str" || at("nil") || at("true") || at("false")) { p++; return; }
    if (take("{")) { while (!at("}")) { if (take("[")) { type(); expect("]"); expect(":"); type(); } else if (tokens[p + 1].v === ":" && t.t) { name(); expect(":"); type(); } else type(); if (!take(",") && !take(";")) break; } expect("}"); return; }
    if (take("(")) { while (!at(")")) { if (peek().t === "name" && tokens[p + 1].v === ":") { p += 2; } take("..."); type(); if (!take(",")) break; } expect(")"); if (take("->")) returnType(); return; }
    if (take("...")) { type(); return; }
    name(); while (take(".")) name();
    if (at("(") ) { p++; expression(); expect(")"); }
    if (take("<")) { while (!at(">")) { type(); if (!take(",")) break; } expect(">"); }
  }
  function returnType() { type(); }

  // ---- expressions. Each returns { js, multi } ; multi = may be several values
  const one = e => e.multi ? `F(${e.js})` : e.js;
  function table() {
    const openTok = peek(); expect("{");
    const array = [], hash = []; let tail = null;
    while (!at("}")) {
      if (take("[")) { const k = one(expression()); expect("]"); expect("="); hash.push(`[${k},${one(expression())}]`); }
      else if (peek().t === "name" && tokens[p + 1].v === "=" && tokens[p + 1].t === "op") { const k = name(); p++; hash.push(`[${JSON.stringify(k)},${one(expression())}]`); }
      else { const e = expression(); if (e.multi && at("}")) tail = e.js; else array.push(one(e)); }
      if (!take(",") && !take(";")) break;
    }
    expect("}", openTok);
    return { js: `T([${array.join(",")}],[${hash.join(",")}]${tail ? "," + tail : ""})` };
  }
  function args() {
    if (peek().t === "str") { return JSON.stringify(tokens[p++].v); }
    if (at("{")) return table().js;
    const openTok = peek(); expect("(");
    const list = [];
    while (!at(")")) { const e = expression(); if (e.multi && at(")")) list.push(`...M(${e.js})`); else list.push(one(e)); if (!take(",")) break; }
    expect(")", openTok); return list.join(",");
  }
  function primary() {
    const t = tokens[p]; let e;
    if (t.t === "name") {
      p++; const js = find(t.v);
      if (js) e = { js, lval: true, local: true };
      else { if (!known.has(t.v)) problems.push(`${file}:${t.line}: unknown global '${t.v}'`); e = { js: `G.${t.v}`, global: t.v, lval: true }; }
    } else if (take("(")) { const inner = expression(); expect(")", t); e = { js: `(${one(inner)})` }; }
    else fail(`unexpected '${t.v}'`);
    while (true) {
      const tok = peek();
      if (take(".")) { const k = JSON.stringify(peek().t === "kw" ? tokens[p++].v : name()); e = { js: `I(${one(e)},${k},${tok.line})`, obj: one(e), key: k, lval: true, root: e.root || e.global }; }
      else if (at("[")) { p++; const k = one(expression()); expect("]", tok); e = { js: `I(${one(e)},${k},${tok.line})`, obj: one(e), key: k, lval: true }; }
      else if (take(":")) { const k = JSON.stringify(name()); const o = one(e); impure(); e = { js: `(yield* CM(${o},${k},${tok.line},[${args()}]))`, multi: true, call: true }; }
      else if (at("(") || tok.t === "str" || at("{")) {
        if (at("(") && tok.line !== tokens[p - 1].line) fail("ambiguous call: '(' starts a new line");
        const pure = PURE.has(e.root || e.global);
        const f = one(e), a = args();
        if (pure) e = { js: `P(${f},${tok.line})(${a})`, multi: true, call: true };
        else { impure(); e = { js: `(yield* C(${f},${tok.line},[${a}]))`, multi: true, call: true }; }
      } else if (at("::")) { p++; type(); e = { js: one(e) }; }
      else return e;
    }
  }
  function simple() {
    const t = tokens[p];
    if (t.t === "num") { p++; return { js: `(${t.v})` }; }
    if (t.t === "str") { p++; let e = { js: JSON.stringify(t.v) }; if (at("::")) { p++; type(); } return e; }
    if (t.t === "tpl") {
      p++; const out = [];
      t.v.forEach((part, i) => {
        if (i % 2 === 0) out.push(JSON.stringify(part));
        else { const saved = [tokens.slice(), p]; const inner = lex(part, file); inner.forEach(x => x.line = t.line); tokens.splice(0, tokens.length, ...inner); p = 0; const e = expression(); if (peek().t !== "eof") fail("bad template expression"); tokens.splice(0, tokens.length, ...saved[0]); p = saved[1]; out.push(`S(${one(e)})`); }
      });
      return { js: `(${out.join("+")})` };
    }
    if (take("nil")) return { js: "undefined" };
    if (take("true")) return { js: "true" };
    if (take("false")) return { js: "false" };
    if (take("...")) { if (!fn.vararg) fail("'...' outside a vararg function"); return { js: "va", multi: true }; }
    if (at("{")) return table();
    if (take("function")) return { js: functionBody(t, false) };
    if (take("if")) {
      const c = one(expression()); expect("then"); const a = one(expression());
      if (at("elseif")) { tokens[p] = { ...tokens[p], v: "if" }; return { js: `(B(${c})?${a}:${one(simple())})` }; }
      expect("else"); return { js: `(B(${c})?${a}:${one(expression())})` };
    }
    return primary();
  }
  function expression(limit = 0) {
    let left;
    const t = peek();
    if (take("not")) left = { js: `!B(${one(expression(12))})` };
    else if (take("-")) left = { js: `neg(${one(expression(12))},${t.line})` };
    else if (take("#")) left = { js: `len(${one(expression(12))},${t.line})` };
    else left = simple();
    while (true) {
      const op = peek();
      if (op.t !== "op" && op.t !== "kw") break;
      const pr = Object.hasOwn(BINARY, op.v) ? BINARY[op.v] : null;
      if (!pr || pr[0] <= limit) break;
      p++; const a = one(left), right = one(expression(pr[1]));
      if (op.v === "and") { const v = `t${++ids}`; fn.temps.push(v); left = { js: `(B(${v}=${a})?${right}:${v})` }; }
      else if (op.v === "or") { const v = `t${++ids}`; fn.temps.push(v); left = { js: `(B(${v}=${a})?${v}:${right})` }; }
      else left = { js: `${NAMES[op.v]}(${a},${right},${op.line})` };
    }
    return left;
  }
  function functionBody(openTok, self, label) {
    const outer = fn; fn = { pure: true, temps: [], vararg: false, locals: 0, loop: 0 };
    open(); const params = [];
    if (self) params.push(declare("self"));
    if (take("<")) { while (!take(">")) p++; }
    const paren = peek(); expect("(");
    while (!at(")")) { if (take("...")) { fn.vararg = true; if (take(":")) type(); break; } params.push(declare(name())); if (take(":")) type(); if (!take(",")) break; }
    expect(")", paren); if (take(":")) returnType();
    if (fn.vararg) params.push("...va");
    const body = block(); expect("end", openTok); close();
    const mine = fn; fn = outer;
    const temps = mine.temps.length ? `let ${mine.temps.join(",")};` : "";
    return mine.pure ? `((${params.join(",")})=>{${temps}${body}})` : `L(function*(${params.join(",")}){${temps}${body}})`;
  }
  const pick = (list, count) => { // JS expressions for exactly `count` values
    const last = list[list.length - 1];
    if (list.length >= count || !last || !last.multi) { const out = list.map(one); while (out.length < count) out.push("undefined"); return { direct: out }; }
    return { spread: `[${list.slice(0, -1).map(one).concat(`...M(${last.js})`).join(",")}]` };
  };
  function assignTo(target, value) {
    if (target.local) return `${target.js}=${value};`;
    if (target.global) { problems.push(`${file}:${target.line}: assignment to global '${target.global}'`); return `${target.js}=${value};`; }
    return `SET(${target.obj},${target.key},${value},${target.line});`;
  }
  function expressionList() { const list = [expression()]; while (take(",")) list.push(expression()); return list; }
  function block() {
    open(); let out = "";
    while (true) {
      const t = peek();
      if (t.t === "eof" || at("end") || at("else") || at("elseif") || at("until")) break;
      if (take(";")) continue;
      if (take("return")) {
        let list = []; if (!(peek().t === "eof" || at("end") || at("else") || at("elseif") || at("until") || at(";"))) list = expressionList();
        take(";");
        if (!(peek().t === "eof" || at("end") || at("else") || at("elseif") || at("until"))) fail("code after 'return'");
        out += !list.length ? "return;" : list.length === 1 ? `return ${list[0].js};` : `return [${list.map((e, i) => i === list.length - 1 && e.multi ? `...M(${e.js})` : one(e)).join(",")}];`;
        break;
      }
      out += statement(t) + "\n";
    }
    close(); return `{${out}}`;
  }
  function statement(t) {
    if (take("local")) {
      if (take("function")) { const n = name(); const js = declare(n); return `let ${js};${js}=${functionBody(t, false)};`; }
      const names = [];
      do { names.push(name()); if (take("<")) { name(); expect(">"); } if (take(":")) type(); } while (take(","));
      if (!take("=")) return `let ${names.map(declare).join(",")};`;
      const values = pick(expressionList(), names.length), js = names.map(declare);
      if (values.spread) return `let [${js.join(",")}]=${values.spread};`;
      return `let ${js.map((n, i) => `${n}=${values.direct[i]}`).join(",")};` + values.direct.slice(js.length).map(v => v + ";").join("");
    }
    if (take("function")) {
      const first = tokens[p]; let target = { v: name() }; const js = find(target.v); let e = js ? { js, local: true } : { js: `G.${target.v}`, global: target.v, line: first.line }, self = false;
      if (!js && !at(".") && !at(":")) { problems.push(`${file}:${first.line}: assignment to global '${target.v}'`); }
      else if (!js && !known.has(target.v)) problems.push(`${file}:${first.line}: unknown global '${target.v}'`);
      while (at(".") || at(":")) { self = at(":"); p++; const k = JSON.stringify(name()); e = { js: `I(${e.js},${k},${t.line})`, obj: e.js, key: k, line: t.line }; if (self) break; }
      const body = functionBody(t, self); if (e.global) return `${e.js}=${body};`;
      return assignTo(e, body);
    }
    if (take("if")) {
      let out = `if(B(${one(expression())}))`; expect("then"); out += block();
      while (at("elseif")) { p++; out += `else if(B(${one(expression())}))`; expect("then"); out += block(); }
      if (take("else")) out += "else " + block();
      expect("end", t); return out;
    }
    if (take("while")) { const c = one(expression()); expect("do"); fn.loop++; const b = block(); fn.loop--; expect("end", t); return `while(B(${c}))${b}`; }
    if (take("repeat")) {
      // the condition may read the body's locals
      open(); fn.loop++; let body = ""; const inner = [];
      while (!at("until")) { if (peek().t === "eof") expect("until", t); if (take(";")) continue; const s = peek(); if (at("return")) { body += block().slice(1, -1); break; } body += statement(s) + "\n"; }
      expect("until", t); const c = one(expression()); fn.loop--; close();
      return `while(true){${body}if(B(${c}))break;}`;
    }
    if (take("do")) { const b = block(); expect("end", t); return b; }
    if (take("for")) {
      const names = [name()]; if (take(":")) type();
      if (take("=")) {
        const a = one(expression()); expect(","); const b = one(expression()); const c = take(",") ? one(expression()) : "1"; expect("do");
        open(); const js = declare(names[0]), id = ++ids; fn.loop++; const body = block(); fn.loop--; close(); expect("end", t);
        return `for(let i${id}=N(${a}),e${id}=N(${b}),s${id}=N(${c});s${id}>0?i${id}<=e${id}:i${id}>=e${id};i${id}+=s${id}){let ${js}=i${id};${body}}`;
      }
      while (take(",")) { names.push(name()); if (take(":")) type(); }
      expect("in"); const list = expressionList(); expect("do");
      open(); const js = names.map(declare); fn.loop++; const body = block(); fn.loop--; close(); expect("end", t);
      const source = list.length === 1 ? list[0].js : `[${list.map((e, i) => i === list.length - 1 && e.multi ? `...M(${e.js})` : one(e)).join(",")}]`;
      impure();
      return `for(const it${++ids} of ITER(${source},${t.line})){let [${js.join(",")}]=it${ids};${body}}`;
    }
    if (take("break")) { if (!fn.loop) fail("'break' outside a loop", t); return "break;"; }
    if (t.t === "name" && t.v === "continue" && !["=", ".", "(", ":", "[", ","].includes(tokens[p + 1].v)) { if (!fn.loop) fail("'continue' outside a loop", t); p++; return "continue;"; }
    if (t.t === "name" && (t.v === "type" || t.v === "export") && tokens[p + 1].t === "name") { take("export"); p++; name(); if (take("<")) while (!take(">")) p++; expect("="); type(); return ""; }
    const first = primary(); first.line = t.line;
    if (first.call && !at("=") && !at(",")) return first.js + ";";
    const op = peek();
    if (op.t === "op" && /^(\+|-|\*|\/|\/\/|%|\^|\.\.)=$/.test(op.v)) {
      p++; if (!first.lval) fail("cannot assign to this", op);
      const value = one(expression()), f = NAMES[op.v.slice(0, -1)];
      if (first.local) return `${first.js}=${f}(${first.js},${value},${t.line});`;
      const o = `o${++ids}`, k = `k${ids}`;
      return `{const ${o}=${first.obj},${k}=${first.key};SET(${o},${k},${f}(I(${o},${k},${t.line}),${value},${t.line}),${t.line});}`;
    }
    const targets = [first];
    while (take(",")) { const e = primary(); e.line = t.line; targets.push(e); }
    if (!at("=")) fail(`incomplete statement near '${peek().v}'`, t);
    p++; targets.forEach(e => { if (!e.lval) fail("cannot assign to this", t); });
    const values = pick(expressionList(), targets.length);
    if (targets.length === 1) return assignTo(first, values.spread ? `${values.spread}[0]` : values.direct[0]);
    const v = `v${++ids}`; return `{const ${v}=${values.spread || `[${values.direct.join(",")}]`};${targets.map((e, i) => assignTo(e, `${v}[${i}]`)).join("")}}`;
  }

  fn = { pure: false, temps: [], vararg: true, locals: 0, loop: 0 };
  const body = block();
  if (peek().t !== "eof") fail(`unexpected '${peek().v}'`);
  const temps = fn.temps.length ? `let ${fn.temps.join(",")};` : "";
  return { js: `return function*(script,...va){${temps}${body}}`, problems };
}
