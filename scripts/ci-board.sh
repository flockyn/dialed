#!/usr/bin/env bash
# Runs trackers/github-projects.sh with made-up settings and a fake gh answering from files; no account.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

fail() { echo "::error::$1"; exit 1; }

# The fake gh: item-list prints $fake/items (already in the --jq output shape), the blockers call prints
# $fake/blocked-<n>, item-edit logs its arguments, and the confirming query prints $fake/now.
fake=$work/fake
mkdir -p "$fake/bin"
cat > "$fake/bin/gh" <<'EOF'
#!/usr/bin/env bash
f=$FAKE
case "$*" in
  "project item-list "*) cat "$f/items" ;;
  "api repos/"*"/dependencies/blocked_by"*) n=${2%/dependencies/blocked_by}; cat "$f/blocked-${n##*/}" 2>/dev/null ;;
  "project item-edit "*) echo "$*" > "$f/edited" ;;
  "api graphql "*) cat "$f/now" ;;
  *) echo "fake gh: unexpected: $*" >&2; exit 1 ;;
esac
EOF
chmod +x "$fake/bin/gh"

proj=$work/proj
mkdir -p "$proj/.claude" "$proj/deep"
cat > "$proj/.claude/dialed.json" <<'EOF'
{ "host": "github",
  "tracker": { "type": "github-projects", "owner": "acme", "number": 3, "projectId": "PVT_p",
    "statusField": "Stage", "statusFieldId": "PVTSSF_s",
    "states": { "backlog": { "name": "Backlog", "optionId": "o1" }, "ready": { "name": "Ready", "optionId": "o2" },
      "doing": { "name": "In progress", "optionId": "o3" }, "review": { "name": "In review", "optionId": "o4" },
      "done": { "name": "Done", "optionId": "o5" } } },
  "checks": "make check" }
EOF
t=$'\t'
{
  echo "Ready${t}I12${t}acme/app${t}12${t}-${t}-${t}Export invoices"
  echo "In review${t}I10${t}acme/app${t}10${t}other${t}-${t}Fix the footer"
  echo "In progress${t}I11${t}acme/app${t}11${t}laptop${t}-${t}Show totals"
  echo "Ready${t}I13${t}acme/app${t}13${t}laptop${t}-${t}Import invoices"
} > "$fake/items"
echo "#12" > "$fake/blocked-13"

run() { (cd "$proj/deep" && FAKE=$fake PATH="$fake/bin:$PATH" bash "$root/trackers/github-projects.sh" "$@" 2>&1) || true; }
# Only what reaches stderr when stdout is dropped, as a caller writing `> /dev/null` sees it.
quiet() { (cd "$proj/deep" && FAKE=$fake PATH="$fake/bin:$PATH" bash "$root/trackers/github-projects.sh" "$@" 2>&1 > /dev/null) || true; }
expect() { printf '%s' "$2" | grep -qF -- "$3" || fail "$1: expected \"$3\" in: $2"; echo "ok: $1"; }

echo "::group::board"
out=$(run list)
expect "doing first" "$(printf '%s' "$out" | head -1)" "In progress: acme/app#11 Show totals (item I11)"
expect "review listed" "$out" "In review: acme/app#10 Fix the footer (item I10)"
expect "ready with no blocker" "$out" "Ready: acme/app#12 Export invoices (item I12) blocked by: "
expect "ready with a blocker" "$out" "Ready: acme/app#13 Import invoices (item I13) blocked by: #12"

echo '{ "ownerLabel": "laptop" }' > "$proj/.claude/dialed.local.json"
out=$(run list)
printf '%s' "$out" | grep -q "acme/app#12" && fail "the owner label does not filter ready cards: $out"
expect "owner label keeps its cards" "$out" "acme/app#13"
expect "review counts the whole team" "$out" "In review: acme/app#10"
rm "$proj/.claude/dialed.local.json"

echo "In progress" > "$fake/now"
expect "move confirmed" "$(run move I12 doing)" "moved: I12 is in In progress"
expect "move uses the settings' ids" "$(cat "$fake/edited")" \
  "--id I12 --project-id PVT_p --field-id PVTSSF_s --single-select-option-id o3"
echo "Ready" > "$fake/now"
expect "move not taken" "$(run move I12 doing)" "stop: I12 is in \"Ready\", not \"In progress\""
expect "unknown state" "$(run move I12 later)" "stop: no state later in the settings"
expect "stop on stderr" "$(quiet move I12 later)" "stop: no state later in the settings"
echo "In progress" > "$fake/now"
[ -z "$(quiet move I12 doing)" ] || fail "a move writes to stderr: $(quiet move I12 doing)"
echo "ok: success on stdout only"
expect "move needs both" "$(run move I12)" "usage: github-projects.sh move"

sed -i.bak 's/github-projects/github-issues/' "$proj/.claude/dialed.json"
expect "other trackers" "$(run list)" "github-projects.sh is for the github-projects tracker"
rm -r "$proj/.claude"
expect "no settings" "$(run list)" "no .claude/dialed.json here or above"
expect "no settings on stderr" "$(quiet move I12 ready)" "no .claude/dialed.json here or above"
echo "::endgroup::"

echo "board checks passed"
