#!/usr/bin/env bash
# Runs every case in cases.sh, each in its own throwaway folder. Needs Linux.
# usage: tests/run.sh [name-filter]
D=$(cd "$(dirname "$0")"; pwd); export HOOKS=${HOOKS:-$(dirname "$D")}; p=0; f=0; bad=
for t in $(grep -o '^t_[a-z0-9_]*' $D/cases.sh | grep -E "${1:-.}"); do
  out=$(timeout 60 bash -c ". $D/lib.sh; . $D/cases.sh; $t 2>\$W/err; r=\$FAILS; [ \$r = 0 ] || tail -n 4 \$W/err | sed 's/^/      stderr: /'; exit \$r" 2>&1); r=$?
  if [ $r = 0 ]; then p=$((p+1)); echo "ok    ${t#t_}"; else f=$((f+1)); echo "FAIL  ${t#t_} ($r)"; fi
  [ -n "$out" ] && echo "$out" | cut -c1-230
done; echo; echo "$p passed, $f failed"
