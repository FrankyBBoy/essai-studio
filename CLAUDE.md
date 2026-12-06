# Template Game

<!-- Modèle : remplacer ce paragraphe par le concept du jeu en 3 ou 4 phrases (boucle de jeu, ce qui le distingue, monétisation). -->
Jeu Android gratuit, monétisé par la pub. Le code actuel est le **jeu d'exemple du modèle**
(toucher la cible avant qu'elle s'échappe, 3 vies) : il montre le câblage complet et se remplace par le vrai jeu.

Ne jamais utiliser le nom ou la marque d'un jeu existant, ni dans le code visible, ni dans les textes, ni dans les assets.

## Stack

- **Moteur :** Godot 4 (dernière version stable 4.x, CI sur la version de `GODOT_VERSION` des workflows), 2D, portrait.
- **Langage :** GDScript **typé** partout (`var x: int`, `func f(a: Vector2i) -> bool`).
- **Tests :** GUT 9 (commité dans `addons/gut`), en ligne de commande en mode headless.
- **Cible :** Android (export Gradle). Pubs AdMob (plugin Poing Studios), consentement UMP, Firebase Analytics (plugin Godotx).

## Commandes

```bash
# Lancer le jeu
godot --path .

# Après l'ajout d'une class_name : réimporter (puis commiter les .uid générés)
godot --headless --path . --import

# Tests (GUT)
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit

# Export Android debug (preset "Android" ; release = "Android Release", voir README)
godot --headless --path . --export-debug "Android" build/templategame-debug.apk
```

Après chaque changement de logique, lance les tests. Ne considère une tâche terminée que si les tests passent.

## Structure des dossiers

```
res://
  core/            # Logique pure, SANS dépendance aux nœuds d'affichage (RefCounted, testable)
    game_config.gd # Paramètres d'équilibrage, tous ici
    game_session.gd# Logique d'une partie (à remplacer par celle du jeu)
    rng.gd         # RNG à graine
    ad_policy.gd, consent_policy.gd, analytics_events.gd, save_data.gd, save_store.gd
  scenes/
    app/           # Autoloads : Profile (sauvegarde), Sfx, Ads, Analytics, thème
    game/          # Écran de jeu
    ui/            # Menu, fin de partie, panneaux superposés
  assets/          # Sprites (SVG), police, sons (générés par tools/generate_sounds.py)
  locale/fr.po     # Traduction française
  tests/           # Tests GUT de core/ et des traductions
  tools/           # ci/, metrics/, store/ (captures), init_project.py, export_release.ps1
  site/            # Politique de confidentialité et app-ads.txt (publiés sur frankybboy.github.io)
  docs/            # Guides (démarrage, publication, suivi), phases/ (livrables), lecons-locales.md
  build/           # Exports (ignoré par Git)
```

## Conventions

- **Logique séparée de l'affichage.** Toute règle du jeu vit dans `core/`. Les scènes affichent l'état et transmettent les entrées.
- Communication scènes ↔ logique par **signaux**.
- Fichiers et nœuds en `snake_case`, classes en `PascalCase` avec `class_name`.
- Pas de valeurs magiques : l'équilibrage est dans `core/game_config.gd`.
- Toute génération aléatoire passe par `rng.gd` avec une graine explicite.
- **Bilingue (anglais par défaut, français si l'appareil est en français).** Tout texte affiché s'écrit en anglais et passe par `tr()` (ou `tr_n()`) ; sa traduction va dans `locale/fr.po`. `tests/test_translations.gd` échoue s'il manque une traduction.
- **Pubs :** ID de test en debug, vrais ID seulement en release (`scenes/app/ads.gd`). Récompensée pour continuer (1 fois par partie), interstitielle seulement après une partie terminée (`core/ad_policy.gd`).
- **Consentement :** rien n'est envoyé à Firebase sans consentement (lire les chaînes TCF, voir `core/consent_policy.gd`).
- **Secrets :** jamais dans le dépôt (keystore, `google-services.json`, JSON de compte de service, jetons).
- Commits petits et ciblés, message clair en français ou en anglais.

## Pipeline studio

Processus du plugin `studio-mobile` (déclaré dans `.claude/settings.json`) : skill `studio-appli-mobile`,
commandes `/studio-mobile:cadrage`, `/studio-mobile:nouveau-projet`, `/studio-mobile:fin-de-phase`.

- Plan de match : <!-- lien du Claude Doc « <Nom> — Plan de match », ajouté par nouveau-projet -->
- Livrables par phase : `docs/phases/<NN-phase>/` (fiche de cadrage, plan de monétisation…).
- Pièges propres à ce jeu : `docs/lecons-locales.md` ; les leçons valables pour tout jeu remontent au plugin.

## Phase actuelle

<!-- Tenir à jour : phase (0 cadrage, 1 prototype, 2 MVP, 3 publication, 4 croissance, 5 suivi) et liste ordonnée des tâches. -->
Phase 0 : cadrage.

## Hors périmètre pour l'instant

<!-- Lister ce qu'il ne faut pas ajouter sans demande explicite. -->
