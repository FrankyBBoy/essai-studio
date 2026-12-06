# Template Game

Modèle de jeu mobile Android (Godot 4, GDScript typé) tiré de Heartsweeper. Il contient un petit
jeu d'exemple qui fait fonctionner toute la chaîne : tests, pubs, consentement, statistiques,
sauvegarde, traductions, captures du store, CI, publication sur Google Play et rapport hebdo.

**Nouveau projet :** suivre [`docs/demarrer-un-projet.md`](docs/demarrer-un-projet.md).

## Ce qui est inclus

| Domaine | Fichiers |
|---|---|
| Logique testable | `core/` (exemple : `game_session.gd`, `game_config.gd`), `tests/` (GUT 9.6) |
| Écrans | `scenes/ui/main_menu`, `scenes/game/game`, `scenes/ui/game_over_panel`, thème commun `scenes/app/app_theme.gd` |
| Pubs | `scenes/app/ads.gd` (ID de test en debug), backends AdMob et simulé, `core/ad_policy.gd` |
| Consentement RGPD | UMP via le plugin AdMob, lecture TCF dans `core/consent_policy.gd`, bouton « Confidentialité des pubs » |
| Statistiques | `scenes/app/analytics.gd` (Firebase, seulement avec consentement), `core/analytics_events.gd` |
| Sauvegarde | `core/save_data.gd`, `core/save_store.gd`, autoload `Profile` |
| Sons | `tools/generate_sounds.py` (synthèse, aucune licence), autoload `Sfx` (son + vibrations) |
| Langues | `locale/fr.po`, `tests/test_translations.gd` |
| Captures du store | `tools/store/store_capture.tscn` (`-- --locale=en`) |
| CI / publication | `.github/workflows/ci.yml`, `release.yml`, `tools/ci/`, guide `docs/publication-automatique.md` |
| Suivi | `.github/workflows/rapport-hebdo.yml`, `repondre-avis.yml`, `tools/metrics/`, guide `docs/suivi-hebdo.md` |
| Site public | `site/` (politique de confidentialité, `app-ads.txt`) |

## Mise en route sur le PC

1. Godot 4.7+ (`winget install GodotEngine.GodotEngine`), JDK 17 et SDK Android (Android Studio).
2. Godot : Éditeur > Gérer les modèles d'export > Télécharger ; Paramètres de l'éditeur > Export > Android : chemins du SDK et du JDK.
3. Copier `google-services.json` (Firebase) à la racine du projet. **Ne jamais le commiter.**
4. Premier lancement headless : `godot --headless --path . --import` (le plugin AdMob télécharge ses bibliothèques).
5. Modèle de build Android : `godot --headless --path . --install-android-build-template --export-debug "Android" build/templategame-debug.apk`,
   puis ajouter le plugin Google Services à `android/build/build.gradle` (`python3 tools/ci/patch_build_gradle.py android/build/build.gradle`).

## Tests

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
python3 -m unittest discover -s tools/metrics
```

## Publication

- Preset **« Android »** : APK de debug (ID de pub de test). Preset **« Android Release »** : AAB signé, vrais ID.
- Clé d'importation hors du dépôt (`%USERPROFILE%\dev\templategame-signing\`), export local avec `.\tools\export_release.ps1`.
- Chaque fusion dans `main` envoie un AAB en test interne (voir `docs/publication-automatique.md`). La production se fait toujours à la main dans la Play Console.

## Crédits

- Police **Fredoka** (SIL Open Font License, voir `assets/fonts/Fredoka-OFL.txt`).
- Plugins : Poing Studios godot-admob (MIT), Godotx Firebase, GUT (MIT).
