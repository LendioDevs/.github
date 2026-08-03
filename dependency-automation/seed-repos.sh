#!/usr/bin/env bash
#
# Seed the per-repo Dependabot-PR notifier stub into one or more repos and open a PR in each.
# The stub just calls the central reusable workflow in LendioDevs/.github, so this is the only
# per-repo file needed (besides each repo's own .github/dependabot.yml, which Dependabot
# requires locally and is left to the repo/team).
#
# Usage:
#   ./seed-repos.sh api borrower-portal identity-service      # explicit list
#   ./seed-repos.sh --all                                     # every non-archived LendioDevs repo
#
# Requires: gh (authenticated with repo + workflow scope), jq.
# Safe to re-run: skips a repo if the stub already exists on its default branch.

set -euo pipefail

ORG="LendioDevs"
STUB_PATH=".github/workflows/dependabot-pr-notify.yml"
BRANCH="add-dependabot-pr-notify"
STUB_SRC="$(cd "$(dirname "$0")/.." && pwd)/workflow-templates/dependabot-pr-notify.yml"

if [ "${1:-}" = "--all" ]; then
  mapfile -t REPOS < <(gh repo list "$ORG" --no-archived --limit 500 --json name --jq '.[].name')
else
  REPOS=("$@")
fi
[ "${#REPOS[@]}" -eq 0 ] && { echo "No repos given. Pass names or --all."; exit 1; }

for repo in "${REPOS[@]}"; do
  echo "=== $ORG/$repo ==="
  if gh api "repos/$ORG/$repo/contents/$STUB_PATH" >/dev/null 2>&1; then
    echo "  already has the notifier stub — skipping"
    continue
  fi
  default_branch=$(gh repo view "$ORG/$repo" --json defaultBranchRef --jq '.defaultBranchRef.name')
  base_sha=$(gh api "repos/$ORG/$repo/git/ref/heads/$default_branch" --jq '.object.sha')

  # create branch (ignore if it already exists)
  gh api "repos/$ORG/$repo/git/refs" -f ref="refs/heads/$BRANCH" -f sha="$base_sha" >/dev/null 2>&1 || true

  content_b64=$(base64 < "$STUB_SRC" | tr -d '\n')
  gh api "repos/$ORG/$repo/contents/$STUB_PATH" \
    -X PUT \
    -f message="Add Dependabot PR Slack notifier (central reusable workflow)" \
    -f content="$content_b64" \
    -f branch="$BRANCH" >/dev/null

  pr_url=$(gh pr create --repo "$ORG/$repo" --base "$default_branch" --head "$BRANCH" \
    --title "Add Dependabot PR Slack notifier" \
    --body "Adds the thin stub that calls the central reusable workflow in \`$ORG/.github\`. Every Dependabot PR will be posted to Slack for the owning team; nothing is auto-merged. Requires the org secret \`DEPENDENCY_AUDIT_SLACK_WEBHOOK\` (visibility: all repos)." \
    2>/dev/null) || pr_url="(PR may already exist)"
  echo "  opened: $pr_url"
done
