#!/usr/bin/env bash
#
# release_android.sh — LOCAL (this-Mac) Android release helper for Duality.
#
# This wraps the pieces that already work locally so the owner can cut a
# Google Play release from this machine without GitHub CI / secrets:
#   * local keystore   : android/key.properties + android/app/upload-keystore.jks
#   * deps/downloads.lock    : geo DBs, libxray.aar, the real artwork and the product
#                         catalogue (deps/fetch.sh)
#   * product constants : lib/generated/product_config.dart from the catalogue, by the
#                         config/ submodule (scripts/generate_l10n.sh --constants)
#   * build-time values : deps/env/prod.json (gitignored; keys in deps/env/example.json)
#   * Firebase project  : android/app/google-services.json (gitignored)
#   * Play toolkit      : ../../Services (play_read_versioncodes / play_upload_aab /
#                         play_promote_production)
#
# Subcommands:
#   internal   Bump versionCode (Play max + 1), verify gitignored binaries,
#              build the prod AAB, upload it to the INTERNAL track.
#   promote    Promote an existing internal versionCode to PRODUCTION at a
#              staged rollout — behind a typed-"yes" confirmation gate.
#
# Called through make (docs/ANDROID_RELEASE.md):
#   make release-android-internal [VERSION_NAME=x.y.z] [PUSH=1]
#   make promote-production VERSION_CODE=<n> [ROLLOUT=0.1]
#
# It is intentionally idempotent-ish and FAILS LOUDLY: a prod build MUST ship
# the geo DBs (a previous build shipped without them and broke the VPN).
#
set -euo pipefail

# --------------------------------------------------------------------------
# Paths / configuration
# --------------------------------------------------------------------------
# Repo root = parent of this script's directory.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# The Play toolkit is a checkout named Services beside this repository.
# Override with SERVICES_DIR=... if it lives elsewhere.
SERVICES_DIR="${SERVICES_DIR:-$(cd "$REPO_ROOT/.." && pwd)/Services}"

# The "main checkout" that holds deps/env/prod.json and google-services.json. This fresh
# worktree (or a clean clone) won't have them; we copy from here when missing.
# By default the first worktree of this repository. Override with MAIN_CHECKOUT=...
MAIN_CHECKOUT="${MAIN_CHECKOUT:-$(git -C "$REPO_ROOT" worktree list --porcelain | sed -n '1s/^worktree //p')}"

PYTHON="${PYTHON:-python3}"
PKG="$("$PYTHON" "$REPO_ROOT/scripts/application_id.py")"  # android/identity.properties (deps/fetch.sh)

AAB_OUT="build/app/outputs/bundle/prodRelease/app-prod-release.aab"

# Default reconnect release notes attached to internal uploads.
NOTES_LANG="${NOTES_LANG:-en-US}"
NOTES_TEXT="${NOTES_TEXT:-Fixes and improvements: faster, more reliable VPN reconnect when your network changes (Wi-Fi <-> cellular).}"

# --------------------------------------------------------------------------
# Helpers
# --------------------------------------------------------------------------
say()  { printf '\n\033[1;36m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m✓\033[0m %s\n' "$*"; }
die()  { printf '\n\033[1;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }

require_file() {
  [ -f "$1" ] || die "Required file missing: $1${2:+  ($2)}"
}

# Read the overall max versionCode across all Play tracks via the toolkit.
# Pure read (ephemeral edit, abandoned). Echoes the integer to stdout.
read_play_max_versioncode() {
  local out max
  out="$("$PYTHON" "$SERVICES_DIR/scripts/play_read_versioncodes.py" 2>/dev/null)" \
    || die "Failed to read Play versionCodes (toolkit at $SERVICES_DIR)."
  max="$(printf '%s\n' "$out" | sed -n 's/^OVERALL MAX versionCode: *\([0-9][0-9]*\).*/\1/p' | tail -1)"
  [ -n "$max" ] || die "Could not parse OVERALL MAX versionCode from toolkit output."
  printf '%s' "$max"
}

# --------------------------------------------------------------------------
# Gitignored build inputs
# --------------------------------------------------------------------------
# A correct prod build MUST include:
#   android/app/src/main/assets/geo/{geoip.dat,geosite.dat}
#   android/xray/libXray/libxray.aar
#   the real artwork and the product catalogue (catalog/)
#   lib/generated/product_config.dart, generated from catalog/
#   deps/env/prod.json (the --dart-define-from-file input of `make aab-prod`)
#   android/app/google-services.json
# The first four are listed in deps/downloads.lock: deps/fetch.sh --require-real puts
# them in place (public files checked by SHA-256, the artwork and the catalogue from
# the private assets repository), and the product constants are generated from the
# catalogue; the geo DBs and the .aar are then HARD-VERIFIED (missing
# geo DBs previously produced a broken VPN build). The last two are copied from
# MAIN_CHECKOUT when missing.
ensure_binaries() {
  say "Ensuring gitignored build inputs are present"

  say "Putting the files of deps/downloads.lock in place (deps/fetch.sh --require-real)"
  sh "$REPO_ROOT/deps/fetch.sh" --require-real \
    || die "deps/fetch.sh failed: the files listed in deps/downloads.lock are not in place."

  # The product constants from the catalogue fetch.sh put in catalog/, with the generator of
  # the config/ submodule (or DUALITY_CONFIG_DIR); Gradle runs the same step again.
  say "Generating the product constants from catalog/ (scripts/generate_l10n.sh --constants --require-real)"
  if [ -z "${DUALITY_CONFIG_DIR:-}" ]; then
    git -C "$REPO_ROOT" submodule update --init config \
      || die "the config submodule could not be checked out; it generates the product constants."
  fi
  bash "$REPO_ROOT/scripts/generate_l10n.sh" --constants --require-real \
    || die "lib/generated/product_config.dart could not be generated from the real catalogue."

  local rels=(
    "deps/env/prod.json"
    "android/app/google-services.json"
  )

  local rel dst src
  for rel in "${rels[@]}"; do
    dst="$REPO_ROOT/$rel"
    if [ -f "$dst" ]; then
      ok "present: $rel"
      continue
    fi
    src="$MAIN_CHECKOUT/$rel"
    if [ -f "$src" ]; then
      mkdir -p "$(dirname "$dst")"
      cp "$src" "$dst"
      ok "copied from main checkout: $rel"
    else
      printf '\033[1;33m  ! missing and not in main checkout: %s\033[0m\n' "$rel"
    fi
  done

  # Signing material (needed for a release build).
  require_file "$REPO_ROOT/android/key.properties" "local signing config"
  require_file "$REPO_ROOT/android/app/upload-keystore.jks" "upload keystore"

  # Build-time values (not in the repository).
  require_file "$REPO_ROOT/deps/env/prod.json" \
    "build-time values: copy deps/env/example.json to deps/env/prod.json and fill it in, or provide it in MAIN_CHECKOUT ($MAIN_CHECKOUT)"

  # Firebase project file (not in the repository). Gradle refuses a release build
  # with the example file, so only its presence is checked here.
  require_file "$REPO_ROOT/android/app/google-services.json" \
    "Firebase project file: provide it in this checkout or in MAIN_CHECKOUT ($MAIN_CHECKOUT)"

  # HARD gate: the geo DBs and the tunnel library must exist and be non-empty. A
  # build without the geo DBs compiles fine but ships a broken VPN — fail loudly.
  local bin
  for bin in \
    "android/app/src/main/assets/geo/geoip.dat" \
    "android/app/src/main/assets/geo/geosite.dat" \
    "android/xray/libXray/libxray.aar"; do
    [ -s "$REPO_ROOT/$bin" ] \
      || die "missing/empty: $bin — a prod build without it ships a broken VPN. Run make fetch."
  done
  ok "geo DBs and libxray.aar verified, non-empty"
}

# --------------------------------------------------------------------------
# pubspec version bump
# --------------------------------------------------------------------------
# Reads current "version: name+code", computes the new versionCode
# (= Play max + 1), and a versionName (VERSION_NAME arg or patch-bumped).
# Rewrites pubspec.yaml in place and commits (never pushes unless PUSH=1).
bump_version() {
  local next_code="$1" version_name_arg="${2:-}"
  local pubspec="$REPO_ROOT/pubspec.yaml"
  require_file "$pubspec"

  local cur cur_name cur_code
  cur="$(sed -n 's/^version: *\(.*\)$/\1/p' "$pubspec" | head -1)"
  [ -n "$cur" ] || die "Could not read 'version:' from pubspec.yaml"
  cur_name="${cur%%+*}"
  cur_code="${cur##*+}"
  say "Current pubspec version: $cur (name=$cur_name, code=$cur_code)"

  local new_name
  if [ -n "$version_name_arg" ]; then
    new_name="$version_name_arg"
  else
    # Default: bump the patch component of the current versionName.
    local major minor patch
    IFS='.' read -r major minor patch <<<"$cur_name"
    [ -n "${patch:-}" ] || die "versionName '$cur_name' is not x.y.z; pass VERSION_NAME=..."
    new_name="${major}.${minor}.$((patch + 1))"
  fi

  local new_version="${new_name}+${next_code}"
  say "New pubspec version: $new_version"

  if [ "$cur" = "$new_version" ]; then
    ok "pubspec already at $new_version — no change/commit needed"
    return 0
  fi

  # Portable in-place rewrite of the single version line.
  local tmp; tmp="$(mktemp)"
  awk -v v="$new_version" '
    !done && /^version: / { print "version: " v; done=1; next }
    { print }
  ' "$pubspec" >"$tmp"
  mv "$tmp" "$pubspec"
  ok "pubspec.yaml updated -> version: $new_version"

  git -C "$REPO_ROOT" add pubspec.yaml
  git -C "$REPO_ROOT" commit -m "chore(release): ${new_name}+${next_code}" >/dev/null
  ok "committed: chore(release): ${new_name}+${next_code}"

  if [ "${PUSH:-0}" = "1" ]; then
    say "PUSH=1 — pushing current branch"
    git -C "$REPO_ROOT" push
    ok "pushed"
  else
    ok "not pushed (local-first). Set PUSH=1 to push, or push manually when ready."
  fi
}

# --------------------------------------------------------------------------
# Subcommand: internal
# --------------------------------------------------------------------------
cmd_internal() {
  say "LOCAL Android release -> INTERNAL track"
  echo "Repo:     $REPO_ROOT"
  echo "Services: $SERVICES_DIR"

  [ -d "$SERVICES_DIR" ] || die "Play toolkit not found at $SERVICES_DIR (set SERVICES_DIR=...)"

  say "Reading current Play max versionCode (read-only)"
  local max next_code
  max="$(read_play_max_versioncode)"
  next_code="$((max + 1))"
  ok "Play max versionCode = $max -> next = $next_code"

  bump_version "$next_code" "${VERSION_NAME:-}"

  ensure_binaries

  say "Building prod AAB (make aab-prod)"
  ( cd "$REPO_ROOT" && make aab-prod )
  require_file "$REPO_ROOT/$AAB_OUT" "expected build output"
  ok "built: $AAB_OUT"

  say "Uploading AAB to INTERNAL track"
  "$PYTHON" "$SERVICES_DIR/scripts/play_upload_aab.py" \
    --aab "$REPO_ROOT/$AAB_OUT" \
    --track internal \
    --notes-lang "$NOTES_LANG" \
    --notes-text "$NOTES_TEXT" \
    || die "Upload to internal failed."

  say "Verifying versionCode $next_code is on the internal track"
  local verify
  verify="$("$PYTHON" "$SERVICES_DIR/scripts/play_read_versioncodes.py" 2>/dev/null || true)"
  if printf '%s\n' "$verify" | grep -Eq "internal[^0-9]*\[.*\<$next_code\>.*\]"; then
    ok "confirmed: versionCode $next_code on internal"
  else
    printf '\033[1;33m  ! could not confirm %s on internal — check Play Console\033[0m\n' "$next_code"
    printf '%s\n' "$verify" | grep -i internal || true
  fi

  say "SUCCESS"
  echo "  versionName+code : (see pubspec) +$next_code"
  echo "  track            : internal"
  echo "  AAB              : $REPO_ROOT/$AAB_OUT"
  echo
  echo "Next: test the internal build, then promote to production:"
  echo "  make promote-production VERSION_CODE=$next_code ROLLOUT=0.1"
}

# --------------------------------------------------------------------------
# Subcommand: promote (gated, typed-yes)
# --------------------------------------------------------------------------
cmd_promote() {
  local version_code="${VERSION_CODE:-}" rollout="${ROLLOUT:-0.1}"
  [ -n "$version_code" ] || die "VERSION_CODE=<n> is required (which internal build to promote)."
  [ -d "$SERVICES_DIR" ] || die "Play toolkit not found at $SERVICES_DIR (set SERVICES_DIR=...)"

  say "PROMOTE to PRODUCTION (gated)"

  # 1) Verify the versionCode is actually on internal (uses the toolkit read).
  say "Verifying versionCode $version_code is on the internal track"
  local codes
  codes="$("$PYTHON" "$SERVICES_DIR/scripts/play_read_versioncodes.py" 2>/dev/null || true)"
  local internal_line
  internal_line="$(printf '%s\n' "$codes" | grep -iE '^\s*internal' | head -1)"
  echo "  $internal_line"
  if ! printf '%s' "$internal_line" | grep -Eq "\<$version_code\>"; then
    die "versionCode $version_code is NOT on the internal track. Refusing to promote."
  fi
  ok "versionCode $version_code confirmed on internal"

  # 2) Print exactly what will happen and REQUIRE a typed 'yes'.
  local pct
  pct="$("$PYTHON" -c "print(f'{float('$rollout')*100:.0f}')")"
  printf '\n\033[1;31m%s\033[0m\n' "================ PRODUCTION PROMOTION ================"
  printf 'This will promote versionCode %s to PRODUCTION at %s%% rollout for %s\n' \
    "$version_code" "$pct" "$PKG"
  printf '\033[1;31m%s\033[0m\n' "====================================================="
  printf 'Type exactly "yes" to proceed (anything else aborts): '
  local answer=""
  IFS= read -r answer || true
  if [ "$answer" != "yes" ]; then
    die "Not confirmed (you typed: '${answer}'). Aborted. Nothing promoted."
  fi
  ok "Confirmed."

  # 3) Only now call the guarded promote path with --allow-production.
  "$PYTHON" "$SERVICES_DIR/scripts/play_promote_production.py" \
    --version-code "$version_code" \
    --source-track internal \
    --rollout "$rollout" \
    --notes-lang "$NOTES_LANG" \
    --notes-text "$NOTES_TEXT" \
    --allow-production \
    || die "Promotion failed."

  say "Promoted versionCode $version_code to production at ${pct}% rollout."
}

# --------------------------------------------------------------------------
# Dispatch
# --------------------------------------------------------------------------
main() {
  local sub="${1:-}"
  case "$sub" in
    internal) shift || true; cmd_internal "$@";;
    promote)  shift || true; cmd_promote "$@";;
    *) die "Usage: release_android.sh {internal|promote}";;
  esac
}

main "$@"
