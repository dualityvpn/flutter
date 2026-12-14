#!/usr/bin/env python3
"""Print the application id the app is published under, from android/identity.properties.

    python3 scripts/application_id.py

The file is not in the repository: scripts/fetch.sh puts it in place from the private assets
(README, "What a build downloads"). The scripts that talk to Google Play or to a device import
application_id() from here. Fails when the file is missing: the stand-in
android/identity.example.properties names no published app.
"""
from pathlib import Path

IDENTITY_FILE = Path(__file__).resolve().parents[1] / "android" / "identity.properties"
KEY = "applicationId"


def application_id() -> str:
    if not IDENTITY_FILE.is_file():
        raise SystemExit(
            f"error: {IDENTITY_FILE} is missing; run `make fetch-real` (README, \"What a build downloads\")"
        )
    for line in IDENTITY_FILE.read_text("utf-8").splitlines():
        key, separator, value = line.partition("=")
        if separator and key.strip() == KEY:
            return value.strip()
    raise SystemExit(f"error: {IDENTITY_FILE} has no {KEY}")


if __name__ == "__main__":
    print(application_id())
