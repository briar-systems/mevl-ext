#!/bin/sh
# look for a later release of every entry, and open a pull request for each that moves its
# pin. one scope.sh finds needs no person merges once CI passes, one at a time, each from
# main as the last left it, so the main branch's rule that a change be up to date holds.
# the rest wait, with why.
#
# pull requests made with the workflow's token start no workflow, so CI is started on each
# by hand, which the token may do.
# needs gh, with GH_TOKEN, and a clone of the index on main with origin to push to.
# usage: tool/poll.sh
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
moved=0
held=0

# CI's run on a commit, once it shows, then how it ended
# ---
# $1: the branch it was started on
# $2: the commit
ci_on() {
    tries=0
    until id=$(gh run list --workflow ci.yml --branch "$1" --event workflow_dispatch --json databaseId,headSha \
        --jq "map(select(.headSha == \"$2\"))[0].databaseId // empty") && [ -n "$id" ]; do
        tries=$((tries + 1))
        [ $tries -lt 60 ] || return 1
        sleep 5
    done
    gh run watch "$id" --exit-status > /dev/null
}

for file in index/*/*.toml; do
    # every entry starts from main as it is now, which a merge before it may have moved
    git fetch -q origin main
    git checkout -q -B main origin/main
    tag=$(sh "$here/update.sh" "$file") || continue
    name=${file#index/}
    name=${name%.toml}
    branch=update/$name/$tag

    # a release already offered is left to the pull request it has
    if [ -n "$(gh pr list --head "$branch" --state all --json number --jq '.[].number')" ]; then
        git checkout -q -- "$file"
        continue
    fi

    git checkout -q -b "$branch"
    git commit -q -am "chore: $name is pinned to $tag"
    git push -q -u origin "$branch"
    scope=$(sh "$here/scope.sh" origin/main)
    gh pr create --head "$branch" --title "chore: $name is pinned to $tag" \
        --body "$name released $tag. This pins it, found by the index's poll. $scope" > /dev/null
    gh workflow run ci.yml --ref "$branch"

    if [ "$scope" != auto ]; then
        echo "$name $tag waits for a person: ${scope#review: }"
        held=$((held + 1))
        continue
    fi
    if ! ci_on "$branch" "$(git rev-parse HEAD)"; then
        gh pr comment "$branch" --body "CI did not pass, so this waits for a person." > /dev/null
        echo "$name $tag waits for a person: CI did not pass"
        held=$((held + 1))
        continue
    fi
    gh pr merge "$branch" --squash --delete-branch > /dev/null
    echo "$name is pinned to $tag"
    moved=$((moved + 1))
done
echo "$moved pinned, $held waiting"
