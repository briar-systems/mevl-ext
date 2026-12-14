#!/bin/sh
# say whether a change may merge with no person reading it: it touches one entry and
# nothing else, and that entry lists no program it did not list before. a new entry that
# lists programs is for a person, as is anything outside ext/.
# usage: scope.sh <base>   prints "auto", or "review: " and why
base=$1
runs() { sed -n 's/^runs[[:space:]]*=[[:space:]]*\[\(.*\)\]/\1/p' | tr ',' '\n' | tr -d ' "' | sed '/^$/d' | sort -u; }

paths=$(git diff --name-only "$base")
outside=$(echo "$paths" | grep -v '^ext/[a-z0-9-]*/' | head -n 1)
[ -z "$outside" ] || { echo "review: it changes $outside, which is no entry's"; exit 0; }
ids=$(echo "$paths" | cut -d/ -f2 | sort -u)
[ "$(echo "$ids" | wc -l)" = 1 ] || { echo "review: it changes more than one entry"; exit 0; }
file=ext/$ids/extension.toml
[ -f "$file" ] || { echo "review: it removes an entry"; exit 0; }
old=$(git show "$base:$file" 2>/dev/null | runs)
new=$(runs < "$file")
more=$(echo "$new" | grep -vxF "$old" | sed '/^$/d' | tr '\n' ' ')
[ -z "$more" ] || { echo "review: $ids would start $more"; exit 0; }
echo auto
