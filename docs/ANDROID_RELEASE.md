# Android Release to Google Play

How Duality Android releases reach Google Play. The pipeline mirrors the iOS
safety model: **builds publish automatically to the internal track, and
production is a separate, human-gated promotion of an already-tested build.**

- Workflow: [`.github/workflows/android-release.yml`](../.github/workflows/android-release.yml)
- Publish helper: [`.github/scripts/play_publish.py`](../.github/scripts/play_publish.py)
- Package: the application id of `android/identity.properties`, which `deps/fetch.sh` takes
  from the private assets (README, "Inputs that are not in the repository")
- Service account: the one whose key is in the secret `PLAY_SERVICE_ACCOUNT_JSON`

---

## Release build (what CI runs)

Same command as `make aab-prod`:

```bash
flutter build appbundle --flavor prod --dart-define-from-file deps/env/prod.json --release
```

Output: `build/app/outputs/bundle/prodRelease/app-prod-release.aab`.

Signing uses `android/key.properties` + `android/app/upload-keystore.jks` (both
gitignored). CI recreates them from secrets on every run.

`deps/env/prod.json` (the build-time values, backend addresses included) and
`android/app/google-services.json` (the Firebase project) are gitignored too.
Right after the checkout CI checks that the secrets it needs are set (step
*"Check required secrets"*) and writes both files (step *"Write deps/env/prod.json
and google-services.json from secrets"*). The job fails there when a secret is
empty, is not valid JSON, when `ENV_PROD_JSON` does not have exactly the keys
of `deps/env/example.json`, or when `website_url`, `appsflyer_one_link_domain` or
`appsflyer_one_link_id` in it is empty. `deploy-google-play.yml` (the APK for the CDN) has the
same steps. `deps/env/example.json` and `android/app/google-services.example.json`
are committed.

The App Link hosts and the OneLink id in the manifest need no separate input:
Gradle takes `website_url` (its host), `appsflyer_one_link_domain` and
`appsflyer_one_link_id` from the same `--dart-define-from-file` values.

---

## The two jobs (safety model)

The workflow has one manual trigger (`workflow_dispatch`) with an `action`
input that selects exactly one job. Production can never be reached
automatically. Both jobs run only when the workflow is started on the default
branch or on a release tag `android-v*`; started from any other branch, they are
skipped before any step reads a secret. The free-text inputs are validated
(`versionName` like `1.2.3`, `versionCode` a number or `auto`,
`promoteVersionCode` a number, `rolloutFraction` from 0 to 1) and reach the
scripts only through `env:`.

| Job                    | When                                      | What it does                                                                 |
| ---------------------- | ----------------------------------------- | ---------------------------------------------------------------------------- |
| `build-and-internal`   | `action = build-internal` (default)       | Builds a signed prod AAB and publishes it to the **internal** track.         |
| `promote-production`   | `action = promote-production`             | Promotes an **existing internal versionCode** to **production** at a staged rollout. Never builds, never uploads a bundle. |

`promote-production` declares `environment: production`, so GitHub pauses it for
the **required-reviewers** rule (see setup below). That approval gate is the
only path to production.

There is intentionally no automatic tag/push trigger. Dispatch is the safe,
explicit primary. (A `v*` tag trigger could be added later to auto-run
`build-and-internal`, but production would still require the gated dispatch.)

---

## One-time setup (repo owner)

### 1. GitHub Actions secrets

Settings ▸ Environments ▸ **`prod`** ▸ *Add environment secret*. The jobs that
build and sign (`build-and-internal`, `deploy-google-play.yml`,
`deploy-windows.yml`) declare `environment: prod`, and the environment's
deployment-branch rule admits only the default branch and the release tags
(`v*`, `android-v*`, `windows-v*`), so a workflow file on any other branch never
reads these secrets:

| Secret                      | Value                                                                 |
| --------------------------- | --------------------------------------------------------------------- |
| `KEYSTORE_BASE64`           | base64 of `android/app/upload-keystore.jks` (likely already set)      |
| `KEYSTORE_STORE_PASSWORD`   | keystore store password (likely already set)                          |
| `KEYSTORE_KEY_PASSWORD`     | key password (likely already set)                                     |
| `KEYSTORE_KEY_ALIAS`        | key alias (likely already set)                                        |
| `PLAY_SERVICE_ACCOUNT_JSON` | **raw JSON** of the Play service account (new secret)                 |
| `ENV_PROD_JSON`             | the whole `deps/env/prod.json`, **raw JSON** (not base64)                  |
| `GOOGLE_SERVICES_JSON`      | the whole `android/app/google-services.json`, **raw JSON**            |
| `DO_SPACES_BUCKET`          | name of the Space the APK is uploaded to (`deploy-google-play.yml`)   |
| `DO_SPACES_REGION`          | region of that Space (`deploy-google-play.yml`)                       |
| `ASSETS_REPO_URL`           | https URL of the private assets repository, including a read-only token (the artwork and the product catalogue, see README, "What a build downloads") |

The `KEYSTORE_*` secrets are the same ones `deploy-google-play.yml` already
uses, so they are almost certainly configured already.

**Base64 the keystore** (macOS/Linux, one line, no wrapping):

```bash
base64 -i android/app/upload-keystore.jks | tr -d '\n' | pbcopy   # macOS
base64 -w0 android/app/upload-keystore.jks                        # Linux
```

**Service account JSON** — paste the file contents verbatim as
`PLAY_SERVICE_ACCOUNT_JSON` (raw JSON, not base64). The workflow writes it to a
temp file and points `GOOGLEPLAY_CREDENTIALS_PATH` at it — the same env var the
Services toolkit uses. The account needs a Play Console publishing role
(Release manager or equivalent) or the API calls return 403.

If you prefer to store it base64-encoded, change the "Write Play
service-account credentials" steps to `base64 --decode` before writing the temp
file.

**Build-time values** — set `ENV_PROD_JSON` from the local file (a secret of
the `prod` environment, which `android-release.yml`, `deploy-google-play.yml`
and `deploy-windows.yml` all declare):

```bash
gh secret set ENV_PROD_JSON --env prod --repo <owner>/<repository> < deps/env/prod.json
```

Set it again whenever a value in `deps/env/prod.json` changes, and before merging a
change that adds or renames a key: the workflows refuse an `ENV_PROD_JSON` whose
keys differ from `deps/env/example.json`.

**Firebase project file, storage and assets addresses** — the same way:

```bash
gh secret set GOOGLE_SERVICES_JSON --env prod --repo <owner>/<repository> < android/app/google-services.json
gh secret set DO_SPACES_BUCKET --env prod --repo <owner>/<repository>        # prompts for the value
gh secret set DO_SPACES_REGION --env prod --repo <owner>/<repository>        # prompts for the value
gh secret set ASSETS_REPO_URL --env prod --repo <owner>/<repository>         # prompts for the value
```

They are secrets, not variables, because the log of a run in a public repository
is public and prints variables.

 No workflow builds the
`dev` flavour, so `deps/env/dev.json` needs no secret; if one is added later, the
name is `ENV_DEV_JSON`.

### 2. `production` environment (the approval gate)

Settings ▸ Environments ▸ *New environment* named exactly **`production`**:

- Add a **Required reviewers** protection rule (the people allowed to approve a
  production rollout).
- Add the two secrets `promote-production` reads, `PLAY_SERVICE_ACCOUNT_JSON`
  and `ASSETS_REPO_URL`, as secrets of this environment (`--env production`).
- Optionally add a wait timer.

Without this, `promote-production` would run immediately on dispatch. The
required-reviewers rule is what makes production human-gated. **Configure it
before the first production promotion.**

---

## Gitignored build inputs

The build needs files that are **not committed** (see `.gitignore`), all listed
in `deps/downloads.lock`:

- `android/xray/libXray/libxray.aar` (~91 MB) — custom libxray (xray-core +
  tun2socks), referenced by `android/app/build.gradle.kts`, from a release of
  [dualityvpn/artifacts](https://github.com/dualityvpn/artifacts).
- `android/app/src/main/assets/geo/geoip.dat`,
  `android/app/src/main/assets/geo/geosite.dat` — routing geo databases, from
  the v2fly releases.
- the artwork and the product catalogue (`catalog/`), from the private assets
  repository (`ASSETS_REPO_URL`).
- `lib/generated/product_config.dart`, the product constants, generated from
  `catalog/` by the generator of the `config` submodule.

Both workflows run `sh deps/fetch.sh --require-real` in the *"Fetch what the
build downloads"* step, then check out `config` (a public repository, no token) and
run `bash scripts/generate_l10n.sh --constants --require-real` in the
*"Generate the product constants from the catalogue"* step; Gradle runs that
script again before compiling Dart and refuses the stand-in in a release build. The public files are pinned by SHA-256 in
`deps/downloads.lock`; a new `libxray.aar` or geo release means a new URL and
checksum there.

---

## versionCode strategy

Google Play requires a strictly increasing `versionCode`. The `versionCode`
dispatch input controls it:

- `auto` (default) — CI runs `play_publish.py read`, finds the current max
  across all tracks, and builds with `--build-number = max + 1`. Releases never
  collide, regardless of what pubspec says.
- an explicit number — used verbatim (must exceed Play's current max).

`versionName` is taken from pubspec unless the `versionName` dispatch input
overrides it (passed as `--build-name`).

The current Play max is 27 (internal), so the next auto build is 28.

---

## How to cut a release

### 1. Build → internal (automatic publish)

Actions ▸ **Android Release (Google Play)** ▸ *Run workflow*:

- `action`: `build-internal`
- `versionName`: blank (use pubspec) or e.g. `1.1.20`
- `versionCode`: `auto` (recommended) or an explicit number
- `track`: `internal`

The job builds the signed prod AAB and publishes it to the **internal** track.
The chosen versionCode is printed in the run summary. The AAB is not kept as a
workflow artifact (artifacts of a public repository are public); the copy in
Play is the one that is promoted.

### 2. Test on the internal track

Install from the internal testing link in Play Console and verify.

### 3. Promote → production (gated, staged rollout)

Actions ▸ **Android Release (Google Play)** ▸ *Run workflow*:

- `action`: `promote-production`
- `promoteVersionCode`: the versionCode you tested on internal (e.g. `28`)
- `rolloutFraction`: `0.1` (10%) or your chosen fraction

The job requests **reviewer approval** (the `production` environment gate). Once
approved, it promotes that exact versionCode to production at the given rollout
— **no rebuild, no re-upload**. It verifies the versionCode is actually present
on the internal track first, so you can't promote an untested build.

Increase the rollout in Play Console as confidence grows.

---

## Checking the APK before the CDN

A run of `deploy-google-play.yml` by hand has `build_only` ticked by default: it builds and signs
the APK, keeps it on the run for seven days (artifact `apk-to-check`) and uploads nothing. Install
and check that APK, then run again with `build_only` cleared to put it on the CDN. A tag always
uploads.

## Releasing both

One tag publishes the APK and the Windows zip on the CDN at once:

```
git tag v1.2.0 <commit whose pubspec.yaml has version 1.2.0+N>
git push origin v1.2.0
```

- `deploy-google-play.yml` and `deploy-windows.yml` both start on a tag `v<digit>…`
  (`v[0-9]*`); they run side by side. The platform tags `android-v*` and `windows-v*` still
  release one platform alone (hotfixes). The patterns do not overlap: `v[0-9]*` matches only tags
  that start with `v` and a digit, and every existing tag starts with `android-v`.
- Each job first checks the tag against `pubspec.yaml`: `v1.2.0` (or `v1.2.0+45`) must equal the
  versionName (or the whole version). Otherwise it stops before any build, with the two versions
  in the error. The same check applies to `android-v*` and `windows-v*` tags.
- What appears where:

  | Where | Android | Windows |
  |---|---|---|
  | CDN, stable name | `app-prod-release.apk` | `DualityVPN-windows-x64.zip` (+ `.sha256`) |
  | CDN, versioned | `android/duality-<version>.apk/` | `windows/DualityVPN-windows-x64-<version>.zip` (+ `.sha256`) |
  | GitHub Release `v1.2.0` | `DualityVPN-android-1.2.0.apk` (+ `.sha256`) | `DualityVPN-windows-x64-<version>.zip` (+ `.sha256`) |

  The GitHub Release is made by a small job at the end of each workflow (`github-release`, the
  only job with `contents: write`, running `scripts/github_release.sh`). Releases of this
  repository are immutable once published, so whichever finishes first creates a draft, both add
  their files to it one at a time (a shared concurrency group), and the draft is published once it
  holds an `.apk` and a `.zip`. It is made only for the common tag, not for the platform tags.
- If one of the two fails, the release stays a draft with the other's files. Re-run only the failed
  workflow: `gh run rerun <run id> --failed` (the run id is in Actions). It builds again and its
  `github-release` job adds the missing files and publishes the release. A platform tag
  (`android-v1.2.0` or `windows-v1.2.0` on the same commit) republishes that platform on the CDN
  too, but adds nothing to the GitHub Release.
- Google Play is not part of this: the Play Store release stays the local
  `make release-android-internal` flow.

---

## The publish helper (`play_publish.py`)

A self-contained port of the Services toolkit's `play_upload_aab.py` /
`play_read_versioncodes.py`, vendored here so CI doesn't need to clone the
(non-standalone) Services repo. Same Play Publisher API flow and same safety
guards: default track is `internal`; production is refused without
`--allow-production`. Subcommands: `read`, `upload`, `promote`.

Run locally against the same service account:

```bash
export GOOGLEPLAY_CREDENTIALS_PATH=/path/to/service-account.json
python3 .github/scripts/play_publish.py read
```

---

# Android release

## Local release from this Mac

A one-command Android release flow that runs entirely on this machine — no
GitHub CI, no cloud secrets. It reuses the pieces that already work locally:

- **Signing**: `android/key.properties` + `android/app/upload-keystore.jks`
  (present locally, gitignored).
- **Build-time values**: `deps/env/prod.json` (present locally, gitignored; the keys
  are in `deps/env/example.json`).
- **Firebase project**: `android/app/google-services.json` (present locally,
  gitignored).
- **Google Play toolkit**: `../Services` (the operator's Play publishing toolkit, a separate
  checkout beside this one; `SERVICES_DIR` overrides the path),
  using the service account JSON that the toolkit's own configuration points to
  (`GOOGLEPLAY_CREDENTIALS_PATH`).
- **Build**: `make aab-prod` →
  `build/app/outputs/bundle/prodRelease/app-prod-release.aab`.

All logic lives in `scripts/release_android.sh`; the Makefile targets are thin
wrappers. Run everything from the repo root.

### The two commands

```bash
# 1) Cut an internal build (happy path)
make release-android-internal [VERSION_NAME=x.y.z] [PUSH=1]

# 2) Promote a tested internal build to production (gated)
make promote-production VERSION_CODE=<n> [ROLLOUT=0.1]

# convenience: prints the flow
make release-android
```

### `make release-android-internal`

1. Reads the current **max versionCode across all Play tracks**
   (`Services/scripts/play_read_versioncodes.py`, a pure read).
2. Bumps `pubspec.yaml` `version:`:
   - `versionCode` = **Play max + 1** (auto — you never pick it).
   - `versionName` = the `VERSION_NAME=x.y.z` argument, or, if omitted, the
     **patch-bump** of the current name (e.g. `1.1.19` → `1.1.20`).
   - Commits `chore(release): <name>+<code>`. It **does not push** unless you
     pass `PUSH=1` (local-first — push when you're ready).
3. Puts the files of `deps/downloads.lock` in place (`deps/fetch.sh
   --require-real`): the geo databases, `libxray.aar`, the real artwork and the
   product catalogue; it stops when the private assets repository is not
   available (README, "What a build downloads"). Then generates
   `lib/generated/product_config.dart` from the catalogue with the `config`
   submodule (`scripts/generate_l10n.sh --constants --require-real`). Copies `deps/env/prod.json` and
   `android/app/google-services.json` from the main checkout (`MAIN_CHECKOUT`,
   by default the first worktree of the repository) when they are missing, and
   stops when either is in neither place.
4. Builds the prod AAB (`make aab-prod`).
5. Uploads the AAB to the **internal** track with reconnect release notes
   (`Services/scripts/play_upload_aab.py`, default track `internal`).
6. Verifies the new versionCode is on internal and prints a summary.

### The geo-DB requirement (hard gate)

A prod build compiles fine **without** the routing databases but ships a
**broken VPN** (this happened once). The script therefore **fails loudly** if,
after `deps/fetch.sh`, any of these is missing or empty:

- `android/app/src/main/assets/geo/geoip.dat`,
  `android/app/src/main/assets/geo/geosite.dat`
- `android/xray/libXray/libxray.aar`

`deps/fetch.sh` downloads any of them that is missing, so this gate trips
only when the download fails; the build is then aborted before it starts.

### versionCode auto strategy

You never choose the versionCode. The flow always sets it to
**`play_read_versioncodes` max + 1**, so it is monotonic and can't collide with
anything already on any track (internal/alpha/beta/production). The versionName
is the only human-facing part (arg or patch-bump).

### `make promote-production` (production needs typed confirmation)

Promotes an **already-uploaded internal** build to production **without
re-uploading** the AAB. It is deliberately hard to do by accident:

```bash
make promote-production VERSION_CODE=28 ROLLOUT=0.1
```

1. Verifies `VERSION_CODE` is actually on the **internal** track (via the read
   script). If it isn't, it aborts — nothing is promoted.
2. Prints exactly what will happen, e.g.:
   `promote versionCode 28 to PRODUCTION at 10% rollout for <application id>`
3. **Requires you to type `yes`** (read from stdin). Anything else aborts with a
   non-zero exit. There is no flag to skip this.
4. Only then calls `Services/scripts/play_promote_production.py` with
   `--allow-production`, doing a **staged rollout** (`ROLLOUT`, default `0.1` =
   10%). Full 100% requires `ROLLOUT=1.0` explicitly.

Production is never targeted automatically anywhere in this flow.

### Typical end-to-end

```bash
make release-android-internal VERSION_NAME=1.1.20   # builds + uploads to internal
# install the internal build, test the VPN / reconnect
make promote-production VERSION_CODE=28 ROLLOUT=0.1 # type "yes" when prompted
# widen the rollout later from the Play Console (or re-run with a larger ROLLOUT)
```

### Overrides (env vars)

- `SERVICES_DIR` — path to the Play toolkit (default: sibling `../Services`).
- `MAIN_CHECKOUT` — checkout that holds the gitignored binaries,
  `deps/env/prod.json` and `android/app/google-services.json` to copy from.
- `VERSION_NAME`, `PUSH`, `VERSION_CODE`, `ROLLOUT` — as documented above.
- `NOTES_LANG` / `NOTES_TEXT` — release notes for the internal upload.

### What the flow will NOT do

- It won't push your release commit unless `PUSH=1`.
- It won't promote to production without you typing `yes`.
- It won't build (or upload) without the geo DBs present.
