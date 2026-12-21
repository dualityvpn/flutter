<div align="center">

<img src="https://dualityvpn.io/icon-192.png" width="96" height="96" alt="Duality VPN">

# Duality VPN for Android

The Android client of Duality VPN: a Flutter app, a Kotlin `VpnService` and a Go tunnel library
built from Xray-core and tun2socks.

<img src="docs/screenshots/android.png" alt="Duality VPN on Android: connected, server list, a routing rule, rule creation, menu and settings" width="100%">

[![Licence: GPL-3.0](https://img.shields.io/badge/licence-GPL--3.0-blue.svg)](LICENSE)
![Dart 3.9](https://img.shields.io/badge/dart-3.9-0175C2.svg)
![Flutter 3.35](https://img.shields.io/badge/flutter-3.35-02569B.svg)
![Platform: Android 7.0+](https://img.shields.io/badge/platform-Android%207.0%2B-lightgrey.svg)

<a href="https://dualityvpn.io/download?utm_source=github&utm_medium=readme&utm_campaign=open-source&utm_content=flutter"><img src="https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png" alt="Get it on Google Play" height="84"></a>

[Website](https://dualityvpn.io/?utm_source=github&utm_medium=readme&utm_campaign=open-source&utm_content=flutter) ·
[App Store](https://apps.apple.com/app/apple-store/id6752567973?pt=128119500&ct=github-flutter&mt=8) ·
[Google Play](https://play.google.com/store/apps/details?id=com.fprojects.duality&referrer=utm_source%3Dgithub%26utm_medium%3Dreadme%26utm_campaign%3Dopen-source%26utm_content%3Dflutter)

[Backend](https://github.com/dualityvpn/backend) ·
[Site](https://github.com/dualityvpn/site) ·
[iOS and macOS](https://github.com/dualityvpn/ios) ·
**Android** ·
[Config](https://github.com/dualityvpn/config) ·
[Node](https://github.com/dualityvpn/node)

</div>

This repository is the Duality VPN app published on Google Play, one of the six repositories
linked above that the running service is built from. A clone builds a debug app with stand-in
artwork and an example Firebase project (see [Build](#build)). The same app also builds for
Windows, as an experimental second platform (see [Windows](#windows-experimental)).

## Features

| Capability | Mechanism in the code | Windows (experimental) |
|---|---|---|
| Tunnel | [Xray-core](https://github.com/XTLS/Xray-core) and [tun2socks](https://github.com/xjasonlyu/tun2socks) in one Go library (`android/xray/libxray-src`), run by `DualityVpnService.kt` in its own process. | Xray-core for Windows with its Wintun adapter (see [Windows](#windows-experimental)) |
| Wire protocol | Chosen by the server. The Xray configuration comes from the backend (`/v4/vpn/config`, or `/v3/vpn/config` when that one does not connect) and is passed through unchanged; the app only adds a local SOCKS inbound when the configuration has none (`XrayConfigBuilder.kt`). The library links every protocol and transport of Xray-core (`main/distro/all` in `libxray.go`). | Same (the configuration passes through; the tunnel adds a `tun` inbound and binds the outbounds to the physical adapter) |
| Reconnect on network change | The service restarts the tunnel when the device moves between networks, with a 1 s debounce and a restart rate cap (`NetworkChangeMonitor.kt`, `NetworkChangeDecider.kt`). | Xray is started again when the default route moves to another adapter; xray.exe is restarted when it ends on its own |
| Kill switch | A system setting: Always-on VPN with "Block connections without VPN". The row "Kill switch" in Settings says so and opens the system VPN settings (`kill_switch_settings_item.dart`, `system_vpn_settings_service_impl.dart`, `MainActivity.kt`: `openVpnSettings`). See [Privacy and security facts](#privacy-and-security-facts). | Android only. Windows has none: when the tunnel is down, traffic goes out directly |
| Quick Settings tile | Switches the VPN on and off with the last stored configuration (`DualityTileService.kt`, `DualityConfigStore.kt`). | Android only |
| Sign-in | Registration and login with e-mail and password, password reset, and Google sign-in through Firebase Auth. The Google button is shown only when the device supports it (`lib/features/auth`). | E-mail and password. Google sign-in: Android only (the button is hidden where the device does not support it) |
| Account | Change e-mail, change password, log out, delete the account (`lib/features/profile`, `change_email`, `change_password`). | Same |
| Servers | Server list and server selection (`lib/features/servers`). | Same |
| Routing rules | Rules by country: create, list and delete (`lib/features/routing`). | Same |
| Network setting | An option not to route traffic within the user's current country through the VPN (`lib/features/network`). | Same |
| Router setup | A side menu row "Set up a router" opens a screen that says what a VPN on the router does and links to the guide on the site (`website_url` + `/router`, `router_setup_guide.dart`): open it in the in-app browser or send the link with the system share sheet (`lib/features/router_setup`). | Same |
| Plans and purchases | Traffic and plan display. Installed from Google Play: paywalls, purchase and restore through [Adapty](https://adapty.io) on top of Google Play Billing. Installed from an APK: the app opens the website signed in with a one-time token from the backend instead of a paywall (`subscription_navigation_service.dart`, `magic_link_service_impl.dart`); `InstallationService.purchaseChannel` decides which, for every button that offers a plan. | Plans are bought on the website: every plan button opens the checkout signed in (magic link to `website_url`, as an APK install); no Adapty, no store paywall |
| Referral | A referral link built with AppsFlyer OneLink, a QR code of the link, sharing of both, and applying a referral code (`lib/features/referral`, `lib/core/services/referral`). | Link and QR code; AppsFlyer attribution is Android only |
| Push notifications | Firebase Cloud Messaging, with an on/off setting (`lib/core/services/fcm`, `lib/features/notifications`). | Android only |
| In-app review prompt | Google Play review API (`lib/core/services/app_review`). | Android only |
| Deep links | `https://<site host>/referral` (host of `website_url`), `https://<appsflyer_one_link_domain>/<appsflyer_one_link_id>` and the `dualityvpn://` scheme (`AndroidManifest.xml`; the hosts and the id are manifest placeholders set by `android/app/build.gradle.kts` from the build-time values). | Android only |
| Backend address fallback | The list of API hosts comes from the build-time values and is refreshed from an encrypted remote file (AES-256-CBC, key derived with PBKDF2-HMAC-SHA256); a failed request is retried on the next host (`lib/core/services/connectivity`, `lib/core/services/http/endpoint_fallback_interceptor.dart`). | Same |
| Languages | 21, the same as the iOS app: Arabic (right to left), Armenian, English, French, German, Greek, Hindi, Indonesian, Italian, Japanese, Kazakh, Kyrgyz, Polish, Portuguese, Romanian, Russian, Spanish, Turkish, Ukrainian, Uzbek and Vietnamese (`lib/l10n`). | Same |

## How it works

```
apps ──► TUN interface (VpnService.Builder: 10.0.0.2/24, route 0.0.0.0/0, MTU 1500)
              │ file descriptor
              ▼
         tun2socks ──► socks5://127.0.0.1:10808 ──► Xray-core ──► outbound from the backend
         └──────────────── libxray.aar, process :dualityXrayService ───────────────┘
```

1. The Dart side asks the backend for a configuration (`/v4/vpn/config`) and passes the JSON to
   Kotlin over the method channel `com.duality.vpn/tunnel` (`MainActivity.kt`: `connect`,
   `disconnect`, `getStatus`, and others). When that configuration cannot be fetched past the
   backend (no connection, an error page without the backend's error body) or its tunnel fails the
   touch check or the 30 s connect limit, the app connects once with the previous configuration
   (`/v3/vpn/config`) and keeps using it until the app process ends (`ConnectVpnUseCase`). The
   configuration that connected is the one kept for the Quick Settings tile.
2. `DualityVpnService` runs as a foreground service in the process `:dualityXrayService`.
   `VpnInterfaceManager.kt` creates the TUN interface: IPv4 only (no IPv6 address or route is
   added, so Android blocks IPv6 for the apps under the VPN), DNS server `8.8.8.8`, the app's own
   package excluded, no `allowBypass()` (apps cannot move their traffic off the VPN).
   When the system starts the service for Always-on VPN (action `android.net.VpnService`, no
   configuration in the intent), it connects with the last stored configuration
   (`DualityConfigStore.kt`, the one the Quick Settings tile uses) and stops when there is none.
3. `XrayConfigBuilder.kt` adds the SOCKS inbound on port 10808 (no authentication, UDP on,
   sniffing off). The configuration is written to the app's private directory and Xray-core is
   started from it; its sockets are protected with `VpnService.protect()` through the dialer
   controller of `libxray.go`.
4. tun2socks takes the TUN file descriptor and forwards to the SOCKS inbound.
5. The service and the activity are separate processes, so `MainActivity` polls the service
   status and reports it to Dart with `onStatusChanged`.

Sniffing is off because of a panic in the QUIC sniffer of Xray-core
([XTLS/Xray-core#4396](https://github.com/XTLS/Xray-core/issues/4396)); see
[android/xray/libxray-src/README.md](android/xray/libxray-src/README.md). Routing rules that
match by domain depend on sniffing; rules that match by IP do not.

### Layout

```
lib/
├── core/                   di, navigation, services, ui, constants, errors, usecases
├── features/<feature>/
│   ├── data/               datasources, models, repository implementations
│   ├── domain/             entities, repository interfaces, use cases
│   └── presentation/       bloc, pages, widgets
├── l10n/                   *.arb, one per language
└── generated/              product_config.dart (plans and products; generated, not committed)
android/
├── app/                    Kotlin: MainActivity, VpnService, Quick Settings tile, billing guard
└── xray/                   Kotlin wrapper (XrayNative.kt) and the Go source of the tunnel library
windows/                    the Windows runner (C++): window, manifest, job object, single instance; tunnel/ is fetched
config/                     git submodule: the shared configuration (strings, generators, example catalogue)
assets/                     images (fetched), svg, fonts
deps/
├── env/example.json        keys of the build-time values
├── downloads.lock          what a build downloads (fetch.sh puts it in place)
├── fetch.sh                puts the files of downloads.lock in place
└── placeholders/           stand-ins for the artwork and the product constants that are not in the repository
scripts/                    build_libxray.sh, generate_l10n.sh, release_android.sh
test/                       unit and bloc tests
integration_test/           end-to-end flows (driver.dart drives them); windows_tunnel/ (tunnel test on Windows)
```

The Kotlin code is in the package `app.duality` (the Gradle `namespace`). The application id the
app is published under is not in the repository: it is read from `android/identity.properties`
(see [Inputs that are not in the repository](#inputs-that-are-not-in-the-repository)). There is no `ios/`, `macos/`, `web/` or `linux/`
directory: the tree builds for Android and, experimentally, for Windows (`windows/`); the iOS app
is a separate native project. Some Dart code still branches on `Platform.isIOS`.

### Layering

Feature-first Clean Architecture, described in [docs/CODESTYLE.md](docs/CODESTYLE.md).

| Concern | Library | Rule |
|---|---|---|
| State | `flutter_bloc`, `freezed` | Events and states are immutable freezed unions. |
| Errors | `dartz` | Repositories return `Either<Failure, T>`. |
| Dependency injection | `injectable`, `get_it` | Generated `injectable.config.dart`. |
| Network | `dio` | Interceptor chain: logging, endpoint fallback, auth. Routes in `lib/core/constants/api_routes.dart`. |
| Navigation | `go_router` | `lib/core/navigation/app_router.dart`. |
| Imports | | Package imports only (`analysis_options.yaml`). |

## Build

### Toolchain

| | Version | Where it is set |
|---|---|---|
| Dart SDK | `^3.9.2` | `pubspec.yaml` |
| Flutter | 3.35.3 in CI (ships Dart 3.9.2); 3.35.7 in `android-release.yml` and in `.fvmrc` | `.github/workflows/`, `.fvmrc` |
| Android minSdk | 24 (Android 7.0) | `android/app/build.gradle.kts` |
| Android targetSdk, compileSdk | taken from the Flutter Gradle plugin of the installed Flutter SDK | `android/app/build.gradle.kts` |
| Android NDK | 28.0.12433566 | `android/app/build.gradle.kts` |
| Java | source and target 11; the release workflows run JDK 17 | `android/app/build.gradle.kts` |
| Gradle | 8.12 | `android/gradle/wrapper/gradle-wrapper.properties` |
| Android Gradle Plugin | 8.8.0 | `android/settings.gradle.kts` |
| Kotlin | 2.1.0 | `android/settings.gradle.kts` |
| Go, for the tunnel library | 1.25.7 | `android/xray/libxray-src/go.mod` |

### Make targets

`make` (or `make help`) lists the targets of the `Makefile` with one line each. The targets call
`flutter`, `dart` and the scripts in `scripts/`; the sections below name the target and the
commands behind it.

| Group | Targets |
|---|---|
| Setup | `setup`, `fetch`, `fetch-real`, `libxray`, `firebase-init`, `clean` |
| Code generation | `gen`, `l10n`, `splash` |
| Build | `run`, `apk-prod`, `aab-prod` |
| Test | `analyze`, `test`, `test-ui` |
| Release | `release-android`, `release-android-internal`, `promote-production` |

### Generate, analyse, test

Generated Dart code (`*.g.dart`, `*.freezed.dart`, the injectable config and the localisation
class) is not committed, so it has to be generated after every checkout. These are the steps of
CI (`.github/workflows/main.yml`); they need no env file:

```
deps/fetch.sh
flutter pub get
dart run intl_utils:generate
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

`make fetch gen analyze test` runs the same steps. `make setup` runs `deps/fetch.sh`, generates
the product constants (`make constants`) and runs the generation steps. Without the private assets
the analysis and the tests run on the stand-in product constants (the example catalogue).

### Inputs that are not in the repository

| Input | Path | How it is supplied |
|---|---|---|
| Tunnel library, geo data, artwork | `android/xray/libXray/libxray.aar`, `android/app/src/main/assets/geo/`, `assets/images/`, the launcher icon | Not committed. Listed in `deps/downloads.lock`; `deps/fetch.sh` puts them in place and Gradle runs it before every build. See [What a build downloads](#what-a-build-downloads). |
| Application id | `android/identity.properties` (`applicationId=...`) | Not committed. The id the app is published under on Google Play, from the private assets repository (`deps/fetch.sh`). Gradle reads it when it configures the build, before its own run of `deps/fetch.sh`, so on a fresh clone run `make fetch` (or `make setup`) first. Without it the build uses `android/identity.example.properties` (`com.example.duality`, the package name of `android/app/google-services.example.json`); a release build is refused. The scripts that talk to Google Play or to a device read it through `scripts/application_id.py`. The launcher activity and the Quick Settings tile are declared under that id (`<id>.MainActivity`, `<id>.xray.DualityTileService`), the names a home screen icon or a tile added by a user refers to; Gradle generates those two subclasses of the classes in `app.duality` for every variant. |
| Product catalogue | `catalog/` (`products.json`, `plans.json`, `paywalls.json`) | Not committed. The operator's products, store ids, trials and paywall placements, from the private assets repository (`deps/fetch.sh`). Without access there is no `catalog/`. |
| Adapty fallback paywalls | none | Not bundled. Paywalls and products come from Adapty at run time, or from the SDK's cache of an earlier fetch; on a first launch without a connection no paywall is shown. A fallback file exported from the Adapty dashboard holds the operator's paywall and product ids, so it would be added as a private asset with a stand-in, not committed. |
| Product constants | `lib/generated/product_config.dart` | Not committed. Generated from `catalog/` by `scripts/generate_l10n.sh --constants`, which Gradle runs before every build; without the catalogue it is the stand-in from `deps/placeholders/`, the constants of the example catalogue of the config repository. A release build refuses the stand-in. See [Strings and product constants](#strings-and-product-constants). |
| Build-time values | `deps/env/dev.json`, `deps/env/prod.json`, passed with `--dart-define-from-file` | Not committed (`.gitignore`). `deps/env/example.json` is committed and lists the keys, with example hosts, a fake Firebase project and the secret values empty: copy it to `deps/env/dev.json` or `deps/env/prod.json` and fill it in. `make aab-prod` and `make apk-prod` stop with a message when `deps/env/prod.json` is missing. The release workflows write `deps/env/prod.json` from the secret `ENV_PROD_JSON` of the `prod` environment, which holds the whole file, and fail when its keys differ from `deps/env/example.json`. |
| Firebase project | `android/app/google-services.json` and the `firebase_*` build-time values | Not committed. The google-services Gradle plugin needs the file; `lib/firebase_options.dart` builds the options from the build-time values. When the file is missing, Gradle copies `android/app/google-services.example.json` (fake values, the package name `com.example.duality` of `android/identity.example.properties`) to its place: the app builds and starts, Firebase calls fail. A release build with the example file is refused. The release workflows write the file from the secret `GOOGLE_SERVICES_JSON` of the `prod` environment. `firebase.json` (written by `make firebase-init`) is not committed either. |
| Signing, release only | `android/key.properties` with `keyAlias`, `keyPassword`, `storeFile`, `storePassword` | Not committed. The release workflows write it and the keystore from the secrets `KEYSTORE_BASE64`, `KEYSTORE_STORE_PASSWORD`, `KEYSTORE_KEY_PASSWORD`, `KEYSTORE_KEY_ALIAS`. |
| Backend | | Not part of this repository. The app does not work without a backend that implements the API in `lib/core/constants/api_routes.dart`: [dualityvpn/backend](https://github.com/dualityvpn/backend). |

### What a build downloads

`deps/fetch.sh` is a copy of `fetch/fetch.sh` in [dualityvpn/config](https://github.com/dualityvpn/config#fetchsh), the same in every repository that has it: edit it there and copy it here. The workflow `fetch.sh` fails when the two differ.

`deps/downloads.lock` is the one list of what a build takes from outside the repository. It is written
in named blocks (`[geoip.dat]`, ..., `[private assets]`), described at the top of
`deps/fetch.sh`. `deps/fetch.sh` (`make fetch`) puts each block in place; Gradle runs it
before `preBuild` and before Flutter bundles the assets, so a clone builds with no extra step.
Before `flutter analyze` or `flutter test` on a fresh clone, run it once by hand. With every file
in place it uses no network.

| File | Path | Source | Licence |
|---|---|---|---|
| `geoip.dat` | `android/app/src/main/assets/geo/` | [v2fly/geoip](https://github.com/v2fly/geoip) | CC BY-SA 4.0 |
| `geosite.dat` | `android/app/src/main/assets/geo/` | [v2fly/domain-list-community](https://github.com/v2fly/domain-list-community), published there as `dlc.dat` | MIT |
| `libxray.aar` | `android/xray/libXray/` | [dualityvpn/artifacts](https://github.com/dualityvpn/artifacts), built from `android/xray/libxray-src` | Xray-core MPL-2.0, tun2socks MIT |
| `Xray-windows-64.zip`, unpacked (Windows only, `FETCH_TARGET=windows`) | `windows/tunnel/` | [XTLS/Xray-core v26.2.6](https://github.com/XTLS/Xray-core/releases/tag/v26.2.6) | Xray-core MPL-2.0; `wintun.dll` Wintun prebuilt binaries licence; geo data CC BY-SA 4.0 and MIT |
| Artwork | `assets/images/`, `android/app/src/main/res/mipmap-*`, `ic_launcher-playstore.png` | the private assets repository, or the stand-ins in `deps/placeholders/` | licensed from a third party, not redistributable |
| Application id | `android/identity.properties` | the private assets repository; no stand-in (the build falls back to `android/identity.example.properties`) | the operator's own |
| Product catalogue | `catalog/` | the private assets repository; no stand-in (the stand-in is the generated `lib/generated/product_config.dart` in `deps/placeholders/`) | the operator's own |

- A public file is pinned by its SHA-256. It is downloaded only when no destination holds a file
  with that checksum, and a download with another checksum is refused.
- The illustrations are licensed from a third party; the licence does not allow redistribution,
  so they are kept in a private repository; `deps/placeholders/` holds a neutral stand-in for each
  file, at the same path, in the same format and size. The real files are taken from a checkout
  named by `DUALITY_ASSETS_DIR`, from a checkout next to this repository (`../assets` or
  `../duality-assets`), or, in CI, from a clone of `ASSETS_REPO_URL`, at the tag named in the
  `[private assets]` block of `deps/downloads.lock`. Without one of them the stand-ins are copied.
- A release build (`deps/fetch.sh --require-real`, `make fetch-real`) fails without the real
  artwork and catalogue, and Gradle refuses a release build without `android/identity.properties`.
- `make libxray` replaces the pinned `libxray.aar` with a local build. Gradle runs
  `deps/fetch.sh` before every build, which puts the pinned file back unless the `sha256` of
  the `[libxray.aar]` block in `deps/downloads.lock` is changed to that of the new file.

### Tunnel library

`make libxray` runs `scripts/build_libxray.sh`, which checks for `go`, `gomobile` and `gobind`,
prints the install commands when one is missing, and runs:

```
cd android/xray/libxray-src
gomobile bind -v -target=android -androidapi=21 -o ../libXray/libxray.aar .
```

`gomobile` and `gobind` are installed at the `golang.org/x/mobile` version of
`android/xray/libxray-src/go.mod`:

```
go install golang.org/x/mobile/cmd/gomobile@<version>
go install golang.org/x/mobile/cmd/gobind@<version>
```

`ANDROID_HOME` has to point at an Android SDK with the NDK. The Kotlin wrapper imports the Go
package as `libXray.LibXray` (`android/xray/src/main/kotlin/XrayNative.kt`), which is the name
`gomobile bind` gives it without `-javapkg`.

### Run

```
cp deps/env/example.json deps/env/dev.json      # then fill in the values
flutter run --flavor dev --dart-define-from-file deps/env/dev.json
```

`make run` runs the same command on the device named by `DEVICE` (default `emulator-5554`).

### Release

Release builds need the signing configuration, the real `google-services.json`, the real
artwork and the product constants generated from the real catalogue (Gradle runs
`scripts/generate_l10n.sh --constants --require-real`, which needs the `config` submodule and
Python 3.10 or later):

```
flutter build apk --flavor prod --dart-define-from-file deps/env/prod.json --release
flutter build appbundle --flavor prod --dart-define-from-file deps/env/prod.json --release
```

`make apk-prod` and `make aab-prod` run these two commands.

There are two flavours, `dev` and `prod`, with the same application id.

| Workflow | Trigger | What it does |
|---|---|---|
| `main.yml` | every push and pull request | The generate, analyse and test steps above; each one blocks. It needs no secret, so pull requests from forks run it. |
| `android-release.yml` | manual, on the default branch or a tag `android-v*` | `build-internal`: builds a signed `prod` bundle and publishes it to a Google Play testing track (secret `PLAY_SERVICE_ACCOUNT_JSON`). `promote-production`: promotes an existing version code to production at a staged rollout, behind the `production` environment; it does not build. |
| `deploy-google-play.yml` | a tag `android-v*` or `v[0-9]*` (both platforms, docs/ANDROID_RELEASE.md, "Releasing both"), or manual on the default branch | Builds a signed `prod` APK and uploads it to object storage (secrets `DO_SPACES_ACCESS_KEY`, `DO_SPACES_SECRET_KEY`, `DO_SPACES_BUCKET`, `DO_SPACES_REGION`, optional `DIGITALOCEAN_ACCESS_TOKEN` for the CDN purge). |

Both release workflows also need `ENV_PROD_JSON`, `GOOGLE_SERVICES_JSON` and `ASSETS_REPO_URL`;
the `config` submodule that generates the product constants is public and is checked out without
a token. A run started from any other branch stops before its first step, the dispatch inputs reach the
scripts only through `env:`, and the signed bundle and APK are not kept as workflow artifacts
(they are public in a public repository). The runbook is
[docs/ANDROID_RELEASE.md](docs/ANDROID_RELEASE.md).

### Strings and product constants

Texts, plan numbers and product facts come from the shared configuration repository
([dualityvpn/config](https://github.com/dualityvpn/config)), attached here as the git submodule
`config/`. Its generator (`python3 -m duality_config.tools.generate --platforms flutter`, Python
3.10 or later) writes two kinds of file:

| File | From | In git | Without the submodule |
|---|---|---|---|
| `lib/l10n/intl_*.arb`, the strings, one file per language | the strings of the config | yes | the committed files are used |
| `lib/generated/product_config.dart`: products (store product id, period, traffic limit, Google Play trial), plan and referral numbers, paywall placements | the product catalogue in `catalog/` | no | the file in place is kept, or the stand-in is put there |
| `deps/placeholders/lib/generated/product_config.dart`, the stand-in of that file | the example catalogue of the config (`examples/minimal`) | yes | the committed file is used |

The product catalogue is the operator's and is not in this repository: `deps/fetch.sh` copies
it into `catalog/` from the private assets repository (see
[What a build downloads](#what-a-build-downloads)). The app does not read it; it uses the
generated constants.

- `scripts/generate_l10n.sh --constants` writes the stand-in and, from `catalog/`,
  `product_config.dart`. Gradle runs it before every build (after `deps/fetch.sh`), and so does
  `make setup` (`make constants`).
- Without access to the private assets there is no `catalog/`: `deps/fetch.sh` copies the
  stand-in from `deps/placeholders/` with the artwork, and the app builds, runs, is analysed and tested
  with the example catalogue's ids and numbers (`example.premium.month`, placement
  `example_onboarding`). Purchases do not work with them. A `catalog/` left from an earlier fetch
  is used until it is deleted.
- A release build (`--require-real`: Gradle for a release variant, the release workflows,
  `scripts/release_android.sh`) fails without `catalog/`, the submodule or Python 3.10+.
- `make l10n` (`scripts/generate_l10n.sh`) also regenerates the strings and runs `intl_utils`. Run
  it after moving the submodule to a new version, and commit the `.arb` files and the stand-in.

`DUALITY_CONFIG_DIR` names another checkout of the config repository, `PYTHON` another
interpreter. The strings are the iOS app's: the same keys, each a getter on `S` named by the key in
lower camel case (`Dashboard.ButtonTitle.Connect` -> `dashboardButtonTitleConnect`), in every
language of the config. Do not edit these files by hand; change the configuration and regenerate.

The generated file holds no price amounts. The price on a paywall is the localised price of the
store product, read through Adapty at run time (`lib/core/services/paywall/paywall_tags.dart`), and
so is the free trial: the trial line comes from the store offer, not from the constants.

## Windows (experimental)

Status: experimental. The same Flutter app builds for Windows 10 and 11 (x64; on Windows on Arm the
x64 build runs under emulation). It is not released, not signed and not in any store.

### What is implemented

- The app itself: the same screens, sign-in with e-mail and password, servers, routing rules,
  traffic and plan display. The window has the phone layout (430 x 900).
- The tunnel, behind the same interface as the Android one (`TunnelPlatform`,
  `lib/core/services/vpn/tunnel/`): `TunnelPlatformModule` gives the app
  `WindowsTunnelPlatform` on Windows and `MethodChannelTunnelPlatform` (the Android service) on
  Android. Nothing else in `lib/` knows which platform it runs on for the tunnel.
- Not on Windows: kill switch, Quick Settings tile, push notifications, store purchases, Google
  sign-in, AppsFlyer, the review prompt, deep links (the [Features](#features) table).

### How the tunnel works

```
apps ──► routes 0.0.0.0/1, 128.0.0.0/1, ::/1, 8000::/1 ──► Wintun adapter "DualityTunnel"
                                                         (10.233.233.2/30, DNS 8.8.8.8, 1.1.1.1)
                                                                   │
                          xray.exe: tun inbound ──► outbounds of the backend's configuration
                                                     │ sockopt.interface = the physical adapter
                                                     ▼
                                                 the server
```

1. The app asks the backend for the configuration, as on Android, and hands it to
   `WindowsTunnelPlatform` (`lib/core/services/vpn/windows/`).
2. `WindowsXrayConfig` passes the configuration through and adds what Windows needs: a `tun`
   inbound (Xray-core creates the Wintun adapter `DualityTunnel`), `sockopt.interface` on every
   outbound that dials out itself, set to the adapter of the default route, so that Xray's own
   connections leave through it and not back into the tunnel (Android uses
   `VpnService.protect()` for this), and the server address as an IP address: the `ip_address`
   the backend publishes next to the host name, or the address looked up before the tunnel is up.
   The host name stays the TLS server name and the WebSocket host.
3. xray.exe starts; when the adapter appears, `netsh` gives it the lowest interface metric (no
   duplicate address detection, so the address is usable at once), its addresses, DNS servers
   and four routes (`WindowsTunnelAdapter`). Everything is set on the
   adapter itself and in the active store only. The computer's default route is not changed.
4. While the tunnel is up, the app restarts xray.exe when it ends on its own (at most 3 times a
   minute) and starts it again bound to the new adapter when the default route moves to another
   one (Wi-Fi to Ethernet), or when the network comes back after it was gone: the balancer of
   the backend's configuration otherwise sends all traffic to its fallback (`blackhole`) until
   its observatory's next probe, up to 2 minutes later. The connection time is kept across these
   restarts.
5. Disconnecting first deletes the four routes, so traffic goes back to the computer's own
   default route even if xray.exe should not end, then ends xray.exe. Wintun removes the adapter,
   and Windows drops its addresses and DNS servers with it. An adapter left by an earlier run
   (Xray-core takes over an adapter of the same name) is cleared before it is set up again.

The app asks for administrator rights when it starts (`windows/runner/runner.exe.manifest`): the
adapter, routes and DNS servers need them. The runner puts the app into a job object that ends
every process the app started when the app ends (`windows/runner/child_process_job.cpp`): if
the app crashes or is ended in Task Manager, xray.exe ends with it and the network is as before.
Windows keeps the adapter of the ended xray.exe for another 15 to 30 s; when the app starts again
in that time and no xray.exe runs, it takes the adapter's routes off at once
(`WindowsTunnelPlatform.cleanUpAtStartup`), and a connect waits for that cleanup.

One app runs at a time (`windows/runner/single_instance.cpp`): the adapter has one name for the
whole computer. The first app holds a machine-wide mutex; a second start brings its window to
the front and exits before the Flutter engine starts. A debug build uses another mutex, so a test
build runs next to an installed app.

Logs: `%LOCALAPPDATA%\Duality VPN\logs\tunnel.log` (what the tunnel did, the commands that failed)
and `xray.log` (what xray.exe printed). The running configuration is
`%LOCALAPPDATA%\Duality VPN\xray_config.json`; it holds the server password.

### Third-party components

Not in the repository: `FETCH_TARGET=windows sh deps/fetch.sh` (`make fetch-windows`) unpacks
the official release `Xray-windows-64.zip` of [Xray-core v26.2.6](https://github.com/XTLS/Xray-core/releases/tag/v26.2.6)
(the version of the Android library) into `windows/tunnel/`, checked by its SHA-256
(`[xray-windows]` in `deps/downloads.lock`); `windows/CMakeLists.txt` installs these files next to
`duality.exe`:

| File | What it is | Licence |
|---|---|---|
| `xray.exe` | Xray-core | MPL-2.0 (`LICENSE-xray-core.txt`) |
| `wintun.dll` | [Wintun](https://www.wintun.net) 0.14, the network adapter driver library of WireGuard LLC, as shipped in the Xray-core release | Prebuilt binaries licence (`LICENSE-wintun.txt`): may be redistributed unmodified with software that uses it only through its API |
| `geoip.dat`, `geosite.dat` | Geo data for routing rules, as shipped in the Xray-core release | CC BY-SA 4.0 (v2fly/geoip), MIT (v2fly/domain-list-community) |

No binary is built by this project for Windows, so nothing has to be published to
`dualityvpn/artifacts` for it.

### Build

On Windows with Flutter 3.35, Visual Studio 2022 with "Desktop development with C++", and Git
for Windows (its `sh` runs `deps/fetch.sh`):

```
sh deps/fetch.sh                     # in Git Bash, with FETCH_TARGET=windows
flutter pub get
dart run intl_utils:generate
dart run build_runner build --delete-conflicting-outputs
flutter build windows --release --dart-define-from-file deps/env/dev.json
```

The app is `build\windows\x64\runner\Release\duality.exe` with the files next to it; the whole
folder is the app. `firebase_core` downloads the Firebase C++ SDK (about 800 MB, 7 GB unpacked)
into the build folder; `FIREBASE_CPP_SDK_DIR` points it at an unpacked copy instead.

The workflow `.github/workflows/build-windows.yml` (Actions > Windows > Run workflow) builds the
same with `deps/env/example.json` and the stand-in artwork, runs `flutter test`, and keeps a zip of the
folder for 7 days. It is started by hand only and uploads nothing to the CDN.

The release for the website is `.github/workflows/deploy-windows.yml`, run by a tag `windows-v*` (or `v[0-9]*` for Android and Windows at once):
the real artwork and icon, `ENV_PROD_JSON`, a zip with one folder `Duality VPN` (the app,
`README.txt` for the user, the licences) uploaded to the CDN next to the APK
([docs/WINDOWS_RELEASE.md](docs/WINDOWS_RELEASE.md)). The app icon is made from the launcher icon
of the artwork by `scripts/make_windows_icon.ps1`; the committed `app_icon.ico` is made from the
stand-in.

### Tunnel test

`integration_test/windows_tunnel/` tests the real tunnel code on a Windows computer against a local
Xray server (no outside server, no secret). From the repository root, in an elevated PowerShell:

```
powershell -ExecutionPolicy Bypass -File integration_test\windows_tunnel\run.ps1
```

It builds a test build of the app (`app_main.dart`: the same runner and tunnel, no sign-in, no
window), starts a Trojan over WebSocket and TLS server shaped like a node, with a self-signed
certificate pinned by the client and the access log on, and runs these scenarios, each with a
timeout; the report is `report.json` in the work folder (`-Work`):

| Id | Scenario | How it is checked |
|---|---|---|
| a | connect | status connected; the adapter exists; `Find-NetRoute` to an internet address picks the adapter; an HTTPS request to `1.1.1.1` succeeds and the server's access log shows `1.1.1.1:443` |
| b | DNS through the tunnel | the adapter has 8.8.8.8 and 1.1.1.1, both routed into it; `Resolve-DnsName` after clearing the cache succeeds and the access log shows a query to port 53 |
| c | IPv6 does not bypass | `Find-NetRoute` to an IPv6 internet address picks the adapter; without an IPv6 default route on the computer: not applicable |
| j | status polls | 20 polls of the status say connected with the same start time |
| d | stability | a request every 5 s for 10 minutes (`-HoldMinutes`), no failure, status connected throughout |
| e | network change | the default route of the physical adapter is removed for 10 s (no traffic meanwhile) and added again; traffic through the server again without a reconnect. `-NetworkChange adapter` disables and enables the adapter instead (it crashed the Windows on Arm virtual machine of UTM: a bugcheck in its VirtIO network driver) |
| f | server restart | the server is stopped for 3 s and started; traffic again |
| k | xray.exe crashes | xray.exe is killed; the tunnel restarts it; traffic again; the start time is unchanged |
| g | disconnect | after connect and disconnect the routes, DNS servers and adapters equal a snapshot taken before |
| l | leftover adapter | an xray.exe holding the adapter without an app (what a crash without the job object leaves) does not block connecting |
| i | 20 cycles | connect and disconnect 20 times (`-Cycles`): no adapter, no xray.exe, no change of routes or DNS left, the handles of the process do not grow |
| h | the app is killed | the test build holds the tunnel; it is ended with `Stop-Process -Force`; xray.exe and the adapter are gone within 30 s (6 to 15 s observed) and routes and DNS equal the snapshot |
| n | second start | the test build runs (`--tunnel-test-idle`); a second start of it exits with code 0 within 10 s and one app remains |

From a Mac with a Windows virtual machine in UTM, `make test-windows-tunnel-utm` runs the same
through the guest agent (`integration_test/windows_tunnel/run_in_utm.sh`).

### If the network stays broken

Disconnecting, closing or killing the app restores the network by itself. Should an adapter or a
route stay (an app version without the job object, a crash of Windows), in an elevated
PowerShell:

```
Get-Process xray -ErrorAction SilentlyContinue | Stop-Process -Force
Get-NetRoute -InterfaceAlias DualityTunnel -ErrorAction SilentlyContinue | Remove-NetRoute -Confirm:$false
ipconfig /flushdns
```

A restart of Windows clears all of it too: nothing the tunnel sets is persistent.

### Known limits

- Unsigned: SmartScreen warns on the first start ("More info", "Run anyway"), and antivirus
  products may look closely at an unsigned program that starts xray.exe.
- Administrator rights are asked for at every start of the app.
- No kill switch: while the tunnel is down or restarting, traffic goes out directly.
- DNS: Windows may also ask the DNS servers of the physical adapter (it sends queries on several
  interfaces), so DNS queries can leave next to the tunnel. Traffic itself goes through the
  tunnel.
- IPv6 goes into the tunnel; where the server has no IPv6, IPv6 connections fail and apps use
  IPv4.
- The app's own traffic goes through the tunnel too (on Android the app is excluded).
- Closing the window ends the app and the tunnel (there is no tray icon).
- Sleep and resume, Wi-Fi roaming and long sessions are not covered by the tunnel test.

## Tests

| Suite | Path | Command |
|---|---|---|
| Unit and bloc tests | `test/` | `flutter test` |
| JUnit tests of the network change logic | `android/app/src/test` | `./gradlew :app:testDevDebugUnitTest` in `android/` |
| Windows tunnel test (real tunnel, local server, administrator rights) | `integration_test/windows_tunnel` | `integration_test\windows_tunnel\run.ps1` on Windows (see [Tunnel test](#tunnel-test)) |
| End-to-end flows on an emulator or device | `integration_test/` (driver: `integration_test/driver.dart`) | `make test-ui TARGET=<file of integration_test/>` |

The end-to-end flows need a running backend and register accounts on it. `make test-ui` runs
the `dev` flavour and needs `deps/env/dev.json`. See [docs/E2E_TESTING.md](docs/E2E_TESTING.md).

## Configuration

Keys of the build-time JSON file (read in `lib/core/constants/environment_constants.dart`; a key
the build did not get is an empty string):

| Key | What it is |
|---|---|
| `env` | `dev` or `prod`: the environment the file belongs to. It selects the key under which the app stores the backend addresses it downloads. |
| `website_url` | Website address. Its host is also the host of the referral App Link claimed in `AndroidManifest.xml` (manifest placeholder `websiteHost`, set in `android/app/build.gradle.kts`). |
| `terms_and_conditions_url`, `privacy_policy_url`, `bandwidth_policy_url`, `vpn_privacy_policy_url` | Legal pages |
| `api_touch_endpoint` | Base URL of the backend's touch endpoint |
| `api_endpoints` | Base URLs of the API, separated by commas, in the order they are tried |
| `connectivity_config_url` | Address of the encrypted remote file with newer backend addresses |
| `encryption_password`, `encryption_salt`, `encryption_iv` | Parameters for decrypting that file |
| `adapty_api_key`, `adapty_placements_ids` | Adapty SDK key and paywall placement ids, separated by spaces |
| `appsflyer_dev_key` | AppsFlyer developer key |
| `appsflyer_one_link_id` | AppsFlyer OneLink template id. Also the path prefix of the invite link claimed in `AndroidManifest.xml`: `android/app/build.gradle.kts` reads it from the same build-time values and sets the manifest placeholder `appsflyerOneLinkId`. |
| `appsflyer_one_link_domain` | Branded domain of the OneLink template (host only), the domain of the invite links. Also the host of the invite App Link claimed in `AndroidManifest.xml` (manifest placeholder `appsflyerOneLinkDomain`). |
| `appsflyer_app_id` | App id passed to AppsFlyer on iOS only |
| `firebase_api_key`, `firebase_app_id`, `firebase_messaging_sender_id`, `firebase_project_id`, `firebase_storage_bucket`, `firebase_client_id` | The Firebase project, as `FirebaseOptions` fields (`lib/firebase_options.dart`). `firebase_client_id` is the OAuth client id used for Google sign-in. The values must belong to the same project as `android/app/google-services.json`. |

The code holds no backend address. A build that did not get `api_endpoints` starts, logs the
missing value and fails every API request at the point where it would be sent
(`endpoint_fallback_interceptor.dart`). The key names are shared with the iOS app.

## Built on

Versions are the ones resolved in `go.mod`, `pubspec.lock` and the Gradle files.

| Component | What it does here | Upstream | Licence |
|---|---|---|---|
| Xray-core 1.260206.0 | Proxy core: inbounds, outbounds, routing | [XTLS/Xray-core](https://github.com/XTLS/Xray-core) | MPL-2.0 |
| tun2socks 2.6.1 (commit `9c2ce39`) | Forwards the TUN device to the SOCKS inbound | [xjasonlyu/tun2socks](https://github.com/xjasonlyu/tun2socks) | MIT |
| gVisor | Userspace network stack inside tun2socks | [google/gvisor](https://github.com/google/gvisor) | Apache-2.0 |
| gomobile | Binds the Go library into an Android `.aar` | [golang/mobile](https://github.com/golang/mobile) | BSD-3-Clause |
| Wintun 0.14 (`wintun.dll`, in the Xray-core release for Windows) | The network adapter of the Windows tunnel | [wintun.net](https://www.wintun.net) | Prebuilt binaries licence of WireGuard LLC: redistributable unmodified with software that uses it through its API (`LICENSE-wintun.txt`) |
| geoip.dat | IP ranges by country for routing rules | [v2fly/geoip](https://github.com/v2fly/geoip) | CC BY-SA 4.0 |
| geosite.dat | Domain lists for routing rules | [v2fly/domain-list-community](https://github.com/v2fly/domain-list-community) | MIT |
| Flutter, Dart | UI toolkit and language | [flutter/flutter](https://github.com/flutter/flutter) | BSD-3-Clause |
| flutter_bloc | State management | [felangel/bloc](https://github.com/felangel/bloc) | MIT |
| freezed | Immutable unions for events, states, models | [rrousselGit/freezed](https://github.com/rrousselGit/freezed) | MIT |
| dartz | `Either` for error handling | [spebbe/dartz](https://github.com/spebbe/dartz) | MIT |
| injectable, get_it | Dependency injection | [Milad-Akarie/injectable](https://github.com/Milad-Akarie/injectable), [fluttercommunity/get_it](https://github.com/fluttercommunity/get_it) | MIT |
| dio | HTTP client | [cfug/dio](https://github.com/cfug/dio) | MIT |
| go_router | Navigation | [flutter/packages](https://github.com/flutter/packages/tree/main/packages/go_router) | BSD-3-Clause |
| encrypt, pointycastle | AES-CBC and PBKDF2 for the remote host list | [leocavalcante/encrypt](https://github.com/leocavalcante/encrypt), [bcgit/pc-dart](https://github.com/bcgit/pc-dart) | BSD-3-Clause, MIT |
| flutter_secure_storage | Storage of the session tokens | [juliansteenbakker/flutter_secure_storage](https://github.com/juliansteenbakker/flutter_secure_storage) | BSD-3-Clause |
| AndroidX Security Crypto | `EncryptedSharedPreferences` for the last tunnel configuration | [androidx.security](https://developer.android.com/jetpack/androidx/releases/security) | Apache-2.0 |
| talker | Logging, HTTP log interceptor | [Frezyx/talker](https://github.com/Frezyx/talker) | MIT |
| app_links | Deep link handling | [llfbandit/app_links](https://github.com/llfbandit/app_links) | Apache-2.0 |
| FlutterFire: firebase_core, firebase_auth, firebase_crashlytics, firebase_messaging, firebase_analytics | Flutter plugins for Firebase | [firebase/flutterfire](https://github.com/firebase/flutterfire) | BSD-3-Clause (plugins); the Firebase Android SDKs: see upstream |
| google_sign_in | Google sign-in | [flutter/packages](https://github.com/flutter/packages/tree/main/packages/google_sign_in) | BSD-3-Clause (plugin); Google Play services: see upstream |
| adapty_flutter | Paywalls and purchases | [adaptyteam/AdaptySDK-Flutter](https://github.com/adaptyteam/AdaptySDK-Flutter) | MIT (plugin); the service has its own terms |
| appsflyer_sdk | Attribution and OneLink | [AppsFlyerSDK/appsflyer-flutter-plugin](https://github.com/AppsFlyerSDK/appsflyer-flutter-plugin) | MIT (plugin); the native SDK: see upstream |
| Google Play Billing 8.0.0 | Purchases | [Play Billing Library](https://developer.android.com/google/play/billing) | see upstream |
| in_app_review | Review prompt | [britannio/in_app_review](https://github.com/britannio/in_app_review) | MIT |

The full list of Dart packages is in `pubspec.yaml`; the Go modules are in
`android/xray/libxray-src/go.mod`.

## Privacy and security facts

Third-party services the code talks to:

| Service | What it is used for | Notes from the code |
|---|---|---|
| Firebase Authentication, Google Sign-In | Google sign-in | `lib/features/auth` |
| Firebase Crashlytics | Crash and error reports | `logger_service.dart`, `exception_to_failure_converter.dart` |
| Firebase Cloud Messaging | Push notifications | `lib/core/services/fcm` |
| Firebase Analytics | Linked (`firebase_analytics` in `pubspec.yaml`, `firebase-analytics` in `android/app/build.gradle.kts`); the Dart code does not call it | The manifest switches off advertising id collection, Android id collection and ad personalisation signals (`google_analytics_adid_collection_enabled`, `google_analytics_ssaid_collection_enabled`, `google_analytics_default_allow_ad_personalization_signals` = `false`) |
| AppsFlyer | Install attribution, referral links, deep links, three referral events | Started with `disableAdvertisingIdentifier: true` |
| Adapty | Paywalls, purchases, subscription state | Activated with IP address collection and advertising id collection disabled. The install source (`google_play` or `apk_direct`) is used for segmentation |
| Google Play Billing | Purchases | `com.android.billingclient:billing` |
| Google Play In-App Review | Review prompt | `in_app_review` |
| GitHub releases | Geo databases, tunnel library | Build time only (`deps/fetch.sh`); the app does not download them |

The manifest removes the `AD_ID` and `ACCESS_ADSERVICES_AD_ID` permissions. There is no
advertising SDK in the app.

What goes to the backend:

- Account, server list, tunnel configuration, routing rules, push token, referral, and a report
  of a failed connection attempt with the platform, a description and the configuration id
  (`lib/core/services/vpn/reporting`).
- A touch request (`client/connection/touch`, signed in only) from which the backend returns the
  country of the device's address, for the network setting. No other service is asked for the
  country; while it is unknown the setting cannot be turned on
  (`lib/core/services/location/touch_service_impl.dart`).
- Every authenticated request carries `X-Duality-Client-Version` and
  `X-Duality-Client-Fingerprint`; the fingerprint is base64 of the `id` and `model` fields of
  `device_info_plus` (`client_info_impl.dart`, `auth_interceptor.dart`).

What is stored on the device:

- Session tokens in `flutter_secure_storage` (`auth_local_datasource_impl.dart`).
- The last tunnel configuration in `EncryptedSharedPreferences`, for the Quick Settings tile. If
  the encrypted store cannot be created the code falls back to plain `SharedPreferences`
  (`DualityConfigStore.kt`).
- The running Xray configuration as `xray_config.json` in the app's private directory
  (`DualityVpnService.kt`).

Kill switch and IPv6:

- The app cannot block traffic while the tunnel is down by itself. Android does it when the user
  turns on Always-on VPN and "Block connections without VPN" for the app in the system VPN
  settings; the service supports Always-on (the manifest does not opt out). With both on, nothing
  leaves the phone outside the VPN, also when the tunnel process dies, until the user turns the
  setting off. Without a stored configuration (after logout, or before the first connection) the
  service cannot connect on its own, so with blocking on there is no connection until the user
  connects in the app.
- IPv6 is blocked, not tunnelled: the TUN interface has no IPv6 address, route or DNS server, so
  Android installs an unreachable IPv6 default route on the VPN network
  (`VpnService.Builder.allowFamily`). An IPv6 connection fails at once ("No route to host") and
  apps use IPv4. IPv6 does not leave next to the tunnel.
- No `allowBypass()`: an app cannot bind itself to the underlying network to avoid the VPN. Only
  the app itself is excluded from the VPN (`addDisallowedApplication`, so the tunnel does not loop
  into itself).

What is not implemented:
- The DNS server of the TUN interface is `8.8.8.8` unless the configuration names another
  (`VpnInterfaceManager.kt`).
- No traffic sniffing, so routing rules by domain are not reliable (see
  [How it works](#how-it-works)).
- `BillingLaunchGuard.kt`, which turns a crash of Play Billing on a broken Play Store into a
  cancelled purchase, works from Android 10 (API 29); older versions are not covered.

## Documentation

| File | Contents |
|---|---|
| [docs/CODESTYLE.md](docs/CODESTYLE.md) | Architecture, patterns, naming, code generation |
| [docs/ANDROID_RELEASE.md](docs/ANDROID_RELEASE.md) | Release to Google Play: workflows, secrets, local release |
| [docs/WINDOWS_RELEASE.md](docs/WINDOWS_RELEASE.md) | Windows release to the CDN: workflow, secrets, tag, rollback |
| [docs/E2E_TESTING.md](docs/E2E_TESTING.md) | End-to-end tests: flavours, env files, test data |
| [docs/E2E_COVERAGE.md](docs/E2E_COVERAGE.md) | Coverage matrix of the end-to-end flows |
| [docs/NETWORK_SWITCH_TESTING.md](docs/NETWORK_SWITCH_TESTING.md) | Testing the Wi-Fi to cellular reconnect on a real device |
| [android/xray/libxray-src/README.md](android/xray/libxray-src/README.md) | The Go tunnel library: exported functions, known issues |

## Licence

[GPL-3.0](LICENSE).

The licence covers the code. The Duality VPN name, logo and artwork are not licensed under it;
the illustrations are licensed from a third party and are not in this repository.

The app links proprietary SDKs (Firebase, Google Play services and Billing, AppsFlyer, Adapty),
which are under their own terms. [LICENSE.EXCEPTIONS](LICENSE.EXCEPTIONS) holds the additional
permissions under section 7 of the GPL: linking with those SDKs, and distribution through an
application store.

Open Sans in `assets/fonts/` is under the SIL Open Font License 1.1 ([assets/fonts/OFL.txt](assets/fonts/OFL.txt));
`assets/fonts/DualityIcons.ttf` is the app's own icon font ([assets/fonts/README.md](assets/fonts/README.md)).
