#!/usr/bin/env bash
# usage: tests/random.sh <seed> [steps]     e.g. for i in $(seq 50); do tests/random.sh $i; done
# Random operations; after each one: no commit made in a submodule may become unreachable,
# no uncommitted edit may vanish, and a quiet switch must land on pin + recorded branch.
D=$(cd "$(dirname "$0")"; pwd); export HOOKS=${HOOKS:-$(dirname "$D")}; . $D/lib.sh; RANDOM=$1; steps=${2:-60}; world >/dev/null 2>&1
n=0; made=(); log=(); dirty=; bad=0; aggs=(main)
pick() { eval "echo \${$1[\$((RANDOM % \${#$1[@]}))]}"; }
fail() { bad=1; echo "seed $SEED step $i: $1"; printf '   %s\n' "${log[@]: -7}"; }
SEED=$1
for ((i=1;i<=steps && !bad;i++)); do
  op=$((RANDOM%18)); expect=; before=$(git -C api for-each-ref --format="%(refname:lstrip=2) %(objectname)" refs/heads); was=$(cat api/f)
  busy=$(git ls-files -u | head -1)
  case $op in
    0|1) n=$((n+1)); ci api "file$n" "s$n" >/dev/null 2>&1 && made+=("$(git -C api rev-parse HEAD)"); L="api commit s$n";;
    2) b=b$((RANDOM%4)); git -C api checkout -q $b 2>/dev/null || git -C api checkout -qb $b 2>/dev/null; L="api checkout $b";;
    3) git -C api checkout -q --detach 2>/dev/null; L="api detach";;
    4) b=$(git -C api symbolic-ref -q HEAD) && git -C api push -q origin HEAD:$b 2>/dev/null; L="api push";;
    5) git add api; git commit -qm "p$i" >/dev/null 2>&1; L="agg add+commit";;
    6) git commit -qam "a$i" >/dev/null 2>&1; L="agg commit -a";;
    7) a=a$((RANDOM%4)); git checkout -qb $a >/dev/null 2>&1 && aggs+=($a); L="agg checkout -b $a";;
    8|9|10) a=$(pick aggs); old=$(git rev-parse HEAD); out=$(git checkout -q $a 2>&1) && [ "$old" != "$(git rev-parse HEAD)" ] && [ -z "$out" ] && expect=1; L="agg checkout $a  -> ${out:0:90}";;
    11) a=$(pick aggs); git merge -q -m m $a >/dev/null 2>&1 || git merge --abort 2>/dev/null; L="agg merge $a";;
    12) a=$(pick aggs); git rebase -q $a >/dev/null 2>&1 || git rebase --abort >/dev/null 2>&1; L="agg rebase $a";;
    13) git -C api fetch -q 2>/dev/null; L="api fetch";;
    14) git -C api pull -q --no-edit --no-rebase >/dev/null 2>&1 || git -C api merge --abort 2>/dev/null; L="api pull";;
    16) echo "dirty$i" >>api/f; L="edit api/f";;
    17) git -C api checkout -q -- f; L="discard edit";;
    15) .githooks/post-checkout >/dev/null 2>&1; L="run by hand";;
  esac
  case $op in 0|1|2|3|4|13|14|16|17) keep=(); all=$(git -C api rev-list --all HEAD); for c in "${made[@]}"; do case "$all" in *$c*) keep+=("$c");; esac; done; made=("${keep[@]}");; esac
  log+=("$i $L  => api $(br api) $(git -C api rev-parse --short HEAD) rec=$(rec api) pin=$(git rev-parse --short :api 2>/dev/null)")
  case $op in 5|6|7|8|9|10|11|12|15)
    case "$was" in *dirty*) [ "$was" = "$(cat api/f)" ] || fail "uncommitted edit changed";; esac
    while read -r b t; do [ -n "$b" ] || continue; now=$(git -C api rev-parse -q --verify "refs/heads/$b") || { fail "branch $b vanished"; continue; }
      [ "$now" = "$t" ] || git -C api merge-base --is-ancestor $now $t || git -C api merge-base --is-ancestor $now "refs/remotes/origin/$b" 2>/dev/null || fail "branch $b put on a commit that is not its own"; done <<<"$before";;
  esac
  if [ -n "$expect" ]; then
    [ "$(git -C api rev-parse HEAD)" = "$(git rev-parse :api)" ] || fail "quiet switch, but not on the pin"
    r=$(rec api); [ -z "$r" ] || [ "$(br api)" = "$r" ] || fail "quiet switch, but on $(br api) instead of $r"
  fi
  if [ ${#made[@]} -gt 0 ]; then
    all=$(git -C api rev-list --all HEAD; ) ; for c in "${made[@]}"; do case "$all" in *$c*) ;; *) git for-each-ref --format='%(refname)' refs/heads | while read r; do git -C api merge-base --is-ancestor $c "$(git rev-parse $r:api)" 2>/dev/null && echo y; done | grep -q y || fail "commit $c ($(git -C api log -1 --format=%s $c)) unreachable everywhere";; esac; done
  fi
done; exit $bad
