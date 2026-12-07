#!/bin/sh

# herdr's worktrees.directory is shared by every repo, so pass the path to keep checkouts in <repo>/.worktrees/
herdr=${HERDR_BIN_PATH:-herdr}
WORKTREE_DIR=.worktrees

# The popup closes when the script exits, so hold it open long enough to read why
die() {
    printf '%s\n' "$*" >&2
    printf 'press enter to close' >&2
    read -r _
    exit 1
}

cd "${HERDR_ACTIVE_PANE_CWD:-.}" || die "cannot enter $HERDR_ACTIVE_PANE_CWD"
command -v fzf > /dev/null || die "fzf is not installed"

# herdr only starts worktrees from the main checkout, which git always lists first
root=$(git worktree list --porcelain 2> /dev/null | sed -n '1s/^worktree //p')
[ -n "$root" ] || die "not in a git repository"
cd "$root" || die "cannot enter $root"

# Prints the query on the first line and the picked branch, if any, on the second
picked=$(
    git for-each-ref --format='%(refname:lstrip=2)' refs/heads refs/remotes | grep -v '/HEAD$' |
        fzf --print-query --border=rounded --prompt='worktree > ' \
            --header='enter opens or creates; a name not listed becomes a new branch' \
            --preview 'git log --oneline --decorate --color=always -n 50 {}' --preview-window=right:65%
)
branch=$(printf '%s\n' "$picked" | sed -n 2p)
[ -n "$branch" ] || branch=$(printf '%s\n' "$picked" | sed -n 1p)
[ -n "$branch" ] || exit 0

# A remote branch gets a local copy that tracks it, unless one exists already
if git show-ref --verify --quiet "refs/remotes/$branch"; then
    remote=${branch%%/*}
    branch=${branch#*/}
    if ! git show-ref --verify --quiet "refs/heads/$branch"; then
        git fetch --quiet "$remote" "$branch" &&
            git branch --quiet --track "$branch" "$remote/$branch" || die "cannot track $remote/$branch"
    fi
fi

# A branch already checked out somewhere is opened there rather than added twice
existing=$(git worktree list --porcelain | awk -v ref="branch refs/heads/$branch" '
    /^worktree / { path = substr($0, 10) }
    $0 == ref    { print path; exit }
')

if [ -n "$existing" ]; then
    "$herdr" worktree open --cwd "$root" --path "$existing" --focus > /dev/null || die "herdr could not open $existing"
else
    path="$root/$WORKTREE_DIR/$(printf '%s' "$branch" | tr / -)"
    "$herdr" worktree create --cwd "$root" --branch "$branch" --path "$path" --focus > /dev/null ||
        die "herdr could not create $path"
fi
