"""Ajoute au modèle de build Android de Godot ce que demande le plugin Godotx Firebase.

Le dossier android/build/ n'est pas commité : il est réinstallé à chaque build CI,
puis ce script y ajoute le plugin Gradle Google Services (qui lit google-services.json).
Le script peut être relancé sans risque : il ne modifie le fichier qu'une fois.

Utilisation : python3 tools/ci/patch_build_gradle.py android/build/build.gradle
"""

import sys
from pathlib import Path

BUILDSCRIPT = """// Added for Godotx Firebase: Google Services Gradle plugin (reads google-services.json)
buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath 'com.google.gms:google-services:4.4.4'
    }
}

"""

APPLY = """
// Added for Godotx Firebase: process google-services.json
apply plugin: 'com.google.gms.google-services'
"""

MARKER = "com.google.gms:google-services"


def patch(text: str) -> str:
    if MARKER in text:
        return text
    lines = text.splitlines(keepends=True)
    # Le bloc buildscript doit précéder le bloc plugins { } : on l'insère juste avant.
    for i, line in enumerate(lines):
        if line.strip().startswith("plugins {"):
            lines.insert(i, BUILDSCRIPT)
            break
    else:
        raise SystemExit("bloc 'plugins {' introuvable dans build.gradle")
    patched = "".join(lines)
    if not patched.endswith("\n"):
        patched += "\n"
    return patched + APPLY


def main() -> None:
    path = Path(sys.argv[1])
    original = path.read_text(encoding="utf-8")
    patched = patch(original)
    if patched == original:
        print(f"{path} : déjà modifié")
        return
    path.write_text(patched, encoding="utf-8")
    print(f"{path} : plugin Google Services ajouté")


if __name__ == "__main__":
    main()
