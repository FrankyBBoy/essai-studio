"""Personnalise le modèle pour un nouveau jeu (à lancer une fois, juste après « Use this template »).

    python3 tools/init_project.py --name "Mon Jeu" --slug monjeu --email monjeu.app@gmail.com

Options facultatives, à relancer plus tard quand les consoles sont prêtes (le script ne remplace
que les valeurs encore à leur valeur de modèle) :
    --admob-app-id ca-app-pub-123~456      ID d'application AdMob (sinon : ID de test de Google)
    --rewarded-id ca-app-pub-123/789        bloc d'annonces récompensé (release seulement)
    --interstitial-id ca-app-pub-123/012    bloc d'annonces interstitiel (release seulement)
    --test-device HASH                      appareil de test AdMob (journal logcat « setTestDeviceIds »)

Le package Android devient com.frankybboy.<slug> : il ne doit plus changer après le premier envoi sur Play.
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIP_DIRS = {".git", ".godot", "addons", "android", "build", "assets"}
SKIP_FILES = {"init_project.py", "demarrer-un-projet.md"}
TEXT_SUFFIXES = {".gd", ".tscn", ".cfg", ".godot", ".yml", ".yaml", ".py", ".ps1", ".json", ".txt", ".html", ".md", ".po", ".sh"}

TEMPLATE_NAME = "Template Game"
TEMPLATE_SLUG = "templategame"
TEMPLATE_EMAIL = "contact@example.com"
TEST_APP_ID = "ca-app-pub-3940256099942544~3347511713"
REWARDED_PLACEHOLDER = "ca-app-pub-XXXXXXXXXXXXXXXX/REWARDED"
INTERSTITIAL_PLACEHOLDER = "ca-app-pub-XXXXXXXXXXXXXXXX/INTERSTITIAL"
PUBLISHER_PLACEHOLDER = "pub-XXXXXXXXXXXXXXXX"
TEST_DEVICES_EMPTY = "const DEBUG_TEST_DEVICES: Array[String] = []"


def text_files(root: Path):
    for path in root.rglob("*"):
        rel = path.relative_to(root)
        if any(part in SKIP_DIRS for part in rel.parts[:-1]):
            continue
        if path.is_file() and path.suffix in TEXT_SUFFIXES and path.name not in SKIP_FILES:
            yield path


def build_replacements(args: argparse.Namespace) -> list[tuple[str, str]]:
    reps: list[tuple[str, str]] = []
    if args.name:
        reps.append((TEMPLATE_NAME, args.name))
    if args.slug:
        reps.append((TEMPLATE_SLUG, args.slug))
    if args.email:
        reps.append((TEMPLATE_EMAIL, args.email))
    # Les blocs d'annonces d'abord : leur valeur de modèle contient celle de l'éditeur.
    if args.rewarded_id:
        reps.append((REWARDED_PLACEHOLDER, args.rewarded_id))
    if args.interstitial_id:
        reps.append((INTERSTITIAL_PLACEHOLDER, args.interstitial_id))
    if args.admob_app_id:
        reps.append((TEST_APP_ID, args.admob_app_id))
        publisher = args.admob_app_id.removeprefix("ca-app-pub-").split("~")[0]
        reps.append((" " + PUBLISHER_PLACEHOLDER, " pub-" + publisher))
    if args.test_device:
        reps.append((TEST_DEVICES_EMPTY, f'const DEBUG_TEST_DEVICES: Array[String] = ["{args.test_device}"]'))
    return reps


def set_admob_app_id(project_file: Path, app_id: str, dry_run: bool) -> None:
    """Le plugin AdMob retire la clé de project.godot quand elle vaut l'ID de test : la remettre."""
    source = project_file.read_text(encoding="utf-8")
    key = "general/android/app_id="
    line = f'{key}"{app_id}"'
    if line in source:
        return
    if key in source:
        updated = re.sub(rf"^{re.escape(key)}.*$", line, source, flags=re.M)
    elif "[admob]\n" in source:
        updated = source.replace("[admob]\n", f"[admob]\n\n{line}", 1)
    else:
        updated = source.rstrip("\n") + f"\n\n[admob]\n\n{line}\n"
    print("modifié : project.godot (ID d'application AdMob)")
    if not dry_run:
        project_file.write_text(updated, encoding="utf-8")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--name", help="Nom affiché du jeu, ex. « Heartsweeper »")
    parser.add_argument("--slug", help="Identifiant court en minuscules (package, fichiers), ex. heartsweeper")
    parser.add_argument("--email", help="Courriel de contact public du jeu")
    parser.add_argument("--admob-app-id")
    parser.add_argument("--rewarded-id")
    parser.add_argument("--interstitial-id")
    parser.add_argument("--test-device")
    parser.add_argument("--root", type=Path, default=ROOT, help=argparse.SUPPRESS)
    parser.add_argument("--dry-run", action="store_true", help="Affiche les fichiers touchés sans rien écrire")
    args = parser.parse_args(argv)

    if args.slug and not re.fullmatch(r"[a-z][a-z0-9]{1,30}", args.slug):
        parser.error("--slug : lettres minuscules et chiffres seulement, commence par une lettre (ex. heartsweeper)")
    if args.admob_app_id and not re.fullmatch(r"ca-app-pub-\d+~\d+", args.admob_app_id):
        parser.error("--admob-app-id : format ca-app-pub-<éditeur>~<appli>")
    reps = build_replacements(args)
    if not reps:
        parser.error("rien à faire : donner au moins --name, --slug ou un ID")

    changed = 0
    for path in text_files(args.root):
        source = path.read_text(encoding="utf-8")
        updated = source
        for old, new in reps:
            updated = updated.replace(old, new)
        if updated != source:
            changed += 1
            print("modifié :", path.relative_to(args.root))
            if not args.dry_run:
                path.write_text(updated, encoding="utf-8")

    if args.admob_app_id:
        set_admob_app_id(args.root / "project.godot", args.admob_app_id, args.dry_run)

    if args.slug:
        site_dir = args.root / "site" / TEMPLATE_SLUG
        if site_dir.is_dir():
            print(f"renommé : site/{TEMPLATE_SLUG} -> site/{args.slug}")
            if not args.dry_run:
                site_dir.rename(args.root / "site" / args.slug)

    print(f"{changed} fichier(s) {'à modifier' if args.dry_run else 'modifié(s)'}.")
    print("Ensuite : godot --headless --path . --import, lancer les tests, commiter.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
