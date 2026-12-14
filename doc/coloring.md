# Coloring a language

An extension adds a language with `language.add`, and the `syntax` it gives says how the language's text is colored. This is all of what a syntax can say and how the editor reads it.

```
use mide.language

language.add(language.spec{
    id: "lua",
    name: "Lua",
    files: [".lua"],
    comment: "--",
    syntax: language.syntax{
        keywords: ["local", "function", "end"],
        constants: ["nil", "true", "false"],
        regions: [
            language.region{open: "--[%[", close: "]%]", class: "comment", lines: true, level: "="},
            language.region{open: "--", class: "comment"},
            language.region{open: "\"", close: "\"", escape: "\\"},
        ],
        calls: true,
    },
})
```

## Classes

Every byte of a line is given one class, and a person's settings give each class its color.

| Class | Letter in `mide ext paint` | Meant for |
|---|---|---|
| `plain` | blank | everything else |
| `keyword` | `k` | the words of the language |
| `type` | `t` | names of types |
| `function` | `f` | names that are called |
| `constant` | `c` | `true`, `nil`, names in capitals |
| `number` | `n` | numbers |
| `string` | `s` | text |
| `comment` | `#` | comments |
| `attribute` | `a` | attributes, decorators, labels, lifetimes |
| `comptime` | `$` | what runs before the program does: directives, macros, builtins |
| `punct` | `.` | every other byte that is not a letter, a digit or a blank |

## How a line is read

The editor goes along a line from its start. At each place that is not a blank it takes the first of these that fits:

1. **A region.** Every region whose `open` stands here is a candidate, and the one with the longest `open` is taken. Its text runs to its `close`.
2. **A mark.** The marks are tried in the order they are written.
3. **A number.** A digit that does not follow a word byte starts one, and so does a `.` before a digit. It runs over digits, letters, `_`, a `.` before a digit, and a sign after `e` or `E`, or after `p` when it starts `0x`. With `numbers: false` there are no numbers, and a digit starts a word.
4. **A word.** Letters, digits, `_`, any byte above 127, and the bytes of `extra`. A byte of `extra` that stands before a digit at the start of a word is a sign and not part of one, so with `extra: "-"` the text `-12` is `punct` and a number, while `col-2` is one word.
5. Anything else is one byte of `punct`.

A word gets its class from the first of these that fits:

1. A `lead` whose mark stands before it.
2. A `follow` with `over` whose mark stands after it.
3. It is listed: `keywords`, `types`, `constants`, `functions`, or one of `others`. A word of an `others` group with `first` counts only as the first thing on its line.
4. A `follow` whose mark stands after it.
5. `shouts`: it starts with a capital, is longer than one byte and has no small letter. It is a `constant`.
6. `capitals`: it starts with a capital. It is a `type`.
7. `calls`: a `(` stands right after it. It is a `function`.
8. It is `plain`.

A word listed twice keeps the class it was given first, and the `others` are given before the four named lists.

## Regions

A region is text between two marks: a comment or a string.

| Field | Means |
|---|---|
| `open` | the mark it starts at |
| `close` | the mark it ends at. Left out, it ends with its line |
| `class` | what its text is colored as. `"string"` when left out |
| `escape` | one byte that takes the byte after it as it stands, so `\"` does not end a string |
| `lines` | it runs on past the end of a line until its close. Without this it ends with its line whether or not its close was found |
| `nest` | its `open` inside it opens another, which its `close` ends first, as `/* /* */ */` in Rust |
| `level` | one byte. A `%` in `open` and in `close` stands for any number of that byte, none included, and the close takes exactly as many as the open had. `open: "[%[", close: "]%]", level: "="` is Lua's `[[ ]]`, `[=[ ]=]`, `[==[ ]==]` |
| `most` | the most characters there may be between its marks. Text that starts as one and has no close that near on its line is not one. `most: 1` on `'` takes `'a'` and `'é'` and keeps Rust's `'a` from being read as a character |
| `apart` | it opens only at the start of a line or after a blank, as `#` does in a shell, where `a#b` is no comment |
| `first` | it opens only as the first thing on its line that is not a blank |
| `flush` | it opens only where its line starts, with no blank before it, as a `+` line of a diff |
| `twice` | its `close` written twice is not its close, as `''` is a quote inside SQL's `'...'` and `""` inside C#'s `@"..."` |

Things worth knowing:

- An `open` that starts with a letter, as `r"` does, is found only at the start of a word. `for"` does not open it.
- Nothing inside a region is colored as anything but the region's class.
- Put the more particular region first when two have the same `open`. When the opens differ in length the longer one wins wherever it is written, so `"""` beats `"`.
- A region with `most` is only taken when its close is on the same line.
- A language has at most 255 regions.

## Marks

A mark starts something of another kind: a decorator, a directive, a heading.

| Field | Means |
|---|---|
| `lead` | the mark |
| `class` | what it and what it leads are colored as. `"attribute"` when left out |
| `line` | it leads the rest of its line. Left out, it leads the word right after it, and is no mark when no word stands there |
| `lone` | it is colored alone, whatever follows it. This is how a fixed token is colored: a shell's `$?`, PHP's `?>` |
| `first` | it is a mark only as the first thing on its line that is not a blank |
| `flush` | only where its line starts, with no blank before it |
| `apart` | only at the start of a line or after a blank, so `a&b` holds no `&` mark |
| `blanks` | blanks may stand between it and the word it leads, as in C's `#  define` |
| `named` | the word it leads starts as a name does, not with a digit, so `[1` is no `[` mark |

`language.mark{lead: "@"}` colors `@decorator`. `language.mark{lead: "#", class: "comptime", first: true}` colors `#include` in C and leaves a `#` further along the line alone.

## Follows

A follow says what a word is by the mark after it.

| Field | Means |
|---|---|
| `mark` | the mark. A blank at its end stands for the end of the line too, so `": "` fits `key: x` and `key:` and not `a:b` |
| `class` | what the word is colored as. `"function"` when left out |
| `blanks` | blanks may stand between the word and the mark |
| `first` | only for a word that is the first thing on its line, as a key of a settings file is |
| `over` | it holds for a listed word too, so the `on:` of a YAML file is a key though `on` is listed |

`language.follow{mark: "!(", class: "comptime"}` colors the `println` of `println!(`. Only the word is colored, never the mark.

## Leads

A lead says what a word is by the mark before it. Leads are tried before the listed words, so they are how a word stops being a keyword in a place where it is a name.

| Field | Means |
|---|---|
| `mark` | the mark, as `"."` or `"def "`. One that starts with a letter is found only as a word of its own, so `"def "` does not fit after `undef ` |
| `class` | what the word is colored as. `"plain"` when left out |
| `blanks` | blanks may stand between the mark and the word. The blanks the mark ends in are then the fewest there must be |

`language.lead{mark: "."}` makes the word after a dot plain: `event.type` is no keyword and Go's `r.Name` no type. With class `"plain"` the word is still a `function` before a `(` where the language has `calls`, so `list.append(` keeps its color. `language.lead{mark: "def ", class: "function", blanks: true}` colors the name a Python or Ruby `def` gives.

## The rest of a syntax

| Field | Means |
|---|---|
| `extra` | bytes that are part of a word beside letters, digits and `_`. `"-"` for a language whose names have dashes |
| `fold` | its words are the same in capitals and small letters, as SQL's are. Write the listed words in small letters |
| `capitals`, `shouts`, `calls` | the shape rules above |
| `numbers` | `false` for a language with no numbers, as a list of file patterns is, so a digit starts a word |

## What it cannot do

The editor reads a line knowing only which region the line before left open. That is quick and never wrong after an edit, and it rules some things out:

- A region whose end is named where it starts: a shell heredoc, a C++ raw string with a delimiter.
- Anything that needs the meaning of the code: a `/` that starts a regular expression and not a division, a type that is a plain small word.
- Coloring inside a string, as the `{name}` of a format string.
- A region that knows of strings or brackets inside it. An attribute `#[error("a ] b")]` written as a region ends at the first `]`, so attributes are better as marks.

A language server that offers semantic tokens colors over what the syntax gives, and that is where those belong.

## Checking

```
mide ext check ext/lua
mide ext paint ext/lua ext/lua/test/sample.lua
```

`check` loads the extension and says what it adds. `paint` prints each line of a file and under it a letter for the class of each byte. Each extension here keeps a sample of its language in `test/`, and beside it the same file with `.paint` after its name, which holds what `paint` printed when the coloring was last looked over. `./check.sh` compares them, and `./check.sh -w` writes a `.paint` where there is none.
