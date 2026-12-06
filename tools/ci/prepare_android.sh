#!/usr/bin/env bash
# Prépare le projet pour un export Android dans GitHub Actions (Linux).
# Variables attendues :
#   GODOT                       chemin de l'exécutable Godot
#   GODOT_VERSION               ex. 4.7.2
#   ANDROID_HOME, JAVA_HOME     SDK Android et JDK 17 (fournis par le runner / setup-java)
#   GOOGLE_SERVICES_JSON_BASE64 (facultatif) google-services.json encodé en base64 ;
#                               sans lui, un fichier factice suffit pour compiler.
set -euo pipefail
cd "$(dirname "$0")/../.."

: "${GODOT:?GODOT manquant}"
: "${GODOT_VERSION:?GODOT_VERSION manquant}"
: "${ANDROID_HOME:?ANDROID_HOME manquant}"
: "${JAVA_HOME:?JAVA_HOME manquant}"

minor="${GODOT_VERSION%.*}"
templates="$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.stable"

# 1. Réglages de l'éditeur : chemins du SDK Android et du JDK.
mkdir -p "$HOME/.config/godot"
settings="$HOME/.config/godot/editor_settings-${minor}.tres"
if [ ! -f "$settings" ]; then
  cat > "$settings" <<TRES
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "${ANDROID_HOME}"
export/android/java_sdk_path = "${JAVA_HOME}"
TRES
fi

# 2. google-services.json (jamais commité).
if [ -n "${GOOGLE_SERVICES_JSON_BASE64:-}" ]; then
  echo "$GOOGLE_SERVICES_JSON_BASE64" | base64 --decode > google-services.json
  echo "google-services.json : depuis le secret"
else
  cp tools/ci/google-services.placeholder.json google-services.json
  echo "google-services.json : fichier factice (build de vérification seulement)"
fi

# 3. Modèle de build Android (équivaut à « Installer le modèle de build Android »).
rm -rf android/build
mkdir -p android/build
unzip -q "$templates/android_source.zip" -d android/build
echo "${GODOT_VERSION}.stable" > android/.build_version
touch android/build/.gdignore
chmod +x android/build/gradlew
python3 tools/ci/patch_build_gradle.py android/build/build.gradle

# 4. Import du projet ; en headless, le plugin AdMob télécharge aussi ses bibliothèques Android.
"$GODOT" --headless --path . --import
if [ ! -d addons/admob/android/bin ]; then
  echo "::error::Les bibliothèques Android du plugin AdMob n'ont pas été téléchargées"
  exit 1
fi
