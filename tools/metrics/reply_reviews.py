"""Publie des réponses aux avis Google Play à partir d'un commentaire d'issue GitHub.

Le commentaire contient un bloc de code de langage `reponses-avis` avec une liste JSON :

    ```reponses-avis
    [{"id": "gp:AOqpTO...", "text": "Merci pour votre avis !"}]
    ```

Variables : PLAY_SERVICE_ACCOUNT_JSON (permission « Répondre aux avis »), COMMENT_BODY.

  python3 tools/metrics/reply_reviews.py --package com.frankybboy.templategame [--dry-run]

Affiche un résumé Markdown du résultat sur la sortie standard.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
from typing import Any

MAX_LENGTH = 350  # limite de Google Play pour une réponse
BLOCK = re.compile(r"```reponses-avis\s*\n(.*?)```", re.DOTALL)
PUBLISHER = "https://androidpublisher.googleapis.com/androidpublisher/v3"


def parse_replies(comment: str) -> list[dict[str, str]]:
    match = BLOCK.search(comment)
    if not match:
        raise ValueError("aucun bloc ```reponses-avis trouvé")
    items = json.loads(match.group(1))
    if not isinstance(items, list):
        raise ValueError("le bloc doit contenir une liste JSON")
    replies = []
    for item in items:
        review_id = str(item.get("id", "")).strip()
        text = str(item.get("text", "")).strip()
        if not review_id or not text:
            raise ValueError(f"élément incomplet : {item}")
        if len(text) > MAX_LENGTH:
            raise ValueError(f"réponse de {len(text)} caractères pour {review_id} (maximum {MAX_LENGTH})")
        replies.append({"id": review_id, "text": text})
    return replies


def publish(replies: list[dict[str, str]], package: str) -> list[tuple[str, str]]:
    from google.auth.transport.requests import AuthorizedSession
    from google.oauth2 import service_account

    raw = os.environ.get("PLAY_SERVICE_ACCOUNT_JSON", "").strip()
    if not raw:
        sys.exit("PLAY_SERVICE_ACCOUNT_JSON est vide.")
    credentials = service_account.Credentials.from_service_account_info(
        json.loads(raw), scopes=["https://www.googleapis.com/auth/androidpublisher"]
    )
    session = AuthorizedSession(credentials)
    results: list[tuple[str, str]] = []
    for reply in replies:
        url = f"{PUBLISHER}/applications/{package}/reviews/{reply['id']}:reply"
        response = session.post(url, json={"replyText": reply["text"]})
        if response.status_code < 400:
            results.append((reply["id"], "publiée"))
        else:
            message: Any = response.text[:200]
            try:
                message = response.json().get("error", {}).get("message", message)
            except ValueError:
                pass
            results.append((reply["id"], f"échec HTTP {response.status_code} : {message}"))
    return results


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--package", required=True)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    try:
        replies = parse_replies(os.environ.get("COMMENT_BODY", ""))
    except (ValueError, json.JSONDecodeError) as error:
        print(f"Aucune réponse publiée : {error}")
        sys.exit(1)
    results = [(r["id"], "simulation") for r in replies] if args.dry_run else publish(replies, args.package)
    print("Réponses aux avis :\n")
    for review_id, status in results:
        print(f"- `{review_id}` : {status}")
    if any(status.startswith("échec") for _, status in results):
        sys.exit(1)


if __name__ == "__main__":
    main()
