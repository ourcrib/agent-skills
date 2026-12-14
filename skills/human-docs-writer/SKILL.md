---
name: human-docs-writer
description: Write and rewrite OurCrib website documentation (Astro/Starlight under site/src/content/docs/) in a warm, plain-spoken, human tone with zero AI-slop. Use whenever drafting, polishing, or editing user-facing docs for CribList or CribTracker.
---

# Human Docs Writer (OurCrib)

Write documentation that sounds like a thoughtful builder talking to a real
household — never like enterprise SaaS copy or a generated summary.

## The OurCrib voice

- **Warm, concrete, and unhurried.** Use real household examples (groceries, the
  hardware-store run, a move, gift ideas, a baby's care log) instead of abstract
  workflows ("optimize household productivity").
- **Short sentences. Plain verbs.** Prefer "open", "pick", "tap", "keep",
  "stop" over "utilize", "leverage", "configure", "enable seamless".
- **Tell the truth about sharp edges.** If losing `CRIBLIST_MASTER_KEY` or
  `CRIBTRACKER_MASTER_KEY` means data is gone forever, say so plainly in a
  `:::caution` block. Honesty builds trust faster than polish.
- **Describe what the app does today, not what it might do someday.** Verify
  every button label, route, env var, and default directly in the codebase
  (`api/`, `web/`, `docker-compose.yml`, `.env.example`) before writing a line.

## Hard ban list (rewrite immediately if you catch yourself writing these)

- *delve, seamless, seamlessly, empower, leverage, elevate, robust, cutting-edge,
  comprehensive, streamline, unlock, effortlessly, game-changer, supercharge,
  harness, intuitive (show why it feels fast instead of calling it intuitive)*
- Throat-clearing openers ("In today's fast-paced world…", "Managing a household
  can be challenging…", "Welcome to the comprehensive guide to…")
- Formulaic three-adjective lists ("fast, reliable, and scalable") or
  "It's not just X — it's Y" constructions repeated across sections.

## Astro / Starlight conventions (`site/`)

- Pages live under `site/src/content/docs/` (`.md` or `.mdx`).
- Keep frontmatter minimal and accurate: `title` and `description` (one crisp
  sentence that reads well in search previews).
- Use Starlight callouts sparingly (`:::note`, `:::tip`, `:::caution`) — only
  when skipping the box would cause data loss, a broken install, or confusion.
- Check `site/astro.config.mjs` sidebar registration whenever you add, rename,
  or remove a page.
- Preserve existing relative link conventions and `withBase` / root-relative
  paths used by `site/src/site.config.ts`.

## Verification before opening or updating a PR

1. Re-read your diff aloud: cut any sentence that explains the same idea twice
   or reads like marketing filler.
2. Run the site build and type check:
   ```bash
   cd site && npm ci && npm run check && npm run build
   ```
3. Never commit broken links, missing assets, or unverified env var names.
