---
name: pr-docs-sync
description: Check a pull request or recent main commits for user-facing changes, new features, config/env changes, or deprecations, and keep website docs under site/src/content/docs/ synchronized in flight.
---

# PR Docs Sync (OurCrib)

Keep `site/src/content/docs/` (and `README.md` when applicable) accurate **as
features land**, so docs never drift behind `main`.

## 1. Classify what changed in the diff

Inspect the PR diff (or commit range on `main`) and map code paths to doc
impact:

| Changed code path | Check these docs |
| --- | --- |
| `web/` (views, shortcuts, smart views, themes, offline behavior) | `site/src/content/docs/features.md`, `site/src/content/docs/guides/`, `site/src/content/docs/index.mdx` |
| `api/` (new routes, MCP tools, auth/roles, export/restore, webhooks) | `site/src/content/docs/reference/`, `site/src/content/docs/features.md`, `site/src/content/docs/guides/` |
| `docker-compose.yml`, `.env.example`, `deploy/`, `scripts/` | `site/src/content/docs/self-host.mdx`, `site/src/content/docs/getting-started/` |
| Removed, renamed, or deprecated flags/features/routes | Grep the entire `site/src/content/docs/` and `README.md` for the old name — remove or mark deprecated cleanly |
| `site/` only, pure refactors, test-only changes, internal chores | **No docs update needed** — stop and note why briefly |

## 2. Decide the right action

- **If the PR already updated the relevant docs accurately:** verify links,
  env var names, and tone (`human-docs-writer`), confirm `cd site && npm run
  build` passes, and leave a short confirmation comment.
- **If docs are missing or stale while a PR is open:**
  - Prefer opening a small, clean companion PR targeting the feature branch (or
    `main` if running post-merge), OR post exact suggested edits on the PR when
    only 1–2 lines need tweaking.
  - Apply the **`human-docs-writer`** voice — never paste raw commit messages or
    robotic bullet dumps into user docs.
  - Check whether `site/src/content/docs/whats-new.mdx` needs a note or whether
    it pulls automatically from GitHub Releases (do not duplicate release-feed
    items manually).
- **For deprecations or breaking changes:** add a clear `:::caution` note on the
  affected guide/reference page explaining what changed and what to use instead.

## 3. Verification

1. Grep `site/src/content/docs/` for any removed env vars, routes, or UI labels.
2. Run `cd site && npm run check && npm run build`.
3. In your PR comment or companion PR description, list the exact pages updated
   (and any screenshots in `site/src/assets/screenshots/` that now need a human
   or designer refresh).
