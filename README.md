# submodule-branch-hook

A git hook for an aggregate repo that holds other repos as submodules.

Git checks submodules out at a pinned commit with a detached HEAD. After each
branch switch in the aggregate, this hook puts every submodule on its pinned
commit **and** on the branch named in `.gitmodules`. It never moves to the
latest commit of a branch, and it never discards uncommitted or unpushed work.

## Add it to an aggregate repo

Run from the root of the aggregate, with `post-checkout` copied there:

```sh
mkdir -p .githooks
mv post-checkout .githooks/
chmod +x .githooks/post-checkout
ln -s post-checkout .githooks/post-merge   # also run after git pull
git config core.hooksPath .githooks
git add .githooks
git commit -m "Add submodule branch hook"
```

Then, on each branch of the aggregate, set the branch of each submodule:

```sh
git submodule set-branch --branch my-feature path/to/submodule
git add .gitmodules
git commit -m "Set submodule branches"
```

A submodule with no branch set stays detached at its pinned commit.

## After cloning the aggregate

Git does not enable hooks on clone, so run this once per clone. A plain clone is
enough; the second command downloads the submodules.

```sh
git config core.hooksPath .githooks
.githooks/post-checkout
```

## When it leaves a submodule alone

| State of the submodule | What the hook does |
| --- | --- |
| Uncommitted changes | Leaves it untouched and warns |
| Detached HEAD with commits on no branch | Leaves it untouched and warns |
| Unpushed commits on the target branch | Keeps the branch, detaches at the pinned commit, and prints how to get back |
