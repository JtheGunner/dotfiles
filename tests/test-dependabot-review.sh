#!/usr/bin/env bash
# The workflow that requests a review from the repository owner on Dependabot
# pull requests (dependabot.yml has no reviewers option). The owner comes from
# the workflow context, so no user name is stored in the repository.
# SC2034: WORKFLOW is read inside the eval'd check expressions.
# shellcheck disable=SC2034
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORKFLOW="$REPO/.github/workflows/dependabot-review.yml"
failures=0

pass() { printf '   ok   %s\n' "$1"; }
fail() { printf '   FAIL %s\n' "$1"; failures=$((failures + 1)); }
check() { if eval "$2"; then pass "$1"; else fail "$1"; fi; }
has() { grep -qE -- "$1" "$WORKFLOW" 2>/dev/null; }
permission_count() {
  sed -n '/^permissions:/,/^jobs:/p' "$WORKFLOW" 2>/dev/null | grep -cE '^  [a-z-]+:' || true
}

echo ">> Dependabot review request workflow"
check "runs when a pull request is opened or reopened" \
  "has '^  pull_request:$' && has '^    types: \[opened, reopened\]$'"
check "only acts on pull requests authored by Dependabot" \
  "has \"^    if: github\.event\.pull_request\.user\.login == 'dependabot\[bot\]'$\""
check "may write pull requests (Dependabot runs start read-only)" \
  "has '^  pull-requests: write$'"
check "grants no other permission" '[ "$(permission_count)" = 1 ]'
check "runs on a GitHub-hosted runner" "has '^    runs-on: ubuntu-latest$'"
check "uses no action and no checkout" "[ -f \"\$WORKFLOW\" ] && ! has 'uses:'"
check "calls the requested-reviewers endpoint" \
  "has 'gh api .*/pulls/\\\$PR_NUMBER/requested_reviewers'"
check "takes the reviewer from the repository owner, not a stored name" \
  "has '^          OWNER: \\\$\{\{ github\.repository_owner \}\}$' && has 'reviewers\[\]=\\\$OWNER'"

[ "$failures" -eq 0 ] || { echo "$failures failure(s)"; exit 1; }
