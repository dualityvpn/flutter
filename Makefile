# Entry point for the developer tasks of this repository. `make` or `make help` lists them.
#
# A target is listed by `make help` when its line ends with a `## ` comment.
# The scripts the targets call are in scripts/; each one says at its top what it does.

.DEFAULT_GOAL := help

# Device for `make run` and `make test-ui`: `make test-ui DEVICE=emulator-5556`.
DEVICE ?= emulator-5554

# File of integration_test/ that `make test-ui` drives.
TARGET ?= integration_test/app_test.dart

.PHONY: help \
	setup fetch fetch-real fetch-windows constants libxray firebase-init clean \
	gen l10n splash \
	run apk-prod aab-prod \
	analyze test test-ui \
	release-android release-android-internal promote-production \
	test-windows-tunnel-utm

help: ## List the targets
	@awk 'BEGIN { FS = ":.*## " } \
		/^# --- / { sub(/^# --- /, ""); sub(/ -+$$/, ""); printf "\n%s\n", $$0; next } \
		/^[a-zA-Z0-9_-]+:.*## / { printf "  %-26s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

# Build-time values (--dart-define-from-file) are not in the repository. A target
# that needs deps/env/dev.json or deps/env/prod.json names it as a prerequisite; this rule
# runs only when the file is missing.
deps/env/%.json:
	@echo "ERROR: $@ is missing. Copy deps/env/example.json to $@ and fill in the values (README, \"Inputs that are not in the repository\")." >&2; exit 1

# --- Setup --------------------------------------------------------------------

setup: fetch constants gen ## Prepare a fresh clone: the files of deps/downloads.lock, product constants, packages, generated code

fetch: ## Put the files of deps/downloads.lock in place: geo data, tunnel library, artwork and catalogue (or stand-ins)
	@sh deps/fetch.sh

fetch-real: ## Same, but fail without the real artwork and catalogue (release builds)
	@sh deps/fetch.sh --require-real

fetch-windows: ## Same as fetch, plus the Windows tunnel: Xray-core for Windows into windows/tunnel/
	@FETCH_TARGET=windows sh deps/fetch.sh

# Gradle runs the same before every build. Needs the config/ submodule and Python 3.10+;
# without them the file in place is kept (the stand-in when there is none).
constants: ## Generate lib/generated/product_config.dart from catalog/, or put the stand-in
	@bash scripts/generate_l10n.sh --constants

# Replaces the pinned library from deps/downloads.lock; `make fetch` puts the pinned one back
# unless its sha256 in deps/downloads.lock is updated to the new file.
libxray: ## Build the tunnel library android/xray/libXray/libxray.aar (Go, gomobile, NDK)
	@sh scripts/build_libxray.sh

# Writes firebase.json and android/app/google-services.json (both gitignored) and
# overwrites lib/firebase_options.dart with literal values. Copy those values to the
# firebase_* keys of deps/env/dev.json and deps/env/prod.json, then restore the tracked file,
# which reads the keys.
firebase-init: ## Run flutterfire configure (writes firebase.json and google-services.json)
	dart pub global activate flutterfire_cli
	flutterfire configure
	@echo "Copy the values of lib/firebase_options.dart to the firebase_* keys of deps/env/*.json, then run: git checkout lib/firebase_options.dart"

clean: ## Delete the build output (flutter clean) and fetch the packages again
	flutter clean
	flutter pub get

# --- Code generation ----------------------------------------------------------

# The steps of CI (.github/workflows/main.yml). They need no env file, no tunnel
# library and no submodule.
gen: ## Fetch the packages and generate the Dart code that is not committed
	flutter pub get
	dart run intl_utils:generate
	dart run build_runner build --delete-conflicting-outputs

# Rewrites the committed lib/l10n/*.arb and the stand-in deps/placeholders/lib/generated/product_config.dart,
# and writes lib/generated/product_config.dart (not committed) from catalog/.
l10n: ## Regenerate the strings and product constants from the config/ submodule
	@git submodule update --init --recursive
	@bash scripts/generate_l10n.sh

splash: ## Regenerate the native splash screen from the flutter_native_splash section of pubspec.yaml
	dart run flutter_native_splash:create

# --- Build --------------------------------------------------------------------

run: deps/env/dev.json ## Run the dev flavour on DEVICE with deps/env/dev.json
	flutter run --flavor dev --dart-define-from-file deps/env/dev.json -d $(DEVICE)

apk-prod: deps/env/prod.json ## Build the release APK of the prod flavour with deps/env/prod.json
	flutter build apk --flavor prod --dart-define-from-file deps/env/prod.json --release

aab-prod: deps/env/prod.json ## Build the release bundle of the prod flavour with deps/env/prod.json
	flutter build appbundle --flavor prod --dart-define-from-file deps/env/prod.json --release

# --- Test ---------------------------------------------------------------------

analyze: ## Run flutter analyze
	flutter analyze

test: ## Run the unit and bloc tests (test/)
	flutter test

# test-ui drives a running emulator or device (DEVICE) against a running backend.
# See docs/E2E_TESTING.md.
test-ui: deps/env/dev.json ## End-to-end flow TARGET on DEVICE (dev flavour, deps/env/dev.json)
	flutter drive \
		--driver=integration_test/driver.dart \
		--target=$(TARGET) \
		--flavor=dev \
		--dart-define-from-file=deps/env/dev.json \
		-d $(DEVICE)

# --- Release ------------------------------------------------------------------

# Release from the maintainer's machine, without CI. Wraps scripts/release_android.sh;
# it needs the signing files, deps/env/prod.json, the real artwork and the Google Play
# toolkit. See docs/ANDROID_RELEASE.md ("Local release from this Mac").
# Production is never promoted automatically.
release-android: ## Print the steps of a local release
	@echo "Local Android release:"
	@echo ""
	@echo "  1) make release-android-internal [VERSION_NAME=x.y.z] [PUSH=1]"
	@echo "       -> bumps versionCode (Play max + 1), builds prod AAB, uploads to INTERNAL."
	@echo "  2) Install/test the internal build on a device."
	@echo "  3) make promote-production VERSION_CODE=<n> [ROLLOUT=0.1]"
	@echo "       -> promotes that build to PRODUCTION (staged) after you type 'yes'."
	@echo ""
	@echo "Production is NEVER promoted automatically. See docs/ANDROID_RELEASE.md."

release-android-internal: ## Bump the version, build the bundle, upload to the internal track [VERSION_NAME= PUSH=1]
	@VERSION_NAME="$(VERSION_NAME)" PUSH="$(PUSH)" bash scripts/release_android.sh internal

promote-production: ## Promote an internal build to production, asks for "yes" (VERSION_CODE=<n> [ROLLOUT=0.1])
	@VERSION_CODE="$(VERSION_CODE)" ROLLOUT="$(ROLLOUT)" bash scripts/release_android.sh promote

# --- Windows ------------------------------------------------------------------

# On a Windows computer the test is one command: integration_test\windows_tunnel\run.ps1 (README, "Windows").
# This target runs it in a Windows virtual machine of UTM through its guest agent:
# UTM_VM, UTM_FLUTTER and optionally UTM_ENV and ARGS (run.ps1 arguments) as described in the script.
test-windows-tunnel-utm: ## Run the Windows tunnel test in a UTM virtual machine (integration_test/windows_tunnel/run_in_utm.sh)
	@sh integration_test/windows_tunnel/run_in_utm.sh $(ARGS)
