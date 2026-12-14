#!/usr/bin/env -S npx tsx
// a line comment with a "quote" and a /* that opens nothing
/* a block comment
   that runs on, with a // inside */ import type { Server } from "node:http";
import { EventEmitter } from 'node:events';
import config = require("./config.json");
export * as shapes from "./shapes";

declare module "express" {
  interface Request { user?: User; }
}
declare const VERSION: string;

const LIMIT = 0xFF_FF + 0b1010 + 0o17 + 1_000n;
const RATE: number = 1.5e-3 + 2E+10 + .5;

type Id = string | number | bigint | symbol;
type Result<T, E = Error> = { ok: true; value: T } | { ok: false; error: E };
type Unwrap<T> = T extends Promise<infer U> ? U : never;
type Keys = keyof typeof defaults;
export type Action = { type: "add"; id: Id } | { type: "drop" };
declare type Handler = (action: Action) => Promise<void>;

export interface User {
  readonly id: Id;
  name: string;
  tags?: string[];
  [extra: string]: unknown;
}

enum Mode { Fast = 1, Slow = Fast << 1 }

const defaults = { mode: Mode.Fast, retries: 3 } as const satisfies Record<string, any>;

function isUser(value: unknown): value is User {
  return typeof value === "object" && value !== null && "id" in value;
}

function assertUser(value: object): asserts value is User {
  if (!isUser(value)) throw new TypeError(`not a user: ${JSON.stringify(value)}`);
}

@Injectable({ scope: "root" })
export abstract class Store<T extends User = User> extends EventEmitter implements Iterable<T> {
  static #made = 0;
  private readonly items = new Map<Id, T>();
  protected constructor(@Inject(TOKEN) public name: string, private url?: URL) { super(); }
  abstract load(id: Id): Promise<Result<T>>;
  override emit(event: string, ...args: any[]): boolean { return super.emit(event, ...args); }
  get size(): number { return this.items.size; }
  find = (id: Id): T | undefined => this.items.get(id) ?? undefined;
  *[Symbol.iterator](): Generator<T, void, undefined> { yield* this.items.values(); }
}

namespace Text {
  export const banner = (user: User): string => `hello ${user.name},
    a template runs over lines and holds a \` and a 'quote'
    until here`;
  export const nested = (ids: Id[]) => `ids ${ids.map((id) => `<${id}>`).join(", ")} end`;
}

export async function main(server: Server, event: { type: string }): Promise<void> {
  await using lock = await acquire(server);
  const first = Array.from(defaults.retries.toString())[0]!;
  const input = <HTMLInputElement>document.querySelector("input[type='text']");
  for (const key of Object.keys(defaults) as Keys[]) console.log(key, event.type, input?.value);
  let nothing: null | undefined = void 0;
  const unique: unique symbol = Symbol(), same = Object.is(event.type, "close");
  if (event.type === 'close' || Number.isNaN(parseFloat(first))) return;
  setTimeout(() => main(server, { type: "retry" }), 1_000);
}

function Retry(handle: Handler): Handler {
  const fallback: Action = {
    type: "drop", // a key that starts its line is read as the keyword
  };
  return (action) => handle(action).catch(() => handle(fallback)).finally(() => console.log(action.type));
}
