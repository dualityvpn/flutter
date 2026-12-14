# Dart / Flutter — Code Style (Duality VPN)

> The conventions this repository already follows — match them.

## Lint & format

- `analysis_options.yaml` extends **flutter_lints**, plus enforced: `prefer_const_declarations`,
  `prefer_const_constructors`, `prefer_const_constructors_in_immutables`,
  `always_use_package_imports`. Formatter: `trailing_commas: preserve`.
- **Always use package imports** (`package:...`), not relative.

## Architecture — feature-first Clean Architecture

```
lib/
  core/        di, navigation (go_router), services, ui (theme/colors/text), constants,
               enums, extensions, interceptors, exceptions, errors, usecases (base)
  features/<feature>/
    data/        datasources/{remote,local} (interface + impl), models/ (*_model.dart + .g.dart),
                 repositories/ (*_repository_impl.dart)
    domain/      entities/ (*_entity.dart, Equatable), repositories/ (abstract), usecases/ (*_usecase.dart)
    presentation/ bloc/ (*_bloc/_event/_state.dart, freezed), pages/ (*_page.dart, *_injector.dart),
                 widgets/, mixins/
  l10n/        *.arb; generated S class (Flutter Intl)
```

## Patterns (the stack is fixed — use it, don't swap)

- **State management: flutter_bloc + freezed.** Events/States are immutable freezed unions
  (`ProfileEvent.load()`, sealed `ProfileState`). Handlers via `on<Event>(_handler)`.
- **Error handling: dartz `Either<Failure, T>`.** Repos return `Future<Either<Failure, T>>`;
  `Failure extends Equatable implements Exception` with `getMessage(BuildContext)` for localized
  messages; interceptors convert exceptions to Failures.
- **DI: injectable + get_it.** `@injectable`/`@lazySingleton`/`@singleton`, `@module` provider
  class; `configureDependencies(Environment.dev/prod)` in `main.dart`.
- **Networking: dio** via `DioProvider`/`AuthDioProvider`; interceptor chain (Talker logging,
  `EndpointFallbackInterceptor`, `AuthInterceptor`); routes in `core/constants/api_routes.dart`.
- **Navigation: go_router** in `core/navigation/app_router.dart`; `*_injector.dart` wraps pages
  with their BLoC providers before navigation.

## Config & secrets

- Build-time via `String.fromEnvironment()` (`env`, `api_endpoints`, `adapty_api_key`,
  encryption creds, `firebase_*`) in `core/constants/environment_constants.dart`. Backend
  addresses, keys and ids of the project are read from there and never written as literals;
  the key names are shared with the iOS app (`deps/env/example.json`).
- **No `.env` committed**; secrets passed at build time by CI. The `--dart-define-from-file`
  inputs `deps/env/dev.json` / `deps/env/prod.json` are gitignored; `deps/env/example.json` lists the keys.

## Naming

- Files **snake_case** (`profile_bloc.dart`, `profile_repository_impl.dart`, `*_mixin.dart`).
- Classes PascalCase (`ProfileBloc`, `ProfileEntity`, `ProfileModel`); abstract interfaces
  `abstract interface class ProfileRepository`; private freezed ctors `_ProfileLoadEvent`.
- Generated files `*.g.dart` / `*.freezed.dart` — never hand-edit.

## Codegen & tests

- Heavy codegen: `flutter pub run build_runner build --delete-conflicting-outputs`,
  `intl_utils:generate`. Run before build; don't commit stale generated output.
- Tests: `test/` (unit — HTTP interceptors, connectivity), `integration_test/`
  (E2E with screenshots; driver `integration_test/driver.dart`). Localized user strings via `S.current.key`.
- CI: `main.yml` (analyze + test on every push and pull request), `android-release.yml`
  (manual release, see `docs/ANDROID_RELEASE.md`), `deploy-google-play.yml` (build+sign+upload of the
  APK to the CDN: started by hand or by an `android-v*` tag, never by a merge), `build-windows.yml`
  (the Windows build, started by hand only; README, "Windows"), `deploy-windows.yml` (the Windows
  zip to the CDN: a `windows-v*` tag or by hand on the default branch; docs/WINDOWS_RELEASE.md).
  A tag `v[0-9]*` starts both deploy workflows and makes a GitHub Release with both files.
- Platform code: a service whose implementation differs by platform is an interface with one
  implementation per platform, picked in one DI module (`TunnelPlatformModule` for the tunnel);
  features do not branch on `Platform.isWindows`.
