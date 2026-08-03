# Dependency Update/Upgrade Automation (org-wide)

Central home for Lendio's implementation of the
[Dependency Versioning & Vulnerability Remediation Standard](https://github.com/LendioDevs/eng-governance/discussions/71),
built on top of the existing Dependabot foundation. Lives in `LendioDevs/.github` so the logic
and the policy are **single-sourced** and inherited across every repo.

## Current phase = detect + notify

Nothing is ever auto-merged and no PR code is changed by automation. Every Dependabot PR is
surfaced to Slack for the **owning team** to review and merge, and a central scheduled audit
tracks policy compliance + SLA breaches per repo.

## Components

| Component | File | What it does |
|-----------|------|--------------|
| **Reusable notifier** | `.github/workflows/dependabot-pr-notify.yml` | Called by each repo's stub. Posts every Dependabot PR to Slack (semver bucket + CVSS severity/SLA for security PRs). The sole Slack poster. No checkout, no merge. |
| **Per-repo stub** | `workflow-templates/dependabot-pr-notify.yml` | ~10-line caller (`uses:` the reusable workflow, `secrets: inherit`). The only per-repo workflow file needed. |
| **Central audit** | `.github/workflows/dependency-audit.yml` | Scheduled; loops over target repos, audits each against the central policy, upserts a tracking issue per repo, Slack-pings breaches. No per-repo file. |
| **Central policy** | `dependency-automation/dependency-policy.md` | One org-wide mirror of #71 the audit reads. |
| **Target list** | `dependency-automation/repos.json` | Repos the audit runs against. |
| **Seed script** | `dependency-automation/seed-repos.sh` | Distributes the notifier stub + opens a PR in each repo. |

## Why the two halves centralize differently

- **Notifier is event-driven.** GitHub can't trigger a workflow in repo A from `pull_request`
  events in repo B, so each repo needs *something*. That something is the tiny stub calling the
  reusable workflow — logic stays central, updates propagate instantly.
- **Audit is scheduled.** It reaches into repos via the API, so it needs **no per-repo file** —
  it lives here entirely and loops over `repos.json`.

## Required org-level secrets

Set at **Org → Settings → Secrets and variables → Actions** with visibility **all repositories**
(or the selected set).

| Secret | Used by | Notes |
|--------|---------|-------|
| `DEPENDENCY_AUDIT_SLACK_WEBHOOK` | notifier + audit | Slack incoming webhook bound to the target channel. |
| `DEPENDENCY_AUDIT_ANTHROPIC_KEY` | audit only | Anthropic API key for the Claude audit. |
| `DEPENDENCY_AUDIT_GH_TOKEN` | audit only | **Cross-repo** token (GitHub App installation token or PAT) with, across target repos: `contents:read`, `issues:write`, `pull-requests:read`, `security-events:read`. The default `GITHUB_TOKEN` only reaches this repo, so the audit needs this to read other repos' alerts and write their tracking issues. |

## Onboarding a repo

1. **Notifier stub** — add `.github/workflows/dependabot-pr-notify.yml` to the repo. Either:
   - one-click from the repo's **Actions → New workflow** (this template appears), or
   - run `dependency-automation/seed-repos.sh <repo>` (or `--all`).
2. **Dependabot** — ensure the repo has `.github/dependabot.yml` (with a 14-day `cooldown` for
   currency updates) and that **Dependabot security updates** are enabled in its settings.
   Dependabot has no org-level version-update config, so this file is necessarily per-repo.
3. **Audit** — add the repo name to `dependency-automation/repos.json`.

## Rollout

Validated on `api` first (the pilot). Expand `repos.json` and seed stubs repo-by-repo, or
`--all`, as the phased rollout proceeds.

## Deferred to a later phase

- **Owner tagging** — @-mention the owning team's Slack group per repo, from a repo→owner matrix.
- **Agent-assisted major upgrades (Req 5)** — Claude authoring source changes on major PRs
  (still never auto-merged).
