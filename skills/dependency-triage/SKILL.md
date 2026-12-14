---
name: dependency-triage
description: Evaluate Renovate dependency update PRs (npm workspaces, Astro/Starlight, Docker images, GitHub Actions) for CVEs, breaking changes, lockfile hygiene, and CI status, and recommend or approve safe merges.
---

# Dependency Triage (OurCrib + Renovate)

Renovate creates and maintains the dependency PRs; this skill provides fast,
trustworthy engineering judgment so maintainers spend seconds instead of hours
on dependency maintenance.

## 1. Inspect the Renovate PR

Check these five things on every dependency PR:

1. **Scope & semver jump:** Patch, minor, or major? Single package or grouped
   batch (`astro/starlight`, `devDependencies`, `docker`, `github-actions`)?
2. **Security urgency:** Is this addressing a known CVE or GitHub Advisory?
   (Check the PR body, `npm audit`, or release notes.) If yes, mark **Urgent
   Security**.
3. **Breaking changes & native modules:** Look closely at:
   - Native/crypto packages (SQLCipher / better-sqlite3 / sharp / bcrypt /
     argon2) — verify Docker build & CI pass, not just unit tests.
   - Framework majors (`astro`, `@astrojs/starlight`, `svelte`, `vite`,
     `typescript`, `zod`, `fastify`/`express`).
   - GitHub Actions major bumps (check Node runtime requirements and input
     changes).
4. **Lockfile & supply-chain sanity:** Confirm only expected manifests/lockfiles
   (or `Dockerfile`/workflow pins) changed — no unexpected lifecycle scripts or
   unrelated source edits.
5. **CI status:** Confirm all required checks (`ci.yml`, `deploy-site.yml`,
   container build) ran and passed.

## 2. Decide the verdict

- **Safe to merge (`APPROVE`):** Patch or minor update (or grouped dev/actions
  bump), CI is green, no breaking changes in release notes, no native-build
  regressions. Leave a 3-line summary confirming what was verified.
- **Needs human review (`COMMENT`):** Major version bump with migration notes,
  changes to crypto/auth/SQLCipher dependencies, or Docker base-image major
  bump. Summarize the exact breaking changes and what to test manually.
- **Broken CI or Urgent CVE (`COMMENT` + escalate):**
  - If CI failed, identify the exact failing test/build error and what needs to
    be updated in code (and suggest tagging the repo's `dev` agent to fix the
    branch if straightforward).
  - If an urgent security advisory is involved, highlight the CVE ID and impact
    clearly so maintainers merge immediately.

## 3. Keep output tight

Post a short, scannable PR review comment (5–10 lines max):
- **Verdict:** `Safe to merge` / `Needs manual check` / `Blocked (CI failing)` / `Urgent CVE`
- **Risk notes:** 1–3 bullets citing actual changelog/CI facts
- **Next action:** merge, test X manually, or hand off to `dev` agent
