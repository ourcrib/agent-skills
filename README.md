# OurCrib Agent Skills

Shared [AgentConnect](https://agentconnect.md) skills reused across OurCrib
repositories (`ourcrib/criblist`, `ourcrib/cribtracker`).

Import this repository once under **Tools & Skills → Import from GitHub**
(`ourcrib/agent-skills`) and toggle individual skills per agent.

| Skill | Purpose | Typical agents |
| --- | --- | --- |
| `human-docs-writer` | Warm, plain-spoken household voice + Astro/Starlight conventions + anti-AI-slop rubric | `*-docs`, `*-designer` |
| `pr-docs-sync` | Keep `site/src/content/docs/` synchronized with feature, config, and deprecation PRs | `*-docs` |
| `docs-auditor` | Scheduled audit comparing live codebase against website docs, links, screenshots, and tone | `*-docs` |
| `security-reviewer` | Threat-model-aware PR review and audits (SQLCipher, `visibilityClause`, JWT, Zod, MCP, Docker/GHA) | `*-guardian` |
| `dependency-triage` | Triage Renovate PRs (CVEs, breaking changes, native modules, CI status) | `*-guardian`, `*-dev` |
