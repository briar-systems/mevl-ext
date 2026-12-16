# mide-ext

**Moving.** Each extension now lives in a repository of its own, `briar-systems/mide-ext-<name>`, and this repository is becoming an index that points at them (briar-systems/mide#8). Until a release of mide reads the index, the editor still installs from `ext/` here, so it stays, but it is frozen: CI refuses any change under it. Make a change in the extension's own repository:

- [c](https://github.com/briar-systems/mide-ext-c)
- [cpp](https://github.com/briar-systems/mide-ext-cpp)
- [csharp](https://github.com/briar-systems/mide-ext-csharp)
- [css](https://github.com/briar-systems/mide-ext-css)
- [diff](https://github.com/briar-systems/mide-ext-diff)
- [dockerfile](https://github.com/briar-systems/mide-ext-dockerfile)
- [fish](https://github.com/briar-systems/mide-ext-fish)
- [git](https://github.com/briar-systems/mide-ext-git)
- [gitignore](https://github.com/briar-systems/mide-ext-gitignore)
- [go](https://github.com/briar-systems/mide-ext-go)
- [html](https://github.com/briar-systems/mide-ext-html)
- [ini](https://github.com/briar-systems/mide-ext-ini)
- [java](https://github.com/briar-systems/mide-ext-java)
- [javascript](https://github.com/briar-systems/mide-ext-javascript)
- [json](https://github.com/briar-systems/mide-ext-json)
- [lua](https://github.com/briar-systems/mide-ext-lua)
- [mach](https://github.com/briar-systems/mide-ext-mach)
- [make](https://github.com/briar-systems/mide-ext-make)
- [markdown](https://github.com/briar-systems/mide-ext-markdown)
- [mevl](https://github.com/briar-systems/mide-ext-mevl)
- [php](https://github.com/briar-systems/mide-ext-php)
- [python](https://github.com/briar-systems/mide-ext-python)
- [ruby](https://github.com/briar-systems/mide-ext-ruby)
- [rust](https://github.com/briar-systems/mide-ext-rust)
- [shell](https://github.com/briar-systems/mide-ext-shell)
- [sql](https://github.com/briar-systems/mide-ext-sql)
- [toml](https://github.com/briar-systems/mide-ext-toml)
- [typescript](https://github.com/briar-systems/mide-ext-typescript)
- [yaml](https://github.com/briar-systems/mide-ext-yaml)
- [zig](https://github.com/briar-systems/mide-ext-zig)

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
./entries.sh main       what changed since main, each with a new version, or every entry when
                        the change reaches past ext/
./check.sh              loads every entry in the editor and compares the coloring of its samples
./check.sh -w lua       writes the coloring of samples that have none yet
./scope.sh main ann     whether the change since main, by the account ann, may merge by itself
```

`entries.sh` needs `mevl` on the PATH, or `MEVL` naming it. `check.sh` needs the editor, as `mide` or `MIDE`.

## Pull requests

A pull request is held to `entries.sh`, run from the main branch's own copy over the pull request's files, and the pull request's files are only read. A manifest is written one plain way, which `entries.sh` says when it is not: one of `id`, `name`, `version`, `about`, `api` and `runs` at the start of a line, each once, texts in double quotes with no backslash, and `runs` on one line.

An entry's program does what its author likes with the programs the entry lists and with the files open in the editor, so a change is read by a person unless it is by someone the entry is trusted to. `owners` names them: a line is an entry's name and then the accounts that own it. `scope.sh` says a pull request may merge with no person reading it when it is by one of the entry's owners, changes that one entry and nothing else, and lists no program the entry did not list before. The check says so on each pull request. A new entry, an entry with no owner, a new program in `runs`, a change to more than one entry, and anything outside `ext/` wait for a person. So does a change to `owners`.

Nothing merges by itself yet. That takes a workflow with the right to merge, started by the `pull_request_target` event, which GitHub blocks on a public repository until a policy of the organization allows it. Until then `scope.sh` only tells a maintainer which changes need no close reading.
