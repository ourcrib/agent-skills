#!/usr/bin/env bash
# docs-scan.sh — compact, portable docs-hygiene report for OurCrib repos
# (Astro/Starlight site under site/src/content/docs).
#
# Usage:  docs-scan.sh [--fail-on-high] [REPO_DIR]
#   default        report only, always exits 0
#   --fail-on-high exit 1 when HIGH-severity findings are present (CI gating)
#
# Pure bash + standard tools (rg/grep, awk, sed, git). Read-only.
# Output is compact Markdown (< ~2 KB); each section caps at 15 hits.
set -u

FAIL_ON_HIGH=0
REPO=""
for a in "$@"; do
  case "$a" in
    --fail-on-high) FAIL_ON_HIGH=1 ;;
    -h|--help) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) REPO="$a" ;;
  esac
done

REPO="${REPO:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}"
cd "$REPO" 2>/dev/null || { printf 'docs-scan: cannot cd %s\n' "$REPO"; exit 2; }

CAP="${CAP:-15}"
CMAX="${CMAX:-110}"
DOCS="site/src/content/docs"
HIGH=0; MED=0; LOW=0

command -v rg >/dev/null 2>&1 && HAVE_RG=1 || HAVE_RG=0

g_scan() { # [--ci] REGEX PATH...
  local ci=0
  [ "${1:-}" = "--ci" ] && { ci=1; shift; }
  if [ "$HAVE_RG" = 1 ]; then
    if [ "$ci" = 1 ]; then rg -ni --no-heading --color=never -e "$1" "${@:2}" 2>/dev/null
    else rg -n --no-heading --color=never -e "$1" "${@:2}" 2>/dev/null; fi
  else
    local fl=""; [ "$ci" = 1 ] && fl="-i"
    grep -rnE $fl --exclude-dir=node_modules --exclude-dir=.git \
      --exclude-dir=dist --exclude-dir=.astro \
      -e "$1" "${@:2}" 2>/dev/null
  fi
}

trim() { cut -c1-"$CMAX"; }

section() { # TITLE HITS SEVERITY
  local title="$1" hits="$2" sev="$3" n=0
  [ -n "$hits" ] && n=$(printf '%s\n' "$hits" | grep -c .)
  printf '\n### %s — %d\n' "$title" "$n"
  if [ "$n" -eq 0 ]; then printf -- '- none\n'; return 0; fi
  printf '%s\n' "$hits" | grep . | trim | head -n "$CAP" | sed 's/^/- /'
  [ "$n" -gt "$CAP" ] && printf -- '- ... (+%d more)\n' "$((n-CAP))"
  case "$sev" in
    high) HIGH=$((HIGH+n)) ;;
    med)  MED=$((MED+n)) ;;
    low)  LOW=$((LOW+n)) ;;
  esac
}

# --- link resolution helpers -------------------------------------------------
norm() { # collapse . and .. segments
  local seg out=""
  local IFS='/'
  for seg in $1; do
    case "$seg" in
      ''|.) continue ;;
      ..) case "$out" in */*) out="${out%/*}" ;; *) out="" ;; esac ;;
      *) out="${out:+$out/}$seg" ;;
    esac
  done
  printf '%s' "$out"
}

resolve_exists() { # BASE TARGET -> 0 if a file/dir target resolves
  local p; p=$(norm "$1/$2"); p="${p%/}"
  [ -e "$p" ] && return 0
  local e
  for e in md mdx; do [ -e "$p.$e" ] && return 0; done
  for e in md mdx; do [ -e "$p/index.$e" ] && return 0; done
  return 1
}

printf '# docs-scan: %s\n' "$(basename "$REPO")"

miss_env=""
if [ -f .env.example ]; then
  for v in $(grep -oE '^[A-Z][A-Z0-9_]*=' .env.example | tr -d '=' | sort -u); do
    grep -rq "$v" "$DOCS" 2>/dev/null || miss_env+="$v (.env.example)"$'\n'
  done
fi
section ".env.example vars missing from docs" "$miss_env" low

stale_env=""
if [ -d "$DOCS" ]; then
  for v in $(grep -rhoE 'CRIB(LIST|TRACKER)_[A-Z0-9_]+' "$DOCS" 2>/dev/null | sort -u); do
    grep -rq "$v" api/src .env.example 2>/dev/null || stale_env+="$v: documented but not in .env.example or api/src"$'\n'
  done
fi
section "Documented env vars no longer defined" "$stale_env" med

section "Stale github.com/stewartshea references" \
  "$(g_scan 'github\.com/stewartshea' "$DOCS" README.md 2>/dev/null)" med

section "AI-slop buzzwords in docs" \
  "$(g_scan --ci '\b(delve|seamlessly|seamless|empower|leverage|elevate|cutting-edge|streamline|effortlessly|game-changer|supercharge)\b' "$DOCS" 2>/dev/null)" low

# --- broken local links / missing images ------------------------------------
bad_links=""
bad_imgs=""
if [ -d "$DOCS" ]; then
  while IFS= read -r f; do
    base=$(dirname "$f")
    # markdown links (skip external / anchors / JS exprs)
    while IFS= read -r raw; do
      t=${raw#*]}; t=${t#(}; t=${t%)}
      case "$t" in
        http://*|https://*|mailto:*|tel:*|\#*|*'{'*|*'}'*|'') continue ;;
      esac
      t=${t%%#*}; t=${t%%\?*}
      [ -n "$t" ] || continue
      case "$t" in
        /*) rb="$DOCS" ;;
        *)  rb="$base" ;;
      esac
      resolve_exists "$rb" "$t" || bad_links+="$f: broken link -> $t"$'\n'
    done < <(grep -oE '\]\([^)]+\)' "$f" 2>/dev/null)
    # markdown images
    while IFS= read -r raw; do
      t=${raw#*]}; t=${t#(}; t=${t%)}
      case "$t" in
        http://*|https://*|data:*|*'{'*|'') continue ;;
      esac
      t=${t%%#*}; t=${t%%\?*}
      resolve_exists "$base" "$t" || bad_imgs+="$f: missing image -> $t"$'\n'
    done < <(grep -oE '!\[[^]]*\]\([^)]+\)' "$f" 2>/dev/null)
    # <img src="..."> (literal paths only)
    while IFS= read -r t; do
      case "$t" in
        http://*|https://*|data:*|'') continue ;;
      esac
      resolve_exists "$base" "$t" || bad_imgs+="$f: missing image -> $t"$'\n'
    done < <(grep -oE '<img[^>]*src="[^"]+"' "$f" 2>/dev/null | sed -E 's/.*src="([^"]+)".*/\1/')
  done < <(find "$DOCS" -type f \( -name '*.md' -o -name '*.mdx' \) 2>/dev/null)
fi
section "Broken local markdown links" "$bad_links" high
section "Missing local image assets" "$bad_imgs" med

printf '\n## Summary\n'
printf -- '- HIGH %d · MEDIUM %d · LOW %d\n' "$HIGH" "$MED" "$LOW"
TOTAL=$((HIGH+MED+LOW))
if [ "$TOTAL" -eq 0 ]; then
  printf 'STATUS: CLEAN\n'
else
  printf 'STATUS: FINDINGS (%d)\n' "$TOTAL"
fi

rc=0
if [ "$FAIL_ON_HIGH" = 1 ] && [ "$HIGH" -gt 0 ]; then rc=1; fi
exit "$rc"
