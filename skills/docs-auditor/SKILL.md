---
name: docs-auditor
description: Audit the Astro/Starlight website docs under site/src/content/docs/ against the live codebase for feature drift, deprecated config, broken links, stale screenshots, and robotic AI-sounding prose.
---

# Website Docs Auditor (OurCrib)

Run a structured, evidence-backed audit of `site/src/content/docs/` (and root
`README.md`) against the real repository code. Report only verified findings
with exact file paths and line references.

## 0. Script-first & strict context budget (mandatory)

Always run the bundled deterministic scan script **first** before opening files:

```bash
bash "$(find ~ -path '*/docs-auditor/scripts/docs-scan.sh' -print -quit)" .
```

- Read ONLY the specific files flagged by `docs-scan.sh` (plus up to 2–3
  recently changed docs pages for human-tone spot checks).
- **Never** load every file in `site/`, `api/`, `web/`, or lockfiles into
  context.
- If `docs-scan.sh` returns `STATUS: CLEAN` and recent commits didn't change
  user-facing behavior, stop immediately with a 1-line all-clear.

## Audit checklist

### 1. Code ↔ Docs accuracy (drift check)
- Compare every environment variable in `.env.example` and `docker-compose.yml`
  against `site/src/content/docs/self-host.mdx`, `getting-started/`, and
  `reference/`. Flag undocumented required vars and documented vars that no
  longer exist.
- Compare user-facing routes, Smart Views, themes/presets, MCP tools, and
  export/restore endpoints in `api/` and `web/` against `features.md` and
  `guides/`. Flag shipped features missing from docs and removed features still
  claimed.
- Check ports, default URLs, and quick-start commands (`docker compose`,
  `./scripts/init-env.sh`, health endpoints) against the repo.

### 2. Links, navigation, and build health
- Run `cd site && npm ci && npm run check && npm run build`.
- Check every internal link across `site/src/content/docs/` and sidebar entries
  in `site/astro.config.mjs` for dead paths or orphan pages.
- Flag references to old repo URLs (e.g. `stewartshea/` instead of `ourcrib/`).

### 3. Screenshots and visual freshness
- List images in `site/src/assets/screenshots/` and note any page describing a
  recently redesigned view whose screenshot may now be outdated (tag the
  designer agent if visual recapture is needed).

### 4. Human-tone review
- Scan pages for AI-sounding filler, corporate jargon, repetition, or overly
  long walls of text (apply the `human-docs-writer` ban list).
- Identify the top 3–5 paragraphs that would benefit most from a plain-English
  rewrite.

## Output format

Group findings by severity so maintainers can act in 2 minutes:

1. **Broken / Wrong (fix now):** false claims, broken links, wrong env vars or
   commands, build errors.
2. **Missing / Stale (soon):** new features undocumented, deprecated items still
   listed, outdated screenshots.
3. **Tone & Clarity (polish):** specific files/lines that read stiff or robotic.

When running on a scheduled audit:
- Do **not** spam duplicate GitHub Issues — check open issues first and update
  an existing docs-audit issue or open one consolidated issue per audit cycle
  when actionable items exist.
- Post a concise summary (counts + top 3 items + issue/PR link) in the app's
  Discord channel.
