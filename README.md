# mevl-ext

The extensions the editor installs from. Each is a folder under `ext/`, named by its id, holding an `extension.toml` and a `main.mevl`.

```
ext/lua/
    extension.toml    what it is, and the programs it may start
    main.mevl         the program that adds what it adds
    test/             samples, and beside each how it is colored
```

The editor keeps a clone of this repository and reads `ext/*/extension.toml` from it. Installing copies one folder, without its `test/`, after a question that names the programs in its `runs`. Bringing extensions up to date compares versions, and asks again when a newer version lists a program the installed one does not.

## An entry

```toml
id      = "lua"
name    = "Lua"
version = "0.1.0"
about   = "Lua: coloring, the language server, run and format"
api     = 1
runs    = ["lua-language-server", "stylua", "lua"]
```

- `id` is the folder's name: lowercase letters, digits and dashes.
- `version` changes whenever anything in the folder does. It is how an installed copy is known to be behind.
- `runs` lists every program the extension may start. A command line whose program is not listed is refused as the extension loads.
- An entry holds no links.

What a program can use is declared in `api/mide/`, one file for each module, written by the editor itself with `mide ext api api`. `doc/coloring.md` is the guide to a language's syntax.

## Checking

```
./entries.sh            every entry: its name, no links, and mevl check against api/
./entries.sh main       only what changed since main, each with a new version
./check.sh              loads every entry in the editor and compares the coloring of its samples
./check.sh -w lua       writes the coloring of samples that have none yet
./scope.sh main         whether the change since main may merge by itself
```

`entries.sh` needs `mevl` on the PATH, or `MEVL` naming it. `check.sh` needs the editor, as `mide` or `MIDE`.

## Pull requests

A pull request is held to `entries.sh`, run from the main branch's own copy over the pull request's files, so a pull request cannot change what it is held to. `scope.sh` then says whether it may merge with no person reading it: it changes one entry and nothing else, and the entry lists no program it did not list before. With the repository variable `AUTO_MERGE` set to `true` such a pull request is put in the merge queue once it passes, and lands when the queue has checked it on top of `main`. A new program in `runs`, a change to more than one entry, and anything outside `ext/` wait for a person.
