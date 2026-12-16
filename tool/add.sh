#!/bin/sh
# write the entry of an extension the index does not have yet, at its newest release tag or
# the one given. the entry is then a pull request a person reads, as every new one is.
# usage: tool/add.sh <source> [tag]   prints the entry's path
here=$(dirname "$0")
. "$here/lib.sh"
source=$1
tag=${2:-$(newest_tag "$1")}

owner=$(owner_of "$source")
[ -n "$owner" ] || { echo "a source is https://<host>/<owner>/<repository>: $source" >&2; exit 1; }
[ -n "$tag" ] || { echo "$source has no release tag, v and its version" >&2; exit 1; }
commit=$(tag_commit "$source" "$tag")
[ -n "$commit" ] || { echo "$source has no tag $tag" >&2; exit 1; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fetch_at "$source" "$commit" "$work/src" || { echo "$source could not be fetched at $commit" >&2; exit 1; }
id=$(field "$work/src/extension.toml" id)
case "$id" in ''|*[!a-z0-9-]*) echo "$source: its id is lowercase letters, digits and dashes" >&2; exit 1 ;; esac

file=index/$owner/$id.toml
[ ! -e "$file" ] || { echo "$file is in the index already" >&2; exit 1; }
write_entry "$file" "$source" "$tag" "$commit" "$work/src" || { echo "$source holds a link or a submodule" >&2; exit 1; }
echo "$file"
