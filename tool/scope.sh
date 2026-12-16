#!/bin/sh
# say whether a change may merge with no person reading it. a release is the tag its author
# pushed to a source only they can write to, so a later release of an entry the index has
# merges by itself, once check.sh holds. a new entry, a removed one, a new source, a program
# the entry did not list before, and anything outside index/ are for a person.
# usage: tool/scope.sh <base>   prints "auto", or "review: " and why
here=$(dirname "$0")
. "$here/lib.sh"
base=$(git merge-base "$1" HEAD) || { echo "review: the change does not come from the base"; exit 0; }

paths=$(git diff --name-only "$base")
[ "$(echo "$paths" | wc -l)" = 1 ] || { echo "review: it changes more than one file"; exit 0; }
file=$paths
echo "$file" | grep -qE '^index/[^/]+/[^/]+\.toml$' || { echo "review: it changes $file, which is no entry"; exit 0; }
[ -f "$file" ] || { echo "review: it removes $file"; exit 0; }
git cat-file -e "$base:$file" 2>/dev/null || { echo "review: $file is a new entry"; exit 0; }

# the entry as the base has it, beside the change's
was=$(mktemp)
trap 'rm -f "$was"' EXIT
git show "$base:$file" > "$was"
[ "$(field "$was" source)" = "$(field "$file" source)" ] || { echo "review: it moves $file to another source"; exit 0; }
more=$(runs_of "$file" | grep -vxF "$(runs_of "$was")" | paste -sd' ' -)
[ -z "$more" ] || { echo "review: $file would start $more"; exit 0; }
old=$(field "$was" tag)
new=$(field "$file" tag)
later "${old#v}" "${new#v}" || { echo "review: $new is not a later release than $old"; exit 0; }
echo auto
