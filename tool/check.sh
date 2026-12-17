#!/bin/sh
# check entries against their sources: the tag names the commit, the hash is what an install
# takes from it, the manifest there agrees with the entry, and its program compiles against
# the mide on the PATH, using nothing an extension is held from. nothing of a source is run:
# mide ext compile compiles a program and does not start it.
# usage: tool/check.sh [base]   with a base commit, only the entries changed since it, each
#                               of which must also have a later release than the base's
here=$(dirname "$0")
. "$here/lib.sh"
base=$1
bad=0
fail() { echo "$1"; bad=1; }

files=$(ls index/*/*.toml 2>/dev/null)
if [ -n "$base" ]; then
    # what the change did is told from where it left the base, not from the base as it is now
    base=$(git merge-base "$base" HEAD) || exit 2
    files=$(git diff --name-only --diff-filter=d "$base" -- index)
fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

for file in $files; do
    # the path says whose an entry is and what it is called
    owner=$(echo "$file" | cut -d/ -f2)
    name=$(basename "$file" .toml)
    echo "$file" | grep -qE '^index/[A-Za-z0-9._-]+/[a-z0-9-]+\.toml$' || { fail "$file: an entry is index/<owner>/<name>.toml, its name lowercase letters, digits and dashes"; continue; }
    why=$(entry_odd "$file")
    [ -z "$why" ] || { fail "$file: $why"; continue; }
    source=$(field "$file" source)
    tag=$(field "$file" tag)
    commit=$(field "$file" commit)
    [ "$(owner_of "$source")" = "$owner" ] || { fail "$file: its source $source is not $owner's"; continue; }

    # the tag still names the commit, so what was pinned is what its author released
    [ "$(tag_commit "$source" "$tag")" = "$commit" ] || { fail "$file: $tag in $source does not name $commit"; continue; }
    dir=$work/$owner/$name
    fetch_at "$source" "$commit" "$dir" || { fail "$file: $source could not be fetched at $commit"; continue; }
    hash=$(hash_of "$dir") || { fail "$file: the source holds a link or a submodule"; continue; }
    [ "$hash" = "$(field "$file" hash)" ] || fail "$file: the hash of what an install takes is $hash"

    # the manifest at the commit says the same as the entry
    manifest=$dir/extension.toml
    [ -f "$manifest" ] && [ -f "$dir/main.mevl" ] || { fail "$file: the source has no extension.toml and main.mevl"; continue; }
    why=$(manifest_odd "$manifest")
    [ -z "$why" ] || { fail "$file: extension.toml: $why"; continue; }
    [ "$(field "$manifest" id)" = "$name" ] || fail "$file: the source's id is $(field "$manifest" id)"
    [ "v$(field "$manifest" version)" = "$tag" ] || fail "$file: the source's version at $tag is $(field "$manifest" version)"
    # mide and api are each recorded as the manifest says them, and it says at least one
    mide=$(field "$manifest" mide)
    api=$(api_of "$manifest")
    [ -n "$mide$api" ] || fail "$file: the source's manifest says no mide it needs"
    [ "$mide" = "$(field "$file" mide)" ] || fail "$file: the source's mide is ${mide:-not given}"
    [ "$api" = "$(field "$file" api)" ] || fail "$file: the source's api is ${api:-not given}"
    [ "$(runs_of "$manifest")" = "$(runs_of "$file")" ] || fail "$file: the source's runs are $(runs_of "$manifest" | paste -sd' ' -)"
    mide ext compile "$dir" || fail "$file: its program does not compile"

    # a changed entry is a later release than it was
    if [ -n "$base" ] && git cat-file -e "$base:$file" 2>/dev/null; then
        was=$(git show "$base:$file" | sed -n 's/^tag[[:space:]]*=[[:space:]]*"\(.*\)"/\1/p')
        later "${was#v}" "${tag#v}" || fail "$file: $tag is not later than $was"
    fi
done
exit $bad
