# what the index's scripts share: reading an entry and a manifest, fetching a source at a
# commit, and the hash of what an install takes from it. sourced, never run.
#
# an entry is index/<owner>/<name>.toml:
#
#     source = "https://github.com/briar-systems/mide-ext-lua"
#     tag    = "v0.1.0"
#     commit = "5bbc129..."
#     hash   = "sha256:..."
#     mide   = "0.3.0"
#     api    = "1.0"
#     runs   = ["lua-language-server", "stylua", "lua"]
#
# each key once, at a line's start, a text in double quotes with no backslash, runs on one
# line. owner is the source's account, name its manifest's id. mide and api are each there
# when the manifest has them. everything but the path is checked against the source at commit.

# a text with no quote or backslash in it, as both an entry and a manifest write one
TEXT='"[^"\\]*"'

# a release of mide, major.minor.patch, as both an entry and a manifest write mide
RELEASE='"[0-9]+\.[0-9]+\.[0-9]+"'

# the line that keeps a file from being in the plain form, or nothing when it is
# ---
# $1: the file
# $2: the keys that hold a text, as an alternation (source|tag)
# $3: the pattern a value of api is
plain_odd() {
    odd=$(grep -Ev -e '^[[:space:]]*(#.*)?$' \
        -e "^($2)[[:space:]]*=[[:space:]]*$TEXT[[:space:]]*\$" \
        -e "^mide[[:space:]]*=[[:space:]]*$RELEASE[[:space:]]*\$" \
        -e "^api[[:space:]]*=[[:space:]]*$3[[:space:]]*\$" \
        -e "^runs[[:space:]]*=[[:space:]]*\\[[[:space:]]*($TEXT([[:space:]]*,[[:space:]]*$TEXT)*)?[[:space:]]*\\][[:space:]]*\$" "$1" | head -n 1)
    [ -z "$odd" ] || { echo "a line the index does not take: $odd"; return; }
    twice=$(sed -n 's/^\([a-z]*\)[[:space:]]*=.*/\1/p' "$1" | sort | uniq -d | head -n 1)
    [ -z "$twice" ] || echo "$twice is given twice"
}

# why an entry is not in the plain form, or nothing
entry_odd() { plain_odd "$1" 'source|tag|commit|hash' '"[0-9]+\.[0-9]+"'; }

# why a manifest is not in the plain form, or nothing. the first manifests wrote api as a
# whole number or major.minor in place of mide, and either is taken
manifest_odd() { plain_odd "$1" 'id|name|version|about' '([0-9]+|"[0-9]+\.[0-9]+")'; }

# a key's value in a plain file, without its quotes
# ---
# $1: the file
# $2: the key
field() { sed -n "s/^$2[[:space:]]*=[[:space:]]*\"\{0,1\}\([^\"]*\)\"\{0,1\}[[:space:]]*\$/\1/p" "$1" | head -n 1; }

# the programs in a plain file's runs, one a line, sorted
runs_of() { sed -n 's/^runs[[:space:]]*=[[:space:]]*\[\(.*\)\]/\1/p' "$1" | tr ',' '\n' | tr -d ' "' | sed '/^$/d' | LC_ALL=C sort -u; }

# a manifest's api as major.minor, a whole number n being n.0, or nothing when it has none
api_of() {
    v=$(field "$1" api)
    case "$v" in '') ;; *.*) echo "$v" ;; *) echo "$v.0" ;; esac
}

# the account a source belongs to: https://<host>/<owner>/<repository>, or nothing
owner_of() { echo "$1" | sed -n 's|^https://[^/]*/\([A-Za-z0-9._-]*\)/[A-Za-z0-9._-]*$|\1|p'; }

# the commit a source's tag names, through an annotated tag to what it tags, or nothing
tag_commit() {
    git ls-remote "$1" "refs/tags/$2" "refs/tags/$2^{}" 2>/dev/null |
        awk '{ c[$2] = $1 } END { if (c[t "^{}"] != "") print c[t "^{}"]; else print c[t] }' t="refs/tags/$2"
}

# the newest release tag of a source, v and a version of numbers only, or nothing
newest_tag() {
    git ls-remote --tags --refs "$1" 'v*' 2>/dev/null | sed -n 's|.*refs/tags/\(v[0-9][0-9.]*\)$|\1|p' |
        grep -E '^v[0-9]+(\.[0-9]+)*$' | sort -V | tail -n 1
}

# whether version $2 is later than $1
later() { [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -n 1)" = "$2" ]; }

# fetch a source at a commit into a new folder, its files checked out
# ---
# $1: the source
# $2: the commit
# $3: the folder, which must not exist
fetch_at() {
    git init -q "$3" &&
        git -C "$3" fetch -q --depth 1 "$1" "$2" 2>/dev/null &&
        git -C "$3" -c advice.detachedHead=false checkout -q FETCH_HEAD
}

# the files an install takes from a fetched source: every file the commit tracks but
# .github/, test/ and git's own dotfiles. a link or a submodule makes it refused
# ---
# $1: the folder fetch_at made
# ret: the paths, one a line, in byte order, or 1 when the source holds a link or submodule
installed() {
    tree=$(git -C "$1" ls-tree -r --full-tree HEAD) || return 1
    echo "$tree" | grep -qE '^(120000|160000) ' && return 1
    echo "$tree" | cut -f2- | grep -Ev '^(\.github/|test/|\.gitignore$|\.gitattributes$)' | LC_ALL=C sort
}

# the hash of what an install takes: sha256 of the lines "<sha256 of the file>  <path>",
# one a file in byte order of its path, as sha256sum writes them
# ---
# $1: the folder fetch_at made
hash_of() {
    paths=$(installed "$1") || return 1
    (cd "$1" && echo "$paths" | while IFS= read -r p; do sha256sum -- "$p"; done) |
        sha256sum | sed 's/ .*//; s/^/sha256:/'
}

# write an entry for a fetched source at a tag
# ---
# $1: the entry's file
# $2: the source
# $3: the tag
# $4: the commit
# $5: the folder fetch_at made
write_entry() {
    hash=$(hash_of "$5") || return 1
    mide=$(field "$5/extension.toml" mide)
    api=$(api_of "$5/extension.toml")
    runs=$(runs_of "$5/extension.toml" | sed 's/.*/"&"/' | paste -sd, - | sed 's/,/, /g')
    mkdir -p "$(dirname "$1")"
    {
        echo "source = \"$2\""
        echo "tag    = \"$3\""
        echo "commit = \"$4\""
        echo "hash   = \"$hash\""
        [ -z "$mide" ] || echo "mide   = \"$mide\""
        [ -z "$api" ] || echo "api    = \"$api\""
        echo "runs   = [$runs]"
    } > "$1"
}
