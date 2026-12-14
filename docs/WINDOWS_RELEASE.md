# Windows release to the CDN

How the Windows app reaches the website's download: the same model as the Android APK on the CDN
(`deploy-google-play.yml`). A release is a tag; the workflow builds, packages and uploads.

- Workflow: [`.github/workflows/deploy-windows.yml`](../.github/workflows/deploy-windows.yml)
- Runner: `windows-2022` (Visual Studio 2022), about 20 to 25 minutes per release. Windows minutes are billed at
  twice the Linux rate, so a release costs about 40 to 50 billed minutes.

---

## What the workflow does

1. Stops unless it runs for a tag `windows-v*` or `v[0-9]*` (both platforms, see "Releasing
   both") or by hand on the default branch, before any step reads a secret; for a tag, checks the
   tag's version against `pubspec.yaml`.
2. Checks the secrets (below).
3. `FETCH_TARGET=windows sh deps/fetch.sh --require-real` (Git Bash): the Xray-core release for
   Windows, the geo data, and from the private assets repository the real artwork and the product
   catalogue. A missing real file fails the release.
4. Checks out the `config` submodule (a public repository, no token) and generates the product
   constants (`scripts/generate_l10n.sh --constants --require-real`).
5. Makes `windows/runner/resources/app_icon.ico` from the real launcher icon
   (`scripts/make_windows_icon.ps1`, .NET only). The committed icon is made from the stand-in.
6. Writes `deps/env/prod.json` from `ENV_PROD_JSON` (never printed) and fails when its keys differ from
   `deps/env/example.json`.
7. `flutter build windows --release --dart-define-from-file deps/env/prod.json` (Flutter 3.35.3, the
   pin of the other workflows). `flutter test` is not run here: CI (`main.yml`) runs it on every
   push.
8. Packages `DualityVPN-windows-x64-<versionName>+<build>.zip` (version from `pubspec.yaml`) with
   one top-level folder `Duality VPN`: `duality.exe` and the Flutter files, `xray.exe`,
   `wintun.dll`, `geoip.dat`, `geosite.dat`, `README.txt`, `LICENSE-duality.txt`,
   `LICENSE-xray-core.txt`, `LICENSE-wintun.txt`, `THIRD-PARTY-NOTICES.txt`; and a `.sha256` file.
9. Uploads to the Space with `public-read`:

   | File | Key in the Space |
   |---|---|
   | versioned zip and its `.sha256` | `windows/DualityVPN-windows-x64-<version>.zip` (`.sha256`) |
   | stable zip and its `.sha256` | `DualityVPN-windows-x64.zip` (`.sha256`) at the root, next to the APK's `app-prod-release.apk` |

10. Purges the stable names from the CDN cache (with `DIGITALOCEAN_ACCESS_TOKEN`), and prints the
    public URLs, the size and the SHA-256.

The zip is not kept as a workflow artifact.

## Secrets

| Secret | Already set for Android | Used here |
|---|---|---|
| `ENV_PROD_JSON` | yes | the build-time values |
| `ASSETS_REPO_URL` | yes | the private assets (artwork, catalogue) |
| `DO_SPACES_ACCESS_KEY`, `DO_SPACES_SECRET_KEY`, `DO_SPACES_BUCKET`, `DO_SPACES_REGION` | yes | the upload |
| `DIGITALOCEAN_ACCESS_TOKEN` | optional, as for Android | the CDN purge |

No new secret. `GOOGLE_SERVICES_JSON` and the keystore are not used. The job runs in the `prod`
environment, as the APK release.

## Cutting a release

1. Set `version:` in `pubspec.yaml` (the zip is named after it) and merge to the default branch.
2. Tag the commit and push the tag:

   ```
   git tag windows-v1.1.30+39
   git push origin windows-v1.1.30+39
   ```

   Or: Actions > Build and Deploy Windows > Run workflow, on the default branch.
   A run by hand has `build_only` ticked by default: it builds the zip, keeps it on the run for
   seven days (artifact `zip-to-check`) and uploads nothing. Check that zip, then run again with
   `build_only` cleared to put it on the CDN. A tag always uploads.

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

## Checking the upload

The last step prints the two URLs with their HTTP status. Then, on any computer:

```
curl -sI https://<bucket>.<region>.digitaloceanspaces.com/DualityVPN-windows-x64.zip
curl -s https://<bucket>.<region>.digitaloceanspaces.com/DualityVPN-windows-x64.zip.sha256
```

and on Windows, after downloading: `Get-FileHash DualityVPN-windows-x64.zip` must equal the
`.sha256`. Start the app from the unpacked folder once (README, "Windows").

## Rolling back

The versioned zips stay in `windows/`. To serve an earlier one under the stable name, copy it over
the stable key, for example with s3cmd configured for the Space:

```
s3cmd cp --acl-public s3://<bucket>/windows/DualityVPN-windows-x64-<previous>.zip s3://<bucket>/DualityVPN-windows-x64.zip
s3cmd cp --acl-public s3://<bucket>/windows/DualityVPN-windows-x64-<previous>.zip.sha256 s3://<bucket>/DualityVPN-windows-x64.zip.sha256
```

then purge the CDN cache for the two names (DigitalOcean control panel > Spaces > CDN > Purge
cache).

## Not covered yet

- The exe is not signed: SmartScreen warns on first start, `README.txt` says what to click.
- No installer: the zip is the app.
- Tested on Windows 11 on Arm (x64 under emulation) only; no real x64 PC yet.
