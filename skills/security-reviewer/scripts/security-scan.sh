#!/usr/bin/env bash
# security-scan.sh — compact, portable security report for OurCrib repos
# (Node/TypeScript API + Svelte web + Astro/Starlight site).
#
# Usage:  security-scan.sh [--fail-on-high] [REPO_DIR]
#   default        report only, always exits 0
#   --fail-on-high exit 1 when HIGH-severity findings are present (CI gating)
#
# Pure bash + standard tools (rg/grep, awk, sed, git, npm, node). Read-only.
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
cd "$REPO" 2>/dev/null || { printf 'security-scan: cannot cd %s\n' "$REPO"; exit 2; }

CAP="${CAP:-15}"
CMAX="${CMAX:-84}"
HIGH=0; MED=0; LOW=0

command -v rg >/dev/null 2>&1 && HAVE_RG=1 || HAVE_RG=0

# g_scan [--ci] REGEX PATH...  -> prints "path:line:content"
g_scan() {
  local ci=0
  [ "${1:-}" = "--ci" ] && { ci=1; shift; }
  if [ "$HAVE_RG" = 1 ]; then
    if [ "$ci" = 1 ]; then rg -ni --no-heading --color=never -e "$1" "${@:2}" 2>/dev/null
    else rg -n --no-heading --color=never -e "$1" "${@:2}" 2>/dev/null; fi
  else
    local fl=""; [ "$ci" = 1 ] && fl="-i"
    grep -rnE $fl --exclude-dir=node_modules --exclude-dir=.git \
      --exclude-dir=dist --exclude-dir=.astro --exclude-dir=.svelte-kit \
      -e "$1" "${@:2}" 2>/dev/null
  fi
}

trim() { cut -c1-"$CMAX"; }

# section TITLE HITS SEVERITY
section() {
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

run_t() { # run_t SECONDS CMD...
  local t="$1"; shift
  if command -v timeout >/dev/null 2>&1; then timeout "$t" "$@"
  elif command -v gtimeout >/dev/null 2>&1; then gtimeout "$t" "$@"
  else "$@"; fi
}

AUDIT_NODE='let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{try{const j=JSON.parse(s||"{}");const v=(j.metadata&&j.metadata.vulnerabilities)||{};process.stdout.write([v.critical||0,v.high||0,v.moderate||0,v.low||0,v.total||0].join(" "))}catch(e){}})'

audit_one() { # DIR LABEL
  local d="$1" label="$2" json counts crit high mod low total
  [ -f "$d/package-lock.json" ] || return 0
  command -v npm >/dev/null 2>&1 || { printf -- '- %s: npm missing (skipped)\n' "$label"; return 0; }
  json=$(cd "$d" && run_t "${AUDIT_TIMEOUT:-25}" npm audit --omit=dev --json 2>/dev/null) || true
  counts=$(printf '%s' "$json" | node -e "$AUDIT_NODE" 2>/dev/null)
  if [ -z "$counts" ]; then printf -- '- %s: audit unavailable\n' "$label"; return 0; fi
  read -r crit high mod low total <<<"$counts"
  printf -- '- %s: critical %s, high %s, moderate %s, low %s (total %s)%s\n' \
    "$label" "$crit" "$high" "$mod" "$low" "$total" \
    "$([ $((crit+high)) -gt 0 ] && printf ' !!')"
  HIGH=$((HIGH+crit+high)); MED=$((MED+mod))
}

printf '# security-scan: %s\n' "$(basename "$REPO")"

printf '\n### Dependency audit (npm audit --omit=dev)\n'
audit_one . root
audit_one site site
[ -f site/package-lock.json ] || [ -f package-lock.json ] || printf -- '- no package-lock.json found\n'

sql_raw=$(g_scan '\$\{' api/src 2>/dev/null \
    | grep -vE '(^|/)test/|\.(test|spec)\.[tj]s:' \
    | grep -E '\b(SELECT|INSERT|UPDATE|DELETE|SET|FROM|INTO|JOIN|VALUES)\b')
sql_hits=$(printf '%s\n' "$sql_raw" | grep -vE '\$\{(table|sets|updates|placeholders|where|parentCol|column)\b' | grep . \
    | awk '{ if (match($0,/^.*:[0-9]+:/)) { loc=substr($0,1,RLENGTH-1); rest=substr($0,RLENGTH+1); if (match(rest,/\$\{[^}]*\}/)) print loc": "substr(rest,RSTART,RLENGTH); else print loc } }')
sql_skip=$(( $(printf '%s\n' "$sql_raw" | grep -c .) - $(printf '%s\n' "$sql_hits" | grep -c .) ))
section "SQL string interpolation in api/src" "$sql_hits" low
[ "${sql_skip:-0}" -gt 0 ] && printf -- '- (%d internal identifier fragments allowlisted)\n' "$sql_skip"

mut_hits=""
for f in api/src/routes/*.ts; do
  [ -f "$f" ] || continue
  case "$(basename "$f")" in auth.ts|health.ts|health-*) continue ;; esac
  grep -qE '\.(post|put|patch|delete)\(' "$f" || continue
  grep -qE "from 'zod'|zValidator" "$f" || mut_hits+="$f: mutating route without zod validation"$'\n'
done
section "Mutating routes without zod validation" "$mut_hits" med

priv='projects|lists|tasks|subtasks|templates|custom_fields|activity_events'
vis_hits=""
for f in api/src/routes/*.ts; do
  [ -f "$f" ] || continue
  case "$(basename "$f")" in auth.ts|health.ts|health-*) continue ;; esac
  grep -qiE "(from|into|update|join)[[:space:]]+($priv)([^a-z_]|$)" "$f" || continue
  grep -qi 'visibility' "$f" || vis_hits+="$f: private-able table query without visibility clause"$'\n'
done
section "Private-able tables missing visibility clause" "$vis_hits" high

section "Unsafe HTML injection sinks (web/src, site/src)" \
  "$(g_scan '\{@html|dangerouslySetInnerHTML|set:html' web/src site/src 2>/dev/null | grep -v '`')" med

section "docker-compose secret guards" \
  "$(g_scan '(MASTER_KEY|JWT_SECRET)' docker-compose.yml 2>/dev/null | grep '=' | grep -v ':?')" high

section "Dangerous workflow trigger (pull_request_target)" \
  "$(g_scan '^[[:space:]]*pull_request_target:' .github/workflows 2>/dev/null)" high

missing_perms=""
for f in .github/workflows/*.yml .github/workflows/*.yaml; do
  [ -f "$f" ] || continue
  grep -qE '^permissions:' "$f" || missing_perms+="$f: no top-level permissions:"$'\n'
done
section "Workflows missing top-level permissions" "$missing_perms" low

section "Tracked .env files" \
  "$(git ls-files '*.env' '.env' 2>/dev/null | grep -vE '\.(example|sample|template)$')" high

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
