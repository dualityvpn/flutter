#!/usr/bin/env bash
#
# Generates the app's strings and product constants with the generator of the config
# repository (the `config/` git submodule).
#
#   scripts/generate_l10n.sh                              (`make l10n`) strings and constants
#   scripts/generate_l10n.sh --constants                  the constants only (Gradle, `make setup`)
#   scripts/generate_l10n.sh --constants --require-real   the same; fail without the real catalogue
#
# Strings (default mode only), committed:
#   1. the generator writes one intl_<locale>.arb per app locale (the same keys iOS gets, each as
#      a lower camel case getter name);
#   2. lib/l10n/ is replaced with them: a locale the config no longer has disappears;
#   3. intl_utils turns lib/l10n/*.arb into lib/generated/l10n.dart.
#
# Product constants (both modes):
#   - lib/generated/product_config.dart (product ids, trials, data pack sizes, device counts,
#     referral rewards, paywall placements), from the product catalogue in catalog/. Not in git.
#   - deps/placeholders/lib/generated/product_config.dart: the stand-in of that file, from the example
#     catalogue of the config repository. In git.
#   The catalogue (products.json, plans.json, paywalls.json) is the operator's: deps/fetch.sh
#   copies it into catalog/ from the private assets repository. Without access to it there is no
#   catalog/ and product_config.dart is the stand-in, which deps/fetch.sh copies from
#   deps/placeholders/ (as it does the artwork) and this script copies too when it is missing. A
#   catalog/ left from an earlier fetch is used until it is deleted.
#   In --constants mode, without Python 3.10+ or the config checkout, the file in place is kept
#   (the stand-in when there is none), with a warning; with --require-real that fails.
#
# Environment:
#   DUALITY_CONFIG_DIR  the config checkout to generate from (default: <repo>/config)
#   PYTHON              the Python interpreter, 3.10 or later (default: python3)
#
# Works from any directory. Needs dart on PATH in the default mode. Downloads nothing.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_DIR="${DUALITY_CONFIG_DIR:-$ROOT/config}"
PYTHON="${PYTHON:-python3}"
L10N_DIR="$ROOT/lib/l10n"
CATALOG_DIR="$ROOT/catalog"
CONSTANTS="product_config.dart"
CONSTANTS_DEST="$ROOT/lib/generated/$CONSTANTS"
STAND_IN="$ROOT/deps/placeholders/lib/generated/$CONSTANTS"

CONSTANTS_ONLY=0
REQUIRE_REAL=0
for arg in "$@"; do
  case "$arg" in
    --constants) CONSTANTS_ONLY=1 ;;
    --require-real) REQUIRE_REAL=1 ;;
    *) echo "error: unknown argument $arg" >&2; exit 1 ;;
  esac
done

fail() {
  echo "error: $1" >&2
  exit 1
}

# Copies $1 to $2 when they differ; an unchanged file keeps its timestamp.
put_in_place() {
  if ! cmp -s "$1" "$2"; then
    mkdir -p "$(dirname "$2")"
    cp "$1" "$2"
    echo "==> ${2#"$ROOT"/} updated"
  fi
}

has_catalog() {
  [ -f "$CATALOG_DIR/products.json" ] && [ -f "$CATALOG_DIR/plans.json" ] && [ -f "$CATALOG_DIR/paywalls.json" ]
}

# Without the generator: the strings need it; the constants keep what is in place.
without_generator() {
  local reason="$1"
  if [ "$CONSTANTS_ONLY" = 0 ]; then
    fail "$reason"
  fi
  if [ "$REQUIRE_REAL" = 1 ]; then
    fail "$reason; a release build needs $CONSTANTS generated from catalog/ (README, \"Strings and product constants\")"
  fi
  echo "warning: $reason; $CONSTANTS is not generated"
  if [ ! -f "$CONSTANTS_DEST" ]; then
    put_in_place "$STAND_IN" "$CONSTANTS_DEST"
  elif has_catalog && cmp -s "$STAND_IN" "$CONSTANTS_DEST"; then
    echo "warning: catalog/ is there but $CONSTANTS is still the stand-in"
  fi
  exit 0
}

if [ "$REQUIRE_REAL" = 1 ] && ! has_catalog; then
  fail "catalog/ does not hold the product catalogue; run deps/fetch.sh --require-real first (it needs the private assets)"
fi

[ -f "$CONFIG_DIR/duality_config/tools/generate.py" ] \
  || without_generator "no duality-config checkout at $CONFIG_DIR (git submodule update --init --recursive, or DUALITY_CONFIG_DIR)"
"$PYTHON" -c 'import sys; sys.exit(sys.version_info < (3, 10))' 2>/dev/null \
  || without_generator "$PYTHON is not Python 3.10 or later; set PYTHON to a newer one"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# One run per catalogue: the example one gives the stand-in, the real one (when there is one) the
# constants of the app. The strings do not depend on the catalogue.
generate() {
  local catalog="$1" out="$2"
  shift 2
  DUALITY_CONFIG_CATALOG="$catalog" PYTHONPATH="$CONFIG_DIR" "$PYTHON" -m duality_config.tools.generate \
    --platforms flutter --output-dir "$out" "$@" >/dev/null \
    || fail "the generator failed on $catalog"
}

echo "==> Generating from duality-config ($(git -C "$CONFIG_DIR" rev-parse --short HEAD 2>/dev/null || echo "$CONFIG_DIR"))"
generate "$CONFIG_DIR/examples/minimal" "$TMP_DIR/example"
put_in_place "$TMP_DIR/example/$CONSTANTS" "$STAND_IN"

if has_catalog; then
  echo "==> Product constants from the catalogue in catalog/"
  generate "$CATALOG_DIR" "$TMP_DIR/app" --require-own-catalog
  GENERATED="$TMP_DIR/app"
else
  echo "warning: no catalog/ (no access to the private assets); $CONSTANTS is the stand-in"
  GENERATED="$TMP_DIR/example"
fi
put_in_place "$GENERATED/$CONSTANTS" "$CONSTANTS_DEST"

if [ "$CONSTANTS_ONLY" = 1 ]; then
  exit 0
fi

echo "==> Replacing lib/l10n/intl_*.arb"
mkdir -p "$L10N_DIR"
rm -f "$L10N_DIR"/intl_*.arb
cp "$GENERATED"/intl_*.arb "$L10N_DIR/"

echo "==> Running intl_utils codegen (lib/generated/l10n.dart)"
(cd "$ROOT" && dart run intl_utils:generate)

echo "==> Strings and product constants generated."
