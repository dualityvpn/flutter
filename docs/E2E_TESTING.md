# E2E testing (Android app)

## App start configuration — which stack am I hitting?

The app is always started with a **flavor** (Android build variant) and an **env file**
(`--dart-define-from-file`). They must be paired:

| Flavor | Env file        | API stack | Used for |
|--------|-----------------|-----------|----------|
| `dev`  | `deps/env/dev.json`  | **Test**: the staging API and connectivity config named in that file | development, **all E2E runs** |
| `prod` | `deps/env/prod.json` | **Production**: the API named in that file | releases only |

The backend addresses are the `api_touch_endpoint`, `api_endpoints` and
`connectivity_config_url` values of the env file; the code holds none.

Neither env file is in the repository. Copy `deps/env/example.json` (the keys the code
reads) to `deps/env/dev.json` / `deps/env/prod.json` and fill in the values; the Makefile
targets stop with a message when the file they need is missing.

E2E always runs the `dev` pair (hardcoded in the `test-ui` Makefile target).
Consequences:

- Accounts registered by tests are created on the **test API**, never production.
- AppsFlyer logs a `403` launch status on the dev key in the emulator — expected, harmless.
- Adapty paywalls load against the test placement config.

## Running

Deterministic E2E (WebDriver protocol via `flutter drive`, no Appium/Selenium):

```bash
make test-ui                # DEVICE=emulator-5554, TARGET=integration_test/app_test.dart by default
make test-ui TARGET=integration_test/state_matrix_test.dart
```

`TARGET` is any file of `integration_test/`. Clear the app's data before a run
(`adb shell pm clear <applicationId>`) so it starts logged out. Prefer the
small-screen `duality_small` AVD (see "AVD requirements").

## State-variation matrix

`integration_test/state_matrix_test.dart` complements the happy-path
`app_test.dart` (which stays untouched so the base flow stays green) by driving
the app into *deliberately non-happy* states and screenshotting each one:

| # | Section | States captured |
|---|---------|-----------------|
| 1 | Registration validation | empty-form errors, invalid email (`not-an-email`), weak/short password, password mismatch |
| 2 | Login | empty form, bad-credentials error dialog |
| 3 | Dashboard connection | disconnected, connecting (transient), VPN-permission-or-connecting, connect result (connected *or* the error the emulator's missing tun produces — both are valid states), airplane-mode no-network, network restored |
| 4 | Locale variation | welcome + dashboard + subscriptions in `en`, `de`, `ru`, `ja` (in-app switch via `AppBloc.changeLocale`, no restarts needed) |
| 5 | Free-tier paywall | subscriptions page as free user, premium-locked server list |

Run it:

```bash
make test-ui TARGET=integration_test/state_matrix_test.dart
```

### How screenshot names encode the expected state

Names follow **`NN_screen__state[__locale]`**, e.g.
`04_registration__weak_password_error`, `18_dashboard__home__ru`. The slug is
the state the app *should* be in, so a screenshot that shows a different state
is a finding; with a `__<locale>` suffix, English text left on the screen is one
too.

### Capture-and-continue

Every state is wrapped so a failure records the state as *skipped* instead of
aborting the run; a `STATE-MATRIX SUMMARY` of captured vs skipped states is
logged at the end of the drive output. Sections that depend on a logged-in
session register a fresh throwaway account first (shared helper
`registerNewAccount` in `integration_test/helpers.dart`, extracted from
`app_test.dart` along with `shot`/`settle`/`scrollIntoView`).

Structural constraint: flutter_test unmounts the whole widget tree at the end
of every `testWidgets`, so each E2E file that keeps one app session alive is a
SINGLE `testWidgets` with sequential sections — don't split it back into
multiple tests.

### Screenshot and host-command markers

On-device capture (`binding.takeScreenshot`) is NOT used: it requires
`convertFlutterSurfaceToImage()`, which deadlocks the test isolate on current
emulator images (observed on API 36, software and host-GPU renderers alike,
Impeller on or off) — and Android only delivers those screenshots to the
driver after the whole run anyway.

Instead the test prints marker lines (`shot`/`hostCmd` in
`integration_test/helpers.dart`) for a host-side process that streams the
`flutter drive` stdout:

- `E2E-SHOT:<name>` — capture the screen now, e.g. with
  `adb exec-out screencap -p > <name>.png` (native capture, so system dialogs
  such as the VPN permission prompt are visible too).
- `E2E-CMD:<cmd>` — run an `adb shell` command the device cannot run itself:
  `airplane_on`, `airplane_off`, `key_<keycode>` (`key_4` = BACK dismisses
  native share/paywall sheets).

The repository has no such host process: with plain `make test-ui` the markers
are only printed, no screenshots are taken and the airplane-mode states are not
toggled. The assertions run either way.

### Watching a run

A wedged test isolate produces no more stdout. To check for a frozen UI, compare
the device screen hash over time — a deadlocked UI never changes:

```bash
# Freeze check: same md5 twice in a row = the UI is frozen.
while sleep 5; do adb -s emulator-5554 exec-out screencap -p | md5; done
```

| Stall signature | Symptom on stdout |
|---|---|
| `convertFlutterSurfaceToImage` deadlock (why screenshots are taken host-side) | stdout goes silent mid-test |
| `pumpAndSettle` on an animated screen (pulsing connect button) | silent for the full 10-min pumpAndSettle timeout |
| Stuck / >10s cold start that never reaches WelcomePage | silent after launch |

## Per-flow files

Each flow area is a focused file, run with `make test-ui TARGET=<file>`:

| File | Flow area |
|---|---|
| `integration_test/auth_flow_test.dart` | OAuth reachable, forgot-password/reset, logout |
| `integration_test/routing_flow_test.dart` | custom routing rules (intro/create/rules/delete) |
| `integration_test/account_flow_test.dart` | profile, change email/password, delete-cancel |
| `integration_test/settings_flow_test.dart` | network, notifications, language, legal webviews |
| `integration_test/referral_flow_test.dart` | refer-a-friend, share link/QR, invited list |
| `integration_test/subscriptions_flow_test.dart` | plans/packages, Buy→paywall, upgrade prompt |
| `integration_test/localization_sweep_test.dart` | welcome/dashboard/subscriptions/profile × en/de/ru/ja |

The full flow→covered/partial/skipped matrix (with screenshot names and gaps) lives in [`docs/E2E_COVERAGE.md`](E2E_COVERAGE.md).

> **Persistent account:** an account exists on one backend only, so the
> persistent E2E account (`E2E_EMAIL`, see "Test data") may not exist on the
> backend a run targets. The per-flow files do **not** rely on it —
> every logged-in file registers a fresh throwaway account via
> `registerNewAccount`. Those accounts are **unverified**, so any
> flow gated on email confirmation (VPN connect) captures the mailbox-confirm
> gate as a state, which is expected on the emulator, not a failure.

## Login flow + connect variations

`integration_test/login_flow_test.dart` reaches the dashboard by **logging in**
with the persistent E2E account (below) instead of registering, then tries
several connect flows, screenshotting each attempt/result state:

- (a) default server connect (`10_dashboard__connect_default_*`)
- (b) alternative (non-premium) server selected on the servers page, then
  connect (`20_servers__alternative_selected`, `21_dashboard__connect_alt_server_*`)
- (c) Routing options page, toggle if available, then connect (`30_`/`31_`)
- (d) Network options page, toggle a switch, connect, then restore the switch
  (`40_`–`43_`)

If the persistent account doesn't exist yet (first-ever run) the test registers
it with exactly the credentials passed in `E2E_EMAIL` / `E2E_PASSWORD` — after
that, login always works.

It needs the `E2E_EMAIL` / `E2E_PASSWORD` defines, so run it with
`flutter drive` directly (see "Test data").

## Test data

The login-flow test (`login_flow_test.dart`) uses a persistent free-tier account,
so the suite reaches the dashboard via login instead of registering a new account
every run. Its e-mail and password are not in the repository. The test reads them
from two `--dart-define` values and fails at its first step when either is absent:

| Define         | Value |
|----------------|-------|
| `E2E_EMAIL`    | e-mail of the persistent account |
| `E2E_PASSWORD` | its password |

`integration_test/helpers.dart` exposes them as `kE2eEmail` / `kE2ePassword`.

Pass them to `flutter drive`:

```bash
flutter drive --driver=integration_test/driver.dart \
  --target=integration_test/login_flow_test.dart \
  --flavor=dev --dart-define-from-file=deps/env/dev.json \
  --dart-define=E2E_EMAIL="$E2E_EMAIL" --dart-define=E2E_PASSWORD="$E2E_PASSWORD"
```

`auth_flow_test.dart` types `E2E_EMAIL` into the reset-password form; without it
that state is recorded as skipped.

The test registers the account on its first run. Use an address whose mailbox
you can read, and keep the account on the free tier — the free-tier paywall
states depend on it staying free.

**Email confirmation (one-time):** the app refuses VPN connects until the
account's email is confirmed ("Check your mailbox to confirm address"). After
the account is first registered, open the confirmation email sent to
`E2E_EMAIL` and follow its link. Fresh throwaway accounts used by the state
matrix stay unconfirmed — their connect attempt legitimately captures the
confirm-mailbox gate as a state.

### AVD requirements

- **≥ 2 GB RAM** — the app plus the integration-test harness OOMs smaller AVDs
  (`duality_small` is configured with `hw.ramSize = 2048`).
- **Impeller stays off** for debug builds via
  `android/app/src/debug/AndroidManifest.xml`
  (`io.flutter.embedding.android.EnableImpeller` = `false`, debug builds only)
  — don't remove that meta-data entry. Historical note: Impeller hangs
  `convertFlutterSurfaceToImage()` on emulators; on API 36 images the
  conversion deadlocks even with Impeller off, which is why screenshots are
  taken host-side with `adb screencap` (see above).
- Disable animations on the AVD (`settings put global *_animation_scale 0`)
  for stable screenshots.
- `duality_small` uses a temp data partition
  (`disk.dataPartition.path = <temp>`), so every cold boot is factory-fresh;
  run `adb shell pm clear <applicationId>` before each drive so tests always
  start logged-out (a "Failed" from pm clear just means the app wasn't
  installed yet).
- VPN may not fully establish on an emulator (no native tun) — the resulting
  error state is expected and is captured as
  `15_dashboard__after_connect_attempt` (state matrix) / the `*_result` shots
  (login flow). Unconfirmed accounts additionally hit the email-confirmation
  gate first (`14_dashboard__email_confirm_required`).

## Paywall screenshots (`SHOW_PAYWALL_QA`)

A debug build can open one placement's Adapty paywall on start, without login:

```bash
flutter run --debug --flavor prod --dart-define-from-file deps/env/prod.json \
  --dart-define=SHOW_PAYWALL_QA=paywall_qa
```

- The value is an Adapty placement id: one of `ConfigPaywallPlacement` (the
  placements of the catalogue, `paywalls.json`) or a test one such as
  `paywall_qa`. A placement that is not in the catalogue gets the onboarding
  strings.
- The custom tags are filled exactly as in the real flow (`paywall_tags.dart`),
  in the device language. Change the emulator's language to shoot each locale.
- Adapty is activated as the customer user `paywall-qa`, so the run creates or
  reuses that profile in Adapty.
- It skips the first-connect and APK checks: a debug build installed by
  `flutter` counts as an APK install and otherwise never gets a paywall.
- Release and profile builds ignore the define.

## Related docs

- [`docs/E2E_COVERAGE.md`](E2E_COVERAGE.md) — coverage matrix of the flows
- Umbrella repo `docs/codestyle/testing-e2e.md` — cross-platform (Flutter + iOS) pipeline
