#!/bin/sh
# check every extension: that it loads, and that it colors its samples as its tests say.
# usage: check.sh [-w] [id...]   -w writes the samples' colors where there are none to compare
mide=${MIDE:-mide}
write=0
if [ "$1" = "-w" ]; then write=1; shift; fi
bad=0
for dir in ${@:-$(ls ext)}; do
    dir=ext/${dir#ext/}
    "$mide" ext check "$dir" > /dev/null || { bad=1; continue; }
    for sample in "$dir"/test/* "$dir"/test/.[!.]*; do
        case "$sample" in *.paint) continue ;; esac
        [ -f "$sample" ] || continue
        if [ ! -f "$sample.paint" ]; then
            if [ $write = 1 ]; then "$mide" ext paint "$dir" "$sample" > "$sample.paint"; continue; fi
            echo "$sample has no .paint to compare with"; bad=1; continue
        fi
        "$mide" ext paint "$dir" "$sample" | diff -u "$sample.paint" - || bad=1
    done
done
exit $bad
