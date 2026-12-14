#!/usr/bin/env bash
# a comment with a "quote" and a `tick`
set -euo pipefail
shopt -s nullglob

readonly VERSION="1.2.0"   # a comment after code
export LOG_LEVEL=${LOG_LEVEL:-info} PATH="$HOME/bin:$PATH"
declare -a files=()
count=0 mask=$((0xFF & 16#1f)) limit=1_000

usage() {
    echo "usage: $0 [-v] [--dry-run] <dir>...  it's \"quoted\" and costs \$5" >&2
    printf '%s\n' 'single quotes take no escape \' "$#" args, not a comment: a#b $# ${#files[@]}
    exit 2
}

function log-line {
    local level=$1 text=$'tab\there \'quoted\''; shift
    [[ $level == debug && $LOG_LEVEL != debug ]] && return 0
    echo "[$(date +%H:%M:%S)] ${level^^}: $*" `hostname` "last status $?"
}

while getopts ":vn:" opt; do
    case "$opt" in
        v) verbose=true ;;
        n) count=$OPTARG ;;
        \?|*) usage ;;
    esac
done
shift $((OPTIND - 1))
[ $# -gt 0 ] || { usage; exit $?; }
sleep 30 & echo $! > /tmp/watch.$$
docker exec -i cache sh -c 'rm -rf /var/cache/*' || kill $! $@

for dir in "$@" /tmp/cache-$USER $dir-old; do
    if [ ! -d "$dir" ] || test -z "${dir%/}"; then
        log-line warn "skipping ${dir:-${PWD}}"; continue
    elif (( count >= limit )); then
        break
    fi
    files+=("$dir"/*.txt)
    count=$((count+1)) rest=$((limit-count)) fallback=${dir:-${PWD}}
    find "$dir" -type f -name '*.log' -exec rm -- {} + 2>/dev/null || true
    apt-get install --yes --no-install-recommends git-lfs > /dev/null 2>&1 &
done

cat <<EOF > "$TMPDIR/report.txt"
A heredoc is read as code, so this text isn't a string
and for $count files the words if and done are colored.
EOF

until wait -n; do :; done
time npm test -- --exit --coverage
trap 'rm -f "$TMPDIR"/report.*; exit 130' INT TERM
exec "${EDITOR:-vi}" "${files[@]}"
