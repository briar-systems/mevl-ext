#!/bin/sh
# check the entries: that each is named as its folder is, holds no link, and is a program
# mevl accepts against what the editor declares in api/. this needs only mevl, and is what
# every pull request is held to. check.sh needs the editor too, and checks the coloring.
# MEVL names mevl and API the folder of declarations, when they are not mevl and api.
# usage: entries.sh [base]   with a base commit, only the entries changed since it, each of
#                            which must also have a version that is not the base's
mevl=${MEVL:-mevl}
api=${API:-api}
base=$1
bad=0
fail() { echo "$1"; bad=1; }
version() { sed -n 's/^version[[:space:]]*=[[:space:]]*"\(.*\)"/\1/p' | head -n 1; }

# a manifest is written one way, so that these scripts read of it what the editor does: each
# line a comment or one of six keys at the line's start, each key once, a text with no
# backslash in it, and runs a list of such texts on its one line
text='"[^"\\]*"'
plain() {
    odd=$(grep -Ev -e '^[[:space:]]*(#.*)?$' \
        -e "^(id|name|version|about)[[:space:]]*=[[:space:]]*$text[[:space:]]*\$" \
        -e '^api[[:space:]]*=[[:space:]]*[0-9]+[[:space:]]*$' \
        -e "^runs[[:space:]]*=[[:space:]]*\\[[[:space:]]*($text([[:space:]]*,[[:space:]]*$text)*)?[[:space:]]*\\][[:space:]]*\$" "$1" | head -n 1)
    [ -z "$odd" ] || { echo "a line the registry does not take: $odd"; return; }
    twice=$(sed -n 's/^\([a-z]*\)[[:space:]]*=.*/\1/p' "$1" | sort | uniq -d | head -n 1)
    [ -z "$twice" ] || echo "$twice is given twice"
}

every=$(ls ext)
ids=$every
if [ -n "$base" ]; then
    # what the change did is told from where it left the base, not from the base as it is now
    base=$(git merge-base "$base" HEAD) || exit 2
    ids=$(git diff --name-only "$base" -- ext | cut -d/ -f2 | sort -u)
    # only a change to what every entry is checked against is checked against every entry
    [ -n "$(git diff --name-only "$base" | grep -v '^ext/')" ] || every=$ids
fi
for id in $every; do
    dir=ext/$id
    # an entry that was removed has nothing to check
    [ -d "$dir" ] || continue
    case "$id" in *[!a-z0-9-]*) fail "$dir: a name is lowercase letters, digits and dashes"; continue ;; esac
    [ -f "$dir/extension.toml" ] || { fail "$dir: no extension.toml"; continue; }
    [ -f "$dir/main.mevl" ] || { fail "$dir: no main.mevl"; continue; }
    why=$(plain "$dir/extension.toml")
    [ -z "$why" ] || { fail "$dir/extension.toml: $why"; continue; }
    grep -q "^id[[:space:]]*=[[:space:]]*\"$id\"" "$dir/extension.toml" || fail "$dir: its id is not its folder's name"
    [ -z "$(find "$dir" -type l)" ] || fail "$dir: an entry holds no links"
    "$mevl" check --use "$api" "$dir/main.mevl" || bad=1
    # only an entry the change touched needs a new version
    if [ -n "$base" ] && echo "$ids" | grep -qx "$id" && git cat-file -e "$base:$dir/extension.toml" 2>/dev/null; then
        was=$(git show "$base:$dir/extension.toml" | version)
        now=$(version < "$dir/extension.toml")
        [ "$was" != "$now" ] || fail "$dir: it changed, and its version is still $now"
    fi
done
exit $bad
