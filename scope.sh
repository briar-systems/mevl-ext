#!/bin/sh
# say whether a change may merge with no person reading it. an entry's program does what its
# author likes with the programs the entry lists and with the files open in the editor, so
# what bounds a change is who made it: it may merge by itself only when it is by one of the
# entry's owners, touches that one entry and nothing else, and lists no program the entry
# did not list before. a new entry, an entry with no owner, and anything outside ext/ are
# for a person.
#
# owners is a file of lines, each an entry's name and then the accounts that own it. it is
# read from the main branch's copy, never the change's.
# usage: scope.sh <base> <author> [owners]   prints "auto", or "review: " and why
base=$1
author=$2
owners=${3:-owners}
base=$(git merge-base "$base" HEAD) || { echo "review: the change does not come from the base"; exit 0; }
runs() { sed -n 's/^runs[[:space:]]*=[[:space:]]*\[\(.*\)\]/\1/p' | tr ',' '\n' | tr -d ' "' | sed '/^$/d' | sort -u; }

paths=$(git diff --name-only "$base")
outside=$(echo "$paths" | grep -v '^ext/[a-z0-9-]*/' | head -n 1)
[ -z "$outside" ] || { echo "review: it changes $outside, which is no entry's"; exit 0; }
ids=$(echo "$paths" | cut -d/ -f2 | sort -u)
[ "$(echo "$ids" | wc -l)" = 1 ] || { echo "review: it changes more than one entry"; exit 0; }
file=ext/$ids/extension.toml
[ -f "$file" ] || { echo "review: it removes an entry"; exit 0; }
git cat-file -e "$base:$file" 2>/dev/null || { echo "review: $ids is a new entry"; exit 0; }
[ -n "$author" ] && [ -f "$owners" ] && awk -v id="$ids" -v who="$author" \
    '$1 == id { for (i = 2; i <= NF; i++) if (tolower($i) == tolower(who)) ok = 1 } END { exit !ok }' "$owners" ||
    { echo "review: $ids is not owned by who changed it"; exit 0; }
old=$(git show "$base:$file" | runs)
new=$(runs < "$file")
more=$(echo "$new" | grep -vxF "$old" | sed '/^$/d' | tr '\n' ' ')
[ -z "$more" ] || { echo "review: $ids would start $more"; exit 0; }
echo auto
