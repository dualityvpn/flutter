#!/usr/bin/env python3
"""
Self-contained Google Play publishing helper for CI.

This is a minimal, dependency-light vendored port of the Duality "Services"
toolkit scripts (scripts/play_upload_aab.py, scripts/play_read_versioncodes.py).
It exists here so the GitHub Actions workflows of this repository does not need to
clone the (non-standalone) Services repo. The Play Publisher API flow and the
safety model are kept faithful to the toolkit:

  - Default track is 'internal'. Production is NEVER a silent default.
  - Targeting 'production' is refused unless --allow-production is passed.
  - versionCode monotonicity is Play's rule; use `read` to pick max+1.
  - `read` inserts an ephemeral edit and ABANDONS it (pure read, no mutation).

Subcommands:

  read
      Print the current versionCodes across all tracks and the overall max.
      Pure read: inserts an edit, lists tracks, abandons the edit. Also writes
      MAX=<n> / NEXT=<n+1> to $GITHUB_OUTPUT when running under Actions.

  upload --aab <path> [--track internal] [--rollout F] [--allow-production]
      edits.insert -> bundles.upload -> tracks.update -> commit.
      Uploads a NEW app bundle and assigns its versionCode to a track.

  promote --version-code <n> --track production --allow-production
          [--rollout F] [--from-track internal]
      Promote an ALREADY-UPLOADED versionCode to another track WITHOUT
      re-uploading a bundle. edits.insert -> tracks.update -> commit.
      Used by the gated production-promotion job: it never builds and never
      uploads a bundle, it only assigns an existing (already-tested) build to
      the production track, typically with a staged rollout.

Credentials: a service-account JSON. Path is taken from --credentials or the
GOOGLEPLAY_CREDENTIALS_PATH env var (matching the Services toolkit).
Package name defaults to the application id of android/identity.properties
(put in place by deps/fetch.sh; override via GOOGLEPLAY_PACKAGE_NAME or --package).
"""
import argparse
import os
import sys
from pathlib import Path

from google.oauth2 import service_account
from google_auth_httplib2 import AuthorizedHttp
from googleapiclient.discovery import build
from googleapiclient.http import MediaFileUpload, build_http

SCOPES = ["https://www.googleapis.com/auth/androidpublisher"]
TRACKS = ("internal", "alpha", "beta", "production")
# Google answers the last upload request only after it has processed the bundle,
# which takes longer than httplib2's default 60 s for a large AAB.
HTTP_TIMEOUT_SECONDS = 600


def _service(credentials_path: Path):
    if not credentials_path.exists():
        raise FileNotFoundError(f"Credentials file not found: {credentials_path}")
    creds = service_account.Credentials.from_service_account_file(
        str(credentials_path), scopes=SCOPES
    )
    # build_http keeps 308 (the resumable upload's "continue") from being treated as a redirect.
    http = build_http()
    http.timeout = HTTP_TIMEOUT_SECONDS
    http = AuthorizedHttp(creds, http=http)
    return build("androidpublisher", "v3", http=http, cache_discovery=False)


def _github_output(pairs: dict) -> None:
    out = os.getenv("GITHUB_OUTPUT")
    if not out:
        return
    with open(out, "a", encoding="utf-8") as fh:
        for key, value in pairs.items():
            fh.write(f"{key}={value}\n")


def cmd_read(service, package: str) -> bool:
    print("=" * 60)
    print("READ GOOGLE PLAY TRACK VERSION CODES (read-only)")
    print("=" * 60)
    print(f"Package: {package}")

    edit = service.edits().insert(packageName=package, body={}).execute()
    edit_id = edit["id"]
    try:
        tracks_response = (
            service.edits()
            .tracks()
            .list(packageName=package, editId=edit_id)
            .execute()
        )
        tracks = tracks_response.get("tracks", [])

        tracks_by_name: dict = {}
        all_codes: list = []
        for track in tracks:
            name = track.get("track", "")
            codes: list = []
            for release in track.get("releases", []):
                for vc in release.get("versionCodes", []) or []:
                    try:
                        codes.append(int(vc))
                    except (TypeError, ValueError):
                        continue
            tracks_by_name[name] = sorted(set(codes))
            all_codes.extend(codes)

        max_code = max(all_codes) if all_codes else None

        print("\nPer-track versionCodes:")
        for name in TRACKS:
            codes = tracks_by_name.get(name)
            if codes is None:
                print(f"  {name:<12} (track not present)")
            elif not codes:
                print(f"  {name:<12} (no releases)")
            else:
                print(f"  {name:<12} {codes}")

        print("\n" + "=" * 60)
        print(f"OVERALL MAX versionCode: {max_code}")
        if max_code is not None:
            print(f"Next build must use versionCode >= {max_code + 1}")
            _github_output({"MAX": max_code, "NEXT": max_code + 1})
        else:
            # No releases yet — let the caller decide a sane floor.
            _github_output({"MAX": 0, "NEXT": 1})
        print("=" * 60)
        return True
    finally:
        # Pure read: always abandon so nothing is committed.
        try:
            service.edits().delete(packageName=package, editId=edit_id).execute()
        except Exception as exc:  # noqa: BLE001
            print(f"WARNING: failed to abandon ephemeral edit {edit_id}: {exc}")


def _build_release(version_code: int, status: str, rollout, notes_lang, notes_text):
    release: dict = {"versionCodes": [version_code]}
    # Play takes a staged rollout fraction only below 1; a full rollout is a completed release.
    if rollout is not None and float(rollout) < 1:
        release["status"] = "inProgress"
        release["userFraction"] = float(rollout)
    elif rollout is not None:
        release["status"] = "completed"
    else:
        release["status"] = status
    if notes_lang and notes_text:
        release["releaseNotes"] = [{"language": notes_lang, "text": notes_text}]
    return release


def cmd_upload(service, package: str, args) -> bool:
    print("=" * 60)
    print("UPLOAD AAB TO GOOGLE PLAY")
    print("=" * 60)

    if args.track not in TRACKS:
        print(f"Invalid track '{args.track}'. Must be one of {TRACKS}.")
        return False
    if args.track == "production" and not args.allow_production:
        print("\nRefusing to target 'production' without --allow-production.")
        return False

    aab_path = Path(args.aab)
    if not aab_path.exists():
        print(f"\nAAB file not found: {aab_path}")
        return False

    print(f"Package:  {package}")
    print(f"AAB:      {aab_path}")
    print(f"Track:    {args.track}")
    if args.rollout is not None:
        print(f"Rollout:  {args.rollout}")

    if args.dry_run:
        print("\n*** DRY RUN — no upload, no commit, Google Play untouched ***")
        return True

    edit = service.edits().insert(packageName=package, body={}).execute()
    edit_id = edit["id"]
    try:
        media = MediaFileUpload(
            str(aab_path), mimetype="application/octet-stream", resumable=True
        )
        bundle = (
            service.edits()
            .bundles()
            .upload(packageName=package, editId=edit_id, media_body=media)
            .execute()
        )
        version_code = int(bundle.get("versionCode"))
        print(f"Uploaded bundle versionCode={version_code}")

        release = _build_release(
            version_code, args.status, args.rollout, args.notes_lang, args.notes_text
        )
        service.edits().tracks().update(
            packageName=package,
            editId=edit_id,
            track=args.track,
            body={"track": args.track, "releases": [release]},
        ).execute()

        service.edits().commit(packageName=package, editId=edit_id).execute()

        print("\n" + "=" * 60)
        print(f"DONE — versionCode {version_code} assigned to '{args.track}'")
        print("=" * 60)
        _github_output({"VERSION_CODE": version_code})
        return True
    except Exception as exc:  # noqa: BLE001
        try:
            service.edits().delete(packageName=package, editId=edit_id).execute()
        except Exception:  # noqa: BLE001
            pass
        print(f"\nUpload failed (edit abandoned): {exc}")
        return False


def cmd_promote(service, package: str, args) -> bool:
    print("=" * 60)
    print("PROMOTE EXISTING versionCode TO TRACK (no rebuild, no upload)")
    print("=" * 60)

    if args.track not in TRACKS:
        print(f"Invalid track '{args.track}'. Must be one of {TRACKS}.")
        return False
    if args.track == "production" and not args.allow_production:
        print("\nRefusing to promote to 'production' without --allow-production.")
        return False

    print(f"Package:      {package}")
    print(f"versionCode:  {args.version_code}")
    print(f"From track:   {args.from_track}")
    print(f"To track:     {args.track}")
    if args.rollout is not None:
        print(f"Rollout:      {args.rollout}")

    if args.dry_run:
        print("\n*** DRY RUN — no commit, Google Play untouched ***")
        return True

    edit = service.edits().insert(packageName=package, body={}).execute()
    edit_id = edit["id"]
    try:
        # Verify the versionCode actually exists on the source track before
        # promoting, so we never publish a code that was never tested.
        src = (
            service.edits()
            .tracks()
            .get(packageName=package, editId=edit_id, track=args.from_track)
            .execute()
        )
        available = []
        for release in src.get("releases", []):
            for vc in release.get("versionCodes", []) or []:
                available.append(int(vc))
        if args.version_code not in available:
            print(
                f"\nversionCode {args.version_code} is not present on the "
                f"'{args.from_track}' track (found {sorted(set(available))}). "
                "Refusing to promote an untested build."
            )
            service.edits().delete(packageName=package, editId=edit_id).execute()
            return False

        release = _build_release(
            args.version_code,
            args.status,
            args.rollout,
            args.notes_lang,
            args.notes_text,
        )
        service.edits().tracks().update(
            packageName=package,
            editId=edit_id,
            track=args.track,
            body={"track": args.track, "releases": [release]},
        ).execute()

        service.edits().commit(packageName=package, editId=edit_id).execute()

        print("\n" + "=" * 60)
        print(
            f"DONE — versionCode {args.version_code} promoted to "
            f"'{args.track}'"
            + (f" at {args.rollout*100:.0f}% rollout" if args.rollout else "")
        )
        print("=" * 60)
        return True
    except Exception as exc:  # noqa: BLE001
        try:
            service.edits().delete(packageName=package, editId=edit_id).execute()
        except Exception:  # noqa: BLE001
            pass
        print(f"\nPromotion failed (edit abandoned): {exc}")
        return False


def main() -> bool:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--credentials",
        default=os.getenv("GOOGLEPLAY_CREDENTIALS_PATH"),
        help="Path to service-account JSON (or set GOOGLEPLAY_CREDENTIALS_PATH)",
    )
    parser.add_argument(
        "--package",
        default=os.getenv("GOOGLEPLAY_PACKAGE_NAME"),
        help="Package name (default: the one of android/identity.properties)",
    )
    sub = parser.add_subparsers(dest="command", required=True)

    p_read = sub.add_parser("read", help="Read versionCodes across tracks")

    common_notes = argparse.ArgumentParser(add_help=False)
    common_notes.add_argument("--notes-lang", default=None)
    common_notes.add_argument("--notes-text", default=None)
    common_notes.add_argument(
        "--status",
        default="completed",
        choices=["completed", "draft", "halted", "inProgress"],
    )
    common_notes.add_argument("--rollout", type=float, default=None)
    common_notes.add_argument("--allow-production", action="store_true")
    common_notes.add_argument("--dry-run", action="store_true")

    p_up = sub.add_parser("upload", parents=[common_notes], help="Upload a new AAB")
    p_up.add_argument("--aab", required=True)
    p_up.add_argument(
        "--track", default="internal", choices=list(TRACKS)
    )

    p_pr = sub.add_parser(
        "promote", parents=[common_notes], help="Promote an existing versionCode"
    )
    p_pr.add_argument("--version-code", type=int, required=True)
    p_pr.add_argument("--track", default="production", choices=list(TRACKS))
    p_pr.add_argument("--from-track", default="internal", choices=list(TRACKS))

    args = parser.parse_args()
    if not args.package:
        sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
        from application_id import application_id  # android/identity.properties

        args.package = application_id()

    if not args.credentials:
        print(
            "No credentials provided. Pass --credentials or set "
            "GOOGLEPLAY_CREDENTIALS_PATH."
        )
        return False

    service = _service(Path(args.credentials))

    if args.command == "read":
        return cmd_read(service, args.package)
    if args.command == "upload":
        return cmd_upload(service, args.package, args)
    if args.command == "promote":
        return cmd_promote(service, args.package, args)
    return False


if __name__ == "__main__":
    sys.exit(0 if main() else 1)
