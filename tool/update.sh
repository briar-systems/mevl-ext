#!/bin/sh
# move an entry to its source's newest release tag, when there is a later one than it has.
# the source stays as it is: a release is the tag its author pushed, and nothing else.
# usage: tool/update.sh <entry>   prints the new tag when it moved, exits 1 when there is none
here=$(dirname "$0")
. "$here/lib.sh"
file=$1
source=$(field "$file" source)
now=$(field "$file" tag)

tag=$(newest_tag "$source")
[ -n "$tag" ] && later "${now#v}" "${tag#v}" || exit 1
commit=$(tag_commit "$source" "$tag")
[ -n "$commit" ] || exit 1

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fetch_at "$source" "$commit" "$work/src" || { echo "$source could not be fetched at $commit" >&2; exit 2; }
write_entry "$file" "$source" "$tag" "$commit" "$work/src" || { echo "$source holds a link or a submodule" >&2; exit 2; }
echo "$tag"
