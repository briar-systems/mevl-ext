#!/usr/bin/env node
// a line comment with a "quote" and a /* that opens nothing
/* a block comment
   that runs on, with a // inside */ import fs from "node:fs";
import { readFile as read, writeFile } from 'node:fs/promises';
import * as path from "node:path";
export * from './util.js';

const MAX_SIZE = 0xFF_FF + 0b1010 + 0o17 + 1_000_000n;
const RATE = 1.5e-3 + 2E+10 + .5 + 0x1E+2;
let nothing = null ?? undefined, flags = [true, false, NaN, -Infinity];

/**
 * A doc comment.
 * @param {string} name
 */
export default async function greet(name = "world", ...rest) {
  const text = `hello ${name},
    a template runs over lines and holds a \` and a "quote"
    until here`, after = 1;
  const nested = `outer ${rest.map((r) => `inner ${r}`).join(", ")} end`;
  const word = name ? 'it\'s' : "say \"hi\"";
  const quoted = /["']/.test(name);
  return text.length / 2 + after / word.length;
}

function logged(target, context) {
  return function (...args) { console.log(context.name); return target.apply(this, args); };
}

class Counter extends EventTarget {
  static #made = 0;
  #count = 0;
  @logged
  increment(by = 1) { this.#count += by; return this; }
  get count() { return this.#count; }
  set count(value) { this.#count = Number(value); }
  static of(value) { const c = new Counter(); c.count = value; Counter.#made++; return c; }
}

function* walk(tree) {
  for (const node of tree.children ?? []) yield* walk(node);
  for (const key in tree) if (typeof tree[key] === "function") delete tree[key];
  label: do { tree = tree.parent; continue label; } while (tree instanceof Node);
}

const cache = new Map(Array.from([["a", 1]], ([k, v]) => [k, v * 2]));
cache.set("b", cache.get("a") ?? 0);
const config = JSON.parse(await read(new URL("./config.json", import.meta.url), "utf8"));
const view = <Panel title="Counter" hidden={false}>It's {config.name}</Panel>;

function Panel({ title }) {
  const loaded = import(`./panels/${title}.js`).then((mod) => mod.default);
  return loaded.catch(console.error).finally(() => cache.delete(title));
}

try {
  if (!config.items?.length) throw new TypeError(`no items in ${path.basename(".")}`);
  switch (config.mode) {
    case "fast": setTimeout(() => void greet(), 100); break;
    default: debugger;
  }
} catch ({ message }) {
  var failed = isNaN(parseInt(message, 10)) || message !== "";
} finally {
  writeFile("out.txt", String(failed), { encoding: "utf8" });
}
