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

if [ -n "$base" ]; then
    ids=$(git diff --name-only "$base" -- ext | cut -d/ -f2 | sort -u)
else
    ids=$(ls ext)
fi
for id in $ids; do
    dir=ext/$id
    # an entry that was removed has nothing to check
    [ -d "$dir" ] || continue
    case "$id" in *[!a-z0-9-]*) fail "$dir: a name is lowercase letters, digits and dashes"; continue ;; esac
    [ -f "$dir/extension.toml" ] || { fail "$dir: no extension.toml"; continue; }
    [ -f "$dir/main.mevl" ] || { fail "$dir: no main.mevl"; continue; }
    grep -q "^id[[:space:]]*=[[:space:]]*\"$id\"" "$dir/extension.toml" || fail "$dir: its id is not its folder's name"
    [ -z "$(find "$dir" -type l)" ] || fail "$dir: an entry holds no links"
    "$mevl" check --use "$api" "$dir/main.mevl" || bad=1
    if [ -n "$base" ] && git cat-file -e "$base:$dir/extension.toml" 2>/dev/null; then
        was=$(git show "$base:$dir/extension.toml" | version)
        now=$(version < "$dir/extension.toml")
        [ "$was" != "$now" ] || fail "$dir: it changed, and its version is still $now"
    fi
done
exit $bad
