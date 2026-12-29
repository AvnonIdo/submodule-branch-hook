#!/usr/bin/env bash
# Runs every case in cases.sh, each in its own throwaway folder.
# usage: [JOBS=n] tests/run.sh [name-filter]
D=$(cd "$(dirname "$0")" && pwd); export D HOOKS=${HOOKS:-$(dirname "$D")}
out=$(mktemp -d); export out
one() {
  limit=; command -v timeout >/dev/null && limit="timeout 300"
  $limit bash -c '. "$D/lib.sh"; . "$D/cases.sh"; '"$1"' 2>"$W/err"; r=$FAILS; [ $r = 0 ] || tail -n 6 "$W/err" | sed "s/^/      stderr: /"; cd /; rm -rf "$W"; exit $r' >"$out/$1" 2>&1
  r=$?; [ $r = 0 ] && echo "ok    ${1#t_}" || { echo "FAIL  ${1#t_} ($r)"; touch "$out/$1.failed"; }
  cut -c1-300 "$out/$1"
}
if [ "$1" = --one ]; then out=$3; one "$2"; exit; fi
grep -o '^t_[a-z0-9_]*' "$D/cases.sh" | tr -d '\r' | grep -E "${1:-.}" | xargs -P "${JOBS:-4}" -I{} bash "$0" --one {} "$out"
total=$(ls "$out" | grep -vc failed); failed=$(ls "$out" | grep -c failed)
echo; echo "$((total-failed)) passed, $failed failed"; rm -rf "$out"; [ "$failed" = 0 ]
