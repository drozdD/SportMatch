"""Upload seed/venues.json to Firestore (Admin SDK bypasses the client-write rules).

Setup (once): pip install firebase-admin
  Firebase console -> Project settings -> Service accounts -> Generate new private key,
  save it as tools/service-account.json (gitignored) or set GOOGLE_APPLICATION_CREDENTIALS.
Run: python tools/seed_venues.py
The doc id is a slug of the name, so re-running updates venues instead of duplicating them.
shortcut: never deletes; remove a venue by hand in the console.
"""
import json
import os
import re
import sys
import unicodedata
from pathlib import Path

import firebase_admin
from firebase_admin import credentials, firestore

ROOT = Path(__file__).resolve().parent.parent
TYPES = {"indoor", "outdoor", "flexible"}


def slug(name: str) -> str:
    base = name.replace("ł", "l").replace("Ł", "L")
    ascii_name = unicodedata.normalize("NFKD", base).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", ascii_name.lower()).strip("-")


def validate(v: dict) -> None:
    for key in ("name", "type", "address", "location"):
        if key not in v:
            raise ValueError(f"missing '{key}'")
    if v["type"] not in TYPES:
        raise ValueError(f"type must be one of {sorted(TYPES)}")
    lat, lng = v["location"]["latitude"], v["location"]["longitude"]
    if not (49.9 <= lat <= 50.2 and 19.7 <= lng <= 20.3):
        raise ValueError(f"coordinates {lat},{lng} are outside Kraków")


def main() -> None:
    key = ROOT / "tools" / "service-account.json"
    if key.exists():
        cred = credentials.Certificate(str(key))
    elif os.environ.get("GOOGLE_APPLICATION_CREDENTIALS"):
        cred = credentials.ApplicationDefault()
    else:
        sys.exit("Missing credentials: put tools/service-account.json or set GOOGLE_APPLICATION_CREDENTIALS")
    firebase_admin.initialize_app(cred)
    db = firestore.client()

    venues = json.loads((ROOT / "seed" / "venues.json").read_text(encoding="utf-8"))
    for v in venues:
        try:
            validate(v)
        except (ValueError, KeyError) as e:
            sys.exit(f"{v.get('name', '?')}: {e}")
        v.setdefault("city", "Kraków")
        v.setdefault("photos", [])
    ids = [slug(v["name"]) for v in venues]
    if len(set(ids)) != len(ids):
        sys.exit("Two venue names produce the same id")
    for doc_id, v in zip(ids, venues):
        db.collection("venues").document(doc_id).set(v)
        print("ok", doc_id)


if __name__ == "__main__":
    main()
