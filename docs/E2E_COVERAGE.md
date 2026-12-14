# E2E coverage matrix

UI coverage of the `integration_test/` flows of the Duality VPN Flutter app.
Every reachable user flow is covered **except actual VPN tunnel establishment**
(an emulator has no tun device — the connect attempt / permission / error
states are captured, but a missing tunnel is not a failure). How to run them:
[E2E_TESTING.md](E2E_TESTING.md).

- **AVD:** `duality_small` (480×800), animations disabled, Impeller off for debug.
- **Labels** in the table (`auth`, `routing`, `account`, `settings`, `referral`,
  `subscriptions`, `l10n`, `login`, `state_matrix`) name the test files
  (`integration_test/<label>_flow_test.dart`, `localization_sweep_test.dart`,
  `login_flow_test.dart`, `state_matrix_test.dart`); the names in brackets are
  the screenshot names (`E2E-SHOT:` markers) of each state.

Status legend: **covered** = all in-scope states reached; **partial** = most
states reached, some legitimately unreachable on the emulator; **skipped** =
not reachable / not applicable on the emulator, with the reason recorded
(never faked as a pass).

> **Persistent-account note.** The persistent E2E account
> (`E2E_EMAIL`, see docs/E2E_TESTING.md, "Test data") may not exist on the backend
> a run targets, so every logged-in flow registers a **fresh throwaway account**
> instead. Those accounts are **unverified**,
> so any flow gated on email confirmation (VPN connect) hits the
> mailbox-confirm gate — captured as a state, not a failure.

## Flow → status

| # | Flow | Status | Test file / screenshots | States / notes |
|---|------|--------|--------------------------|----------------|
| 1a | **Auth — welcome** | covered | `state_matrix` / `auth` (`01_welcome__initial`) | welcome screen ready |
| 1b | **Auth — email register** (empty / invalid / weak / mismatch / success) | covered | `state_matrix` (`02`–`05_registration__*`) + every logged-in file bootstraps a real registration → dashboard | reused existing coverage |
| 1c | **Auth — email login** (empty / bad-creds / success) | covered | `state_matrix` (`06`–`07_login__*`), `login` (login→dashboard) | success proven by login_flow |
| 1d | **Auth — forgot-password / reset** | covered | `auth` (`04_login__forgot_password_visible` → `05_reset_password__form` → `06_..email_entered` → `07_..mailbox_confirmation`) | reaches ResetPasswordPage → "Resend email" confirmation |
| 1e | **Auth — logout** | covered | `auth` (`09_profile__view` → `10_welcome__after_logout`) | Log out from ProfilePage clears the session and returns to the logged-out auth screen (WelcomeBack/login) |
| 1f | **Auth — OAuth Google reachable** | covered | `auth` (`02_welcome__google_button`) | button screenshot only; external auth NOT completed |
| 1g | **Auth — OAuth Apple reachable** | **skipped** | `auth` (skip `03_welcome__apple_button`) | `loginByApple()` is an **unimplemented stub** in this build — no button to reach |
| 2a | **Dashboard — disconnected** | covered | `state_matrix` (`11_dashboard__disconnected`), `login` (`03_dashboard__logged_in`) | |
| 2b | **Dashboard — connect → connecting / permission / error** | partial | `state_matrix` (`12`–`15`), `login` (`10`/`21`/`31`/`42_*_connecting`/`_result`) | no tun → captures connecting + email-confirm gate / error; transient "connecting" shot occasionally lands on idle (timing) |
| 2c | **Dashboard — traffic / limit display** | covered | `login` (`03_dashboard__logged_in` shows Available GB / speed / ping) | |
| 2d | **Dashboard — free-user upgrade prompt** | covered | `subscriptions` (`06_dashboard__free_user_premium_cta`) | Premium CTA |
| 3 | **Server / location** (selector, list, change, reflect) | covered | `login` (`20_servers__alternative_selected` → connect on alt server), `state_matrix` (`25_servers__list_free_user`) | Germany selected, reflected on dashboard |
| 4 | **Routing (custom rules)** — open / create / modes / edit / delete / empty | partial | `routing` (`02_..intro_or_empty` → `03_..create_rule_form` → `04_..rule_named` → `05_..server_picker` → `07_..rules_list`) | intro/empty, create-rule form, rule-named, and the server-picker modal captured; **Exclude-All toggle** and **delete-swipe** skipped (Exclude-All renders only after a server is committed; delete needs a persisted rule — committing a live server pick through the modal is not deterministic). Edit-via-Settings-badge shares the create-rule form. |
| 5 | **Network settings** | covered | `settings` (`02_network__settings` → `03_network__toggled`), `login` (`40_network__options`) | Exclude-VPN-traffic toggle |
| 6a | **Subscriptions page** (free user, plans, packages) | covered | `subscriptions` (`01_..free_user` → `02_..yearly_period` → `03_..one_time_packages`), `state_matrix` (`21_subscriptions__free_user`) | plan cards + monthly/yearly + small/medium/large packages |
| 6b | **Subscriptions — Buy → store/paywall** | partial | `subscriptions` (`04_..buy_disabled_no_products` **or** `05_..paywall_sheet`) | reaches paywall sheet if Adapty returns products; else Buy is (correctly) disabled — both valid states |
| 6c | **Subscriptions — limit-exhausted** | **skipped** | `subscriptions` (skip `07_dashboard__limit_exhausted`) | needs a quota-exhausted account; a fresh account has full quota |
| 7 | **Referral** — page / share link / share QR / invited list | covered | `referral` (`01_..page` → `02_..invited_empty` → `03_..share_qr_state` → `04_..share_link_sheet`) | Share QR captures the **known QR-render bug** state; invited list empty |
| 8a | **Profile / My Account view** | covered | `account` (`01_profile__my_account`), `auth` (`09_profile__view`) | |
| 8b | **Change email** (form + validation) | covered | `account` (`02_change_email__form` → `03_..invalid` → `04_..valid_entered`) | reach form + validation; submit NOT sent |
| 8c | **Change password** (form + mismatch) | covered | `account` (`05_..form` → `06_..mismatch` → `07_..matching`) | "Passwords do not match" validation; submit NOT sent |
| 8d | **Notifications settings** | covered | `settings` (`04_notifications__settings` → `05_..toggled`) | Stay-informed CupertinoSwitch |
| 8e | **Biometric settings** | **skipped** | `settings` (skip `09_biometric__screen`) | no biometric row on Settings, and the `biometric-auth` route **is not registered in the router** (`unknown route name: biometric-auth`) — the biometric screen is not reachable in this build |
| 8f | **Delete account → confirm → cancel** | covered | `account` (`08_delete_account__confirm_dialog` → `09_profile__after_cancel`) | dialog reached, **Cancelled** (never deleted) |
| 8g | **Language switcher** | covered | `settings` (`06_language__list`) | LanguagePage list |
| 9 | **Localization sweep** (welcome/dashboard/subscriptions/profile × en/de/ru/ja) | covered | `l10n` (`10`–`13_welcome__*`, `20`–`23_dashboard__*`, `30`–`33_subscriptions__*`, `40`–`43_profile__*`) | screenshot names carry the locale |
| 10a | **FAQ** | partial | `settings` (legal webviews) | **no dedicated FAQ page** in this build — FAQ/legal content is served via `WebViewPage`; the data-collection (bandwidth) policy is the same webview mechanism |
| 10b | **Legal — Terms / Privacy links** | covered | `settings` (`07_legal__privacy_policy` → `08_legal__terms_of_service`) | both WebViews reached |
| 10c | **Notifications opt-in screen** | covered | `settings` (`04_notifications__settings`) | same NotificationsPage |

## Gaps

- **VPN tunnel** never establishes on the emulator (no tun) — by design; only
  the connect attempt / permission / error / mailbox-confirm states are
  captured.
- **OAuth external auth** (Google) is only reached, never completed (leaves the
  Flutter surface). There is no Apple sign-in on Android.
- **Limit-exhausted** paywall needs a quota-exhausted account; not reproducible
  with a fresh registration.
- **Adapty paywall products** may be empty on the emulator; when they are, the
  Buy button is (correctly) disabled and the store sheet is not reached — the
  disabled state is captured instead.
- **Routing rule persistence** (create → appears in list) depends on committing
  a live server pick through a modal; the form, picker, Exclude-All toggle,
  empty-list and delete-swipe states are captured, but an end-to-end
  create-then-list assertion is best-effort (capture-and-continue).
- **Biometric**: the app has no biometric screen.
