#!/usr/bin/env bash
# update-from-host.sh: bring commits made in another host's ~/dotfiles into
# this clone, over SSH (the remote host needs no GitHub write access).
#
#   update-from-host.sh <user@host> [remote path, default: dotfiles]
#
# Fetches the remote clone's current branch into from/<user>@<host>, shows
# what is new, then fast-forwards or merges it into the current branch.
# Review, then `git push`. Afterwards `git pull --ff-only` on the remote host
# fast-forwards it onto the pushed commits. Uncommitted remote changes are
# not fetched: commit them there first (the script warns).
set -euo pipefail

usage() { sed -n '2,11s/^# \{0,1\}//p' "$0"; exit "${1:-0}"; }
[[ ${1-} == -h || ${1-} == --help ]] && usage
[[ $# -ge 1 && $# -le 2 && $1 == *@* ]] || usage 2

target="$1" path="${2:-dotfiles}"
cd "$(dirname "${BASH_SOURCE[0]}")"
user="${target%@*}" host="${target#*@}"
ref="from/${user}@${host%%.*}"

if [[ -n "$(git status --porcelain --untracked-files=no)" ]]; then
    echo "error: local clone has uncommitted changes; commit or stash first" >&2
    exit 1
fi

# Remote state, in one SSH round trip
remote=$(ssh -o BatchMode=yes "$target" \
    "git -C '$path' rev-parse --abbrev-ref HEAD && git -C '$path' status --porcelain")
branch="${remote%%$'\n'*}"
dirty="${remote#"$branch"}"
if [[ -n "${dirty//$'\n'/}" ]]; then
    echo "warning: $target:$path has uncommitted changes (not fetched):"
    printf '%s\n' "${dirty#$'\n'}" | sed 's/^/    /'
fi

git fetch --quiet "$target:$path" "+$branch:$ref"

new=$(git rev-list --count "HEAD..$ref")
if (( new == 0 )); then
    echo "nothing new on $target ($branch)"
    exit 0
fi
echo "$new new commit(s) from $target ($branch) -> $ref:"
git log --oneline --no-decorate "HEAD..$ref" | sed 's/^/    /'
git diff --stat "HEAD...$ref" | sed 's/^/    /'

if git merge --ff-only --quiet "$ref" 2>/dev/null; then
    echo "fast-forwarded $(git rev-parse --abbrev-ref HEAD) to $ref"
elif git merge --no-edit --quiet "$ref"; then
    echo "merged $ref into $(git rev-parse --abbrev-ref HEAD)"
else
    echo "conflict: resolve, then 'git commit' (or 'git merge --abort')" >&2
    exit 1
fi
echo "review with 'git log -p @{u}..', then 'git push'"
