# submodule-branch-hook

Git hooks for an aggregate repo that holds other repos as submodules.

Git pins each submodule to a commit and checks it out with a detached HEAD. It
does not remember which branch you were on. These two hooks do:

- **`pre-commit`** records the branch each submodule is on in `.gitmodules`, as
  part of every commit in the aggregate.
- **`post-checkout`** puts every submodule back on its pinned commit **and** on
  that branch, after each branch switch in the aggregate. It never moves to the
  latest commit of a branch, and never discards uncommitted or unpushed work.

## Add them to an aggregate repo

Run from the root of the aggregate, with the four hook files (`post-checkout`,
`post-merge`, `post-rewrite` and `pre-commit`) copied there:

```sh
mkdir -p .githooks
mv post-checkout post-merge post-rewrite pre-commit .githooks/
echo '* text eol=lf' > .githooks/.gitattributes   # keeps them working on Windows
chmod +x .githooks/*
git config core.hooksPath .githooks
git add .githooks
git add --chmod=+x .githooks/p*                   # needed if you do this on Windows
git commit -m "Add submodule hooks"
```

`post-merge` and `post-rewrite` only run `post-checkout` again, after a pull, merge
or rebase.

## After cloning the aggregate

Git does not enable hooks on clone, so run this once per clone. A plain clone is
enough; the second command downloads the submodules.

```sh
git config core.hooksPath .githooks
.githooks/post-checkout
```

## Daily use

Switch branches and commit inside a submodule as usual, then pin the result in
the aggregate:

```sh
git add path/to/submodule
git commit -m "..."
```

The branch is recorded for you. It is recorded only if the commit being pinned is
the one the submodule has checked out; otherwise the hook says so and keeps the
old branch name.

### When the pinned commit is not the latest on its branch

You are on the branch, at the pinned commit. `git status` in the submodule shows
"behind" once you have fetched. To build on the latest, pull before committing:

```sh
git -C path/to/submodule pull
git add path/to/submodule
git commit -m "Update submodule"
```

### Good to know

- Switching to an aggregate branch on the same commit, as `git checkout -b` does,
  leaves the submodules as they are, so you can start work in a submodule first
  and create the aggregate branch after. To put them back on their pins, run
  `.githooks/post-checkout`.
- If the branch name is the only change, git says "nothing to commit" the first
  time, because it checks before the hook's change counts. Commit again.
- `git pull` and `git rebase` in the aggregate leave a submodule alone if its pin
  and branch did not change, so they do not interrupt work in progress.
- `git commit path/to/submodule` cannot include a changed branch name, so the
  hook stops it. Use `git add` and then a plain `git commit`.
- Merging a feature branch of the aggregate into `main` brings the feature's
  submodule branch names along. After merging in the submodules too, switch them
  back to `main` and commit in the aggregate.

### When the pinned commit is not on the recorded branch

This happens if you pin a commit while the submodule is detached, commit with
`--no-verify`, or if the branch was rebased and force-pushed. The submodule comes
up detached. In the submodule, do one of these:

```sh
git checkout other-branch                         # a branch that already has the commit
git checkout -b new-branch                        # a new branch for it
git checkout main && git merge --ff-only <commit> # bring it into main
```

Push that branch, or it stays detached for everyone else. Then `git add` the
submodule and commit in the aggregate.

### When to run it by hand

Git runs no hook after these, so the submodules stay where they were and show up
as modified. Do not `git add` them; run `.githooks/post-checkout` instead.

- `git reset --hard`
- `git cherry-pick` or `git revert` of a commit that changes a pin
- finishing a merge that had conflicts

### Special submodules

- **Not wanted on this machine:** `git config submodule.<name>.active false`, and
  the hook will not clone or move it.
- **With submodules of its own:** those are not moved. The hook says so when they
  are out of date, and prints the command to update them.
- **Shallow clones** usually come up detached, because their history is too short
  to tell whether the pin is on the branch. The hook prints the command to get the
  full history.

## When post-checkout leaves a submodule alone

| State of the submodule | What the hook does |
| --- | --- |
| Uncommitted changes | Leaves it untouched and warns |
| A rebase, merge, cherry-pick, revert or bisect in progress | Leaves it untouched and warns |
| Detached HEAD with commits on no branch | Leaves it untouched and warns |
| Unpushed commits on the target branch | Keeps the branch, detaches at the pinned commit, and prints how to get back |
| Pinned commit is not on the recorded branch | Leaves the branch alone, detaches at the pinned commit, and prints how to fix it |
| No branch recorded | Detaches at the pinned commit and warns |

### Speed

With nothing to move, a switch costs a few hundredths of a second per submodule on
Windows, and less on macOS and Linux. Each submodule that does move adds about two
seconds on Windows, and a fraction of a second elsewhere.

## Tests

On Linux, macOS or Windows (in Git Bash):

```sh
tests/run.sh                                         # every case
for i in $(seq 50); do tests/random.sh $i; done      # random operations; silent if all is well
```

The `tests` workflow runs the first command on GitHub's Linux, macOS and Windows
machines. Start it by hand from the Actions tab.

## License

[MIT](LICENSE)
