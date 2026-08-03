# Dependency Versioning & Vulnerability Remediation Standard

> **Single org-wide source of truth.** Machine-readable mirror of the ratified standard in
> [eng-governance discussion #71](https://github.com/LendioDevs/eng-governance/discussions/71).
> The discussion is authoritative; keep this file in sync when the policy changes. The central
> compliance audit reads THIS file for its thresholds and SLAs across every repo.

## 2a. Language & framework version standard

Every service must run on **N or N-1 of the actively supported / LTS major-version track**
of its language and primary framework, where **N is the latest release on the
actively-supported / LTS track** at the time of evaluation.

- "Actively supported / LTS" = still receiving security and maintenance updates from the
  upstream maintainer. Any version past upstream end-of-life (EOL) is **out of compliance by
  definition**, regardless of N/N-1 math.
- N-1 is permitted (stability buffer). Two majors behind, or EOL, is not.
- The compliant target is N or N-1 — **not necessarily the newest N**.
- Confirm supported/EOL status against the upstream release calendar
  (use https://endoflife.date — e.g. `/api/php.json`, `/api/laravel.json`, `/api/node.json`,
  `/api/angular.json`, `/api/vue.json`, `/api/nestjs.json`).

## 2b. Package dependency standard

For non-language / non-framework packages (Composer, npm, etc.), the compliant target is:

> the **latest compatible version** that is **more than 14 days old** and has **no known
> CVE / advisory** against it.

- **Latest compatible** = within the version constraints the app accepts without breaking
  (routine patch/minor; majors follow the 2a review path).
- **14-day cooldown** applies to routine currency updates only, to let zero-days,
  supply-chain compromises, and regressions surface before adoption. Enforced per repo via
  the `cooldown` setting in `.github/dependabot.yml`.
- **Security fixes are exempt from the cooldown.** A release that resolves a known
  vulnerability is adopted under the 2c SLA and does not wait out the 14 days.
- Never adopt a version that itself carries a known advisory as the compliant target.

## 2c. Vulnerability remediation SLAs (by CVSS severity)

Measured from when the advisory is available to us (e.g. Dependabot alert `created_at`).

| Severity   | CVSS Score  | Response SLA |
|------------|-------------|--------------|
| Critical   | 10.0        | 24 hours     |
| Very High  | 9.0 – 9.9   | 72 hours     |
| High       | 7.0 – 8.9   | 7 days       |
| Medium     | 4.0 – 6.9   | 30 days      |
| Low        | 0.1 – 3.9   | 90 days      |

"Remediated" = the vulnerable dependency is updated (or mitigated / accepted via exception)
**and merged/deployed** — not merely that a PR exists.

## 2d. Scope, ownership, exceptions

- **Scope:** all actively-maintained repositories. Archived/frozen repos are exempt but must
  be labeled as such.
- **Ownership:** the team that owns a service owns its compliance. Identification is
  automated; review, testing, and merge within the SLAs above is the owning team's job.
- **Exceptions:** where an update is infeasible or a vulnerability is not applicable, the team
  documents a time-boxed, reviewed exception with a rationale and revisit date.
