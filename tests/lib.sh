# Each test runs in its own process and folder. HOOKS = folder with the two hooks.
unset GIT_CONFIG_COUNT ${!GIT_CONFIG_KEY_@} ${!GIT_CONFIG_VALUE_@}
W=$(mktemp -d); export HOME=$W GIT_CONFIG_GLOBAL=$W/gitconfig GIT_CONFIG_NOSYSTEM=1; cd "$W"
g() { git config --global "$@"; }
g user.name t; g user.email t@t; g protocol.file.allow always; g init.defaultBranch main; g advice.detachedHead false
FAILS=0
ci() { ( cd "$1" && printf '%s\n' "$3" > "$2" && git add -- "$2" && git commit -qm "$3" ); }
remote() { git init -q --bare "$W/$1.git"; git clone -q "$W/$1.git" "$W/w_$1" 2>/dev/null; ci "$W/w_$1" f c1; git -C "$W/w_$1" push -q origin main
  git -C "$W/w_$1" checkout -qb feat; ci "$W/w_$1" f feat1; git -C "$W/w_$1" push -q origin feat; git -C "$W/w_$1" checkout -q main; }
hooks() { mkdir -p .githooks; cp "$HOOKS/post-checkout" "$HOOKS/pre-commit" .githooks/; ln -sf post-checkout .githooks/post-merge; ln -sf post-checkout .githooks/post-rewrite; git config core.hooksPath .githooks; }
world() { remote api; git init -q "$W/agg"; cd "$W/agg"; git submodule --quiet add -b main "$W/api.git" api; hooks; git add .; git commit -qm base; }
# aggregate branch F: api on feat@feat1
feature() { git checkout -qb F; git -C "${1:-api}" checkout -q feat 2>/dev/null; git add -A; git commit -qm F; git checkout -q main; }
br() { git -C "$1" symbolic-ref -q HEAD | sed 's,^refs/heads/,,' | grep . || echo DETACHED; }
at() { git -C "$1" log -1 --format=%s 2>/dev/null; }
tip() { git -C "$1" log -1 --format=%s "refs/heads/$2" 2>/dev/null; }
rec() { git config -f .gitmodules "submodule.$1.branch"; }
is() { if [ "$2" = "$3" ]; then :; else echo "    ✗ $1: got [$2], expected [$3]"; FAILS=$((FAILS+1)); fi; }
on() { is "$1 state" "$(br "$1")@$(at "$1")" "$2"; }
clean() { is "aggregate status" "$(git status --porcelain --untracked-files=no | tr '\n' ';')" ""; }
has() { case "$2" in *"$3"*) ;; *) echo "    ✗ $1: [$2] lacks [$3]"; FAILS=$((FAILS+1));; esac; }
