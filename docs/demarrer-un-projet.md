# Démarrer un nouveau jeu à partir du modèle

Liste à suivre dans l'ordre. **Claude** = fait par Claude, **Francis** = geste que seul Francis peut faire
(mots de passe, clés, paiements, glisser des fichiers, envoi en production). Le processus complet
(phases, révisions, leçons) est dans le plugin `studio-mobile` (skill « studio-appli-mobile »), déclaré dans
`.claude/settings.json` : Claude Code propose de l'installer à l'ouverture du dépôt.

Raccourci : `/studio-mobile:cadrage` (section 1), puis `/studio-mobile:nouveau-projet` dans le nouveau dépôt
(section 2), et `/studio-mobile:fin-de-phase` à la fin de chaque phase.

## 1. Cadrage (avant de créer le dépôt)

- [ ] **Claude** : concept, 3 à 5 noms vérifiés (marques, Play Store, pseudos libres sur les réseaux).
- [ ] **Francis** : choisit le nom et le slug (ex. `heartsweeper`). Le package sera `com.frankybboy.<slug>`, définitif.
- [ ] **Francis** : si le jeu monétise, statut de commerçant réglé (adresse et téléphone publics, D-U-N-S) avant la mise en vente.

## 2. Dépôt

- [ ] **Francis** : sur GitHub, ce dépôt > *Use this template* > *Create a new repository*, privé, nom = slug.
      (Une session Claude ne peut pas créer de dépôt.)
- [ ] **Claude** : `python3 tools/init_project.py --name "<Nom>" --slug <slug> --email <slug>.app@gmail.com`,
      puis `godot --headless --path . --import`, tests, commit.
- [ ] **Claude** : réécrire `CLAUDE.md` (concept, règles, phase en cours, hors périmètre), remplacer le jeu d'exemple
      (`core/game_session.gd`, `core/game_config.gd`, `scenes/game/`, tests) par le vrai jeu.
- [ ] **Claude** : nouvelle icône (`assets/icon/`, 512, 192, avant-plan et fond adaptatifs 432) et `assets/sprites/logo.svg`.

## 3. Consoles (pendant le MVP)

- [ ] **Francis/Claude** : projet Firebase (appli Android avec le package), télécharger `google-services.json`
      → racine du projet sur le PC, et `/mnt/project-files/<slug>/config/` ; jamais dans le dépôt.
- [ ] **Francis/Claude** : appli AdMob + blocs « récompensé » et « interstitiel », puis
      `python3 tools/init_project.py --admob-app-id … --rewarded-id … --interstitial-id …`.
- [ ] **Claude** : AdMob > Confidentialité et messages > **créer et publier le message RGPD** (sinon pas de formulaire UMP ;
      il peut mettre plus d'une heure à être servi).
- [ ] **Claude** : hash de l'appareil de test (logcat) → `--test-device`.
- [ ] **Claude** : publier `site/<slug>/privacy.html` sur `frankybboy.github.io` ; vérifier que `app-ads.txt` à la racine
      contient la ligne de l'éditeur AdMob (une seule ligne pour tous les jeux du même compte).

## 4. Publication (voir `docs/publication-automatique.md`)

- [ ] **Francis** : clé d'importation sur le PC, hors dépôt :
      `keytool -genkeypair -v -keystore %USERPROFILE%\dev\<slug>-signing\<slug>-upload.keystore -alias <slug>-upload -keyalg RSA -keysize 2048 -validity 10000`
      ; mot de passe dans le gestionnaire de mots de passe + copie hors du PC.
- [ ] **Claude** : Play Console : créer l'appli, contenu de l'appli, fiche FR/EN (textes, captures via
      `tools/store/store_capture.tscn`, bannière 1024×500, icône 512). **Francis** glisse les images.
- [ ] **Claude** : compte de service Play (droits test seulement). **Francis** : clé JSON + 5 secrets GitHub.
- [ ] **Francis** : *Actions* > *Publication* > *Run workflow* (piste internal) pour le premier envoi.
- [ ] **Francis** : essai depuis le test interne, puis feu vert pour la production (geste de Francis).

## 5. Suivi (voir `docs/suivi-hebdo.md`)

- [ ] Droits avis + API Reporting, rôle Lecteur GA4 (`GA4_PROPERTY_ID`), jeton OAuth AdMob (écran OAuth **en production**).
- [ ] Tâche Claude du lundi qui lit l'issue « Rapport hebdo » (après accord de Francis).

## Mettre le modèle à jour

Quand un projet corrige ou améliore du code commun (CI, consentement, pubs, export, rapport),
reporter le changement ici par une PR, et noter la leçon dans le plugin `studio-mobile` (dépôt `FrankyBBoy/studio-mobile`).
