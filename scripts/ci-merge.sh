#!/usr/bin/env bash
# Runs skills/merge/scripts/merge.sh against a throwaway origin and a fake gh that answers from files; needs no account.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

fail() { echo "::error::$1"; exit 1; }

# The fake gh: `pr view` with the merge fields prints $fake/view, `pr checks` prints $fake/checks, `pr view`
# of the head alone prints $fake/head (or the sha in $fake/view), `pr merge` logs its arguments.
fake=$work/fake
mkdir -p "$fake/bin"
cat > "$fake/bin/gh" <<'EOF'
#!/usr/bin/env bash
f=$FAKE
case "$*" in
  "pr view "*"--json headRefOid,baseRefName"*) cat "$f/view" ;;
  "pr checks "*) cat "$f/checks" ;;
  "pr view "*"--json headRefOid --jq .headRefOid") if [ -f "$f/head" ]; then cat "$f/head"; else cut -f1 "$f/view"; fi ;;
  "pr merge "*) echo "$*" > "$f/merged" ;;
  "pr view "*"--json state,mergeCommit"*) [ -f "$f/merged" ] && echo "MERGED 9e8d7c6" || echo "OPEN null" ;;
  *) echo "fake gh: unexpected: $*" >&2; exit 1 ;;
esac
EOF
chmod +x "$fake/bin/gh"

g() { git -c user.name=ci -c user.email=ci@localhost "$@"; }
git init -q --bare "$work/origin.git"
git clone -q "$work/origin.git" "$work/repo" 2> /dev/null
cd "$work/repo"
printf 'check:\n\ttest "$$(cat total)" = 10.00\n' > Makefile
echo 10 > total
g add -A && g commit -qm base && git push -q origin HEAD:main
g switch -q -c feat/3-two-decimals
echo 10.00 > total
g commit -qam "two decimals"
sha=$(git rev-parse HEAD)
git push -q origin "HEAD:refs/pull/7/head" HEAD:feat/3-two-decimals
g switch -q --detach

# reset <draft> <mergeable> <review> <failing checks>: a fresh fake state for one case.
reset() {
  rm -f "$fake/merged" "$fake/head"
  printf '%s\tmain\t%s\t%s\t%s\tfeat/3-two-decimals\tShow totals with two decimals\n' "$sha" "$1" "$2" "$3" > "$fake/view"
  printf '%s' "${4:-}" > "$fake/checks"
}
# case_ <merged|stopped> <expected output> <merge.sh arguments...>
case_() {
  local want=$1 expect=$2 out
  shift 2
  # With no git identity, as on a CI runner: the trial squash must not need one.
  out=$(FAKE=$fake PATH="$fake/bin:$PATH" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_COUNT=1 \
    GIT_CONFIG_KEY_0=user.useConfigOnly GIT_CONFIG_VALUE_0=true bash "$root/skills/merge/scripts/merge.sh" "$@" 2>&1) || true
  printf '%s' "$out" | grep -qF -- "$expect" || fail "$*: expected \"$expect\" in: $out"
  if [ "$want" = merged ]; then
    grep -q -- "--match-head-commit $sha" "$fake/merged" 2> /dev/null || fail "$*: not merged pinned to $sha: $out"
  else
    [ ! -f "$fake/merged" ] || fail "$*: merged although it should stop: $out"
  fi
  echo "ok: $want, $expect"
}

echo "::group::merge"
reset true MERGEABLE NONE;          case_ stopped "is a draft" 7 --checks "make check"
reset false CONFLICTING NONE;       case_ stopped "conflicts with main" 7 --checks "make check"
reset false MERGEABLE CHANGES_REQUESTED; case_ stopped "changes are requested" 7 --checks "make check"
reset false MERGEABLE APPROVED "test fail"; case_ stopped "checks not passing on #7: test fail" 7 --checks "make check"
reset false MERGEABLE NONE;         case_ stopped "--checks is required" 7
grep -qF "stop: --checks is required" <<< "$(bash "$root/skills/merge/scripts/merge.sh" 7 2>&1 > /dev/null)" \
  || fail "a stop is lost when stdout is dropped"
echo "ok: stop on stderr"
reset false MERGEABLE NONE;         case_ merged "trial: skipped" 7 --checks "false" --checked "${sha:0:7}"
reset false MERGEABLE NONE;         case_ merged "passed on the squash" 7 --checks "make check"
grep -q -- '--subject Show totals with two decimals (#7)' "$fake/merged" || fail "subject not taken from the title"
echo "ok: subject from the title"
git ls-remote --exit-code origin feat/3-two-decimals > /dev/null && git show-ref -q --verify refs/heads/feat/3-two-decimals \
  || fail "the branch was deleted without --delete-branch"
echo "ok: branch kept without --delete-branch"

# --delete-branch: kept locally while a worktree has it, then deleted; already gone on origin the second time.
g worktree add -q "$work/wt" feat/3-two-decimals
reset false MERGEABLE NONE;         case_ merged "kept feat/3-two-decimals locally, a worktree" 7 --checks "make check" --delete-branch
! git ls-remote --exit-code origin feat/3-two-decimals > /dev/null || fail "the branch is still on origin"
echo "ok: branch deleted on origin"
git worktree remove "$work/wt"
reset false MERGEABLE NONE;         case_ merged "deleted feat/3-two-decimals locally" 7 --checks "make check" --delete-branch
! git show-ref -q --verify refs/heads/feat/3-two-decimals || fail "the local branch is still there"
grep -q "already gone on origin" <<< "$(FAKE=$fake PATH="$fake/bin:$PATH" bash "$root/skills/merge/scripts/merge.sh" 7 --checks "make check" --delete-branch 2>&1)" \
  || fail "a branch already gone on origin was not reported"
echo "ok: a branch already gone is reported"

# The base moves: a commit on main the branch lacks. The trial now runs, even with --checked.
g switch -q main 2> /dev/null || g switch -q -c main origin/main
echo note > notes && g add notes && g commit -qm "moved" && git push -q origin main
g switch -q --detach
reset false MERGEABLE NONE;         case_ stopped "failed on the squash" 7 --checks "false" --checked "$sha"
reset false MERGEABLE NONE;         case_ merged "passed on the squash" 7 --checks "make check" --checked "$sha"
reset false MERGEABLE NONE; echo 0000000000000000000000000000000000000000 > "$fake/head"
case_ stopped "new commits arrived" 7 --checks "make check"

# The base changes the same line: the squash conflicts.
g switch -q main && echo 10.0 > total && g commit -qam "clash" && git push -q origin main && g switch -q --detach
reset false MERGEABLE NONE;         case_ stopped "the squash conflicts" 7 --checks "make check"
[ -z "$(git worktree list | sed 1d)" ] || fail "a trial worktree was left behind"
echo "ok: no trial worktree left"
echo "::endgroup::"

echo "merge checks passed"
