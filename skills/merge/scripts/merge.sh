#!/usr/bin/env bash
# Merges a GitHub pull request the way the merge skill describes, in one command: it refuses a draft, a
# conflict, requested changes or a check not passing; trials the squash on the latest base and runs the
# checks there, unless the base has not moved past a head already checked; then merges pinned to the head
# that passed. Run it from the repository; it prints one line per step and stops, merging nothing, at the
# first that fails.
#
#   merge.sh <pr number> --checks "<checks command>" [--checked <sha>] [--subject "<subject>"] [--delete-branch]
#
# --checked is the head the full checks passed on in this session; with an unmoved base it skips the trial.
# --delete-branch then deletes the pull request's branch on origin and locally, each only while it holds
# nothing beyond the merged head, and keeps a local branch that a worktree has checked out.
set -uo pipefail

stop() { echo "stop: $*" >&2; exit 1; }

n=${1:-}
[[ $n =~ ^[0-9]+$ ]] || { echo "usage: merge.sh <pr number> --checks \"<command>\" [--checked <sha>] [--subject \"<subject>\"] [--delete-branch]"; exit 2; }
shift
checks="" checked="" subject="" delete=""
while [ $# -gt 0 ]; do
  case $1 in
    --checks) checks=${2:-}; shift 2 ;;
    --checked) checked=${2:-}; shift 2 ;;
    --subject) subject=${2:-}; shift 2 ;;
    --delete-branch) delete=1; shift ;;
    *) echo "unknown option: $1"; exit 2 ;;
  esac
done
[ -n "$checks" ] || stop "--checks is required: the checks from the settings"

# GitHub computes mergeable after a push, so UNKNOWN is read again a few times.
for try in 1 2 3 4 5; do
  pr=$(gh pr view "$n" --json headRefOid,baseRefName,isDraft,mergeable,reviewDecision,headRefName,title \
    --jq '[.headRefOid, .baseRefName, .isDraft, .mergeable, (.reviewDecision // "" | if . == "" then "NONE" else . end), .headRefName, .title] | join("\t")') \
    || stop "cannot read pull request #$n"
  IFS=$'\t' read -r sha base draft mergeable review head title <<< "$pr"
  [ "$mergeable" = UNKNOWN ] && [ "$try" -lt 5 ] && { sleep 2; continue; }
  break
done
echo "pr: #$n \"$title\", head $sha onto $base"
[ "$draft" = true ] && stop "#$n is a draft"
[ "$mergeable" = CONFLICTING ] && stop "#$n conflicts with $base: update the branch first"
[ "$mergeable" = MERGEABLE ] || stop "GitHub has not worked out whether #$n can merge ($mergeable): run it again"
[ "$review" = CHANGES_REQUESTED ] && stop "changes are requested on #$n"

out=$(gh pr checks "$n" --json name,bucket --jq '.[] | select(.bucket != "pass" and .bucket != "skipping") | "\(.name) \(.bucket)"' 2>&1)
rc=$?
if [ $rc -ne 0 ] && ! printf '%s' "$out" | grep -q 'no checks reported'; then stop "cannot read the checks: $out"; fi
[ $rc -eq 0 ] && [ -n "$out" ] && stop "checks not passing on #$n: $(printf '%s' "$out" | paste -sd ',' -)"
echo "pull request checks: none failing or pending"

git fetch -q origin "pull/$n/head" "$base" || stop "cannot fetch #$n and $base"
[ "$(git rev-parse FETCH_HEAD)" = "$sha" ] || stop "the fetched head is not $sha: run it again"

if git merge-base --is-ancestor "origin/$base" "$sha" && [ -n "$checked" ] && [[ $sha == "$checked"* ]]; then
  echo "trial: skipped, $base has not moved and the checks passed on $sha"
else
  trial=$(mktemp -d)/trial
  git worktree add -q --detach "$trial" "origin/$base" || stop "cannot make the trial worktree"
  # A squash that is not a fast-forward needs a committer identity although nothing is committed; the
  # trial is thrown away, so a placeholder stands in only where none is configured.
  ident=()
  git config user.email > /dev/null || ident=(-c user.name=dialed -c user.email=dialed@localhost)
  if ! out=$(git -C "$trial" ${ident[@]+"${ident[@]}"} merge -q --squash "$sha" 2>&1); then
    git worktree remove --force "$trial"
    printf '%s' "$out" | grep -q CONFLICT && stop "the squash conflicts with origin/$base: update the branch first"
    stop "the trial squash failed: $(printf '%s' "$out" | grep -v '^$' | tail -1)"
  fi
  log=$(cd "$trial" && bash -c "$checks" 2>&1)
  rc=$?
  git worktree remove --force "$trial"
  printf '%s\n' "$log" | tail -30
  [ $rc -eq 0 ] || stop "\`$checks\` failed on the squash onto origin/$base: update the branch, fix, verify, push, run again"
  echo "trial: \`$checks\` passed on the squash onto origin/$base"
fi

[ "$(gh pr view "$n" --json headRefOid --jq .headRefOid)" = "$sha" ] || stop "new commits arrived on #$n: run it again"
gh pr merge "$n" --squash --match-head-commit "$sha" --subject "${subject:-$title (#$n)}" || stop "gh pr merge failed"
state=$(gh pr view "$n" --json state,mergeCommit --jq '"\(.state) \(.mergeCommit.oid)"')
[ "${state%% *}" = MERGED ] || stop "#$n is $state after the merge"
echo "merged: #$n at ${state#* }, pinned to $sha"

[ -n "$delete" ] || exit 0
# The merge has landed, so a branch that cannot go is reported and kept, never a failure.
remote=$(git ls-remote origin "refs/heads/$head" | cut -f1)
if [ -z "$remote" ]; then
  echo "branch: $head is already gone on origin"
elif [ "$remote" != "$sha" ]; then
  echo "branch: kept $head on origin, it is not the merged head"
elif git push -q origin --delete "$head"; then
  echo "branch: deleted $head on origin"
else
  echo "branch: could not delete $head on origin"
fi
if git show-ref -q --verify "refs/heads/$head"; then
  if git worktree list --porcelain | grep -qx "branch refs/heads/$head"; then
    echo "branch: kept $head locally, a worktree has it checked out"
  elif ! git merge-base --is-ancestor "refs/heads/$head" "$sha"; then
    echo "branch: kept $head locally, it has commits the merge does not"
  else
    git branch -q -D "$head" && echo "branch: deleted $head locally"
  fi
fi
