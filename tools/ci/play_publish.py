"""Échanges avec la Google Play Console (API Android Publisher v3) pour la CI.

Le compte de service est lu dans la variable PLAY_SERVICE_ACCOUNT_JSON (contenu du fichier JSON).

  python3 tools/ci/play_publish.py next-version-code --package com.x.y --min 3
      Affiche le prochain code de version : le plus grand déjà envoyé sur Play + 1
      (ou --min s'il est plus grand, pour suivre une hausse faite à la main dans le preset).

  python3 tools/ci/play_publish.py upload --package com.x.y --aab app.aab --track internal \
      [--status completed|draft] [--notes "texte"] [--notes-lang fr-CA]
      Envoie l'AAB et le publie sur la piste demandée. La production est refusée :
      elle se fait à la main dans la Play Console.

Dépendances : pip install google-api-python-client google-auth
"""

import argparse
import json
import os
import sys

from google.oauth2 import service_account
from googleapiclient.discovery import build
from googleapiclient.http import MediaFileUpload

SCOPES = ["https://www.googleapis.com/auth/androidpublisher"]
ALLOWED_TRACKS = ("internal", "alpha", "beta")


def _service():
    raw = os.environ.get("PLAY_SERVICE_ACCOUNT_JSON", "")
    if not raw.strip():
        sys.exit("PLAY_SERVICE_ACCOUNT_JSON est vide : ajoute le secret du compte de service.")
    credentials = service_account.Credentials.from_service_account_info(json.loads(raw), scopes=SCOPES)
    return build("androidpublisher", "v3", credentials=credentials, cache_discovery=False)


def highest_version_code(tracks: list[dict]) -> int:
    codes = [
        int(code)
        for track in tracks
        for release in track.get("releases", [])
        for code in release.get("versionCodes", [])
    ]
    return max(codes, default=0)


def next_version_code(args: argparse.Namespace) -> None:
    edits = _service().edits()
    edit_id = edits.insert(packageName=args.package, body={}).execute()["id"]
    try:
        tracks = edits.tracks().list(packageName=args.package, editId=edit_id).execute().get("tracks", [])
        bundles = edits.bundles().list(packageName=args.package, editId=edit_id).execute().get("bundles", [])
    finally:
        edits.delete(packageName=args.package, editId=edit_id).execute()
    highest = max(highest_version_code(tracks), max((int(b["versionCode"]) for b in bundles), default=0))
    print(max(highest + 1, args.min))


def upload(args: argparse.Namespace) -> None:
    if args.track not in ALLOWED_TRACKS:
        sys.exit(f"Piste refusée : {args.track}. Pistes permises : {', '.join(ALLOWED_TRACKS)}.")
    edits = _service().edits()
    edit_id = edits.insert(packageName=args.package, body={}).execute()["id"]
    media = MediaFileUpload(args.aab, mimetype="application/octet-stream", resumable=True)
    bundle = edits.bundles().upload(packageName=args.package, editId=edit_id, media_body=media).execute()
    version_code = str(bundle["versionCode"])
    print(f"AAB envoyé : code de version {version_code}")

    release: dict = {"versionCodes": [version_code], "status": args.status}
    if args.notes:
        release["releaseNotes"] = [{"language": args.notes_lang, "text": args.notes[:500]}]
    edits.tracks().update(
        packageName=args.package,
        editId=edit_id,
        track=args.track,
        body={"track": args.track, "releases": [release]},
    ).execute()
    edits.commit(packageName=args.package, editId=edit_id).execute()
    print(f"Version {version_code} publiée sur la piste « {args.track} » (statut {args.status}).")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)

    p = sub.add_parser("next-version-code")
    p.add_argument("--package", required=True)
    p.add_argument("--min", type=int, default=1)
    p.set_defaults(func=next_version_code)

    p = sub.add_parser("upload")
    p.add_argument("--package", required=True)
    p.add_argument("--aab", required=True)
    p.add_argument("--track", default="internal")
    p.add_argument("--status", default="completed", choices=("completed", "draft"))
    p.add_argument("--notes", default="")
    p.add_argument("--notes-lang", default="fr-CA")
    p.set_defaults(func=upload)

    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
