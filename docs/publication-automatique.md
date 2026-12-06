# Tests et publication automatiques (GitHub Actions)

## Ce qui tourne tout seul

| Quand | Workflow | Ce qu'il fait |
|---|---|---|
| Chaque pull request | **Tests et build** (`.github/workflows/ci.yml`) | Tests GUT, puis build Android : APK de debug (téléchargeable dans l'onglet *Actions* > l'exécution > *Artifacts*, à installer sur le téléphone pour essayer la PR) et AAB de publication signé avec une clé jetable, juste pour vérifier qu'il se construit. |
| Chaque fusion dans `main` (sauf si seuls des `.md`, `store/` ou `site/` changent) | **Publication** (`.github/workflows/release.yml`) | Tests, AAB signé avec la clé d'importation, envoi sur la piste de **test interne** de Google Play. |
| À la main : *Actions* > *Publication* > *Run workflow* | **Publication** | Même chose, en choisissant la piste (interne, alpha = test fermé, beta = test ouvert), le statut, le nom de version et les notes. |

La **production n'est jamais automatique** : on promeut une version testée depuis la Play Console.

**Code de version** : la CI demande à Google Play le plus grand code déjà envoyé et prend le suivant
(ou `version/code` du preset « Android Release » s'il est plus grand). Rien à modifier à la main.
Le **nom de version** (`version/name`, ex. 0.1.1) reste celui du preset : le changer dans une PR quand on veut
un nouveau numéro visible.

Les notes de version (fr-CA) sont le titre de la PR fusionnée, ou le texte saisi au lancement manuel.

Tant que les secrets ci-dessous manquent, la publication est simplement ignorée (avertissement jaune).

## Mise en place (une seule fois)

### 1. Compte de service Google Play

1. [Google Cloud Console](https://console.cloud.google.com/) : réutiliser le projet Google Cloud créé par Firebase pour le jeu (un seul projet pour Firebase, la publication et les rapports).
2. *API et services* > *Bibliothèque* : activer **Google Play Android Developer API**.
3. *IAM et administration* > *Comptes de service* > *Créer un compte de service* (ex. `play-publisher`). Aucun rôle Cloud n'est nécessaire.
4. Ouvrir le compte de service > *Clés* > *Ajouter une clé* > *JSON*. Un fichier `.json` est téléchargé : le ranger dans `C:\Users\franc\dev\templategame-signing\` (Francis le crée lui-même), jamais dans le dépôt.
5. [Play Console](https://play.google.com/console) > *Utilisateurs et autorisations* > *Inviter de nouveaux utilisateurs* : coller l'adresse du compte de service (`…@….iam.gserviceaccount.com`), onglet *Autorisations des applis* > ajouter **Template Game** avec :
   - *Afficher les informations sur l'application et télécharger les rapports groupés (lecture seule)* ;
   - *Publier des applications sur des canaux de test*.

   Ne pas donner *Publier en production*. Envoyer l'invitation (le compte de service n'a rien à accepter).

L'autorisation peut mettre jusqu'à 24 h à s'appliquer ; avant, l'API répond « 403 ».

### 2. Secrets GitHub

Sur GitHub : dépôt du jeu > *Settings* > *Secrets and variables* > *Actions* > *New repository secret*.
Pour obtenir les valeurs en base64, dans PowerShell (la commande copie le résultat dans le presse-papiers) :

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\dev\templategame-signing\templategame-upload.keystore")) | Set-Clipboard
```

| Secret | Valeur |
|---|---|
| `UPLOAD_KEYSTORE_BASE64` | Le keystore d'importation en base64 (commande ci-dessus). |
| `UPLOAD_KEYSTORE_PASSWORD` | Le mot de passe du keystore (`mot-de-passe.txt`). |
| `UPLOAD_KEY_ALIAS` | `templategame-upload` |
| `GOOGLE_SERVICES_JSON_BASE64` | `google-services.json` en base64 (même commande en changeant le chemin). |
| `PLAY_SERVICE_ACCOUNT_JSON` | Le contenu **brut** du fichier JSON du compte de service (l'ouvrir dans le Bloc-notes, tout copier). |

### 3. Premier essai

*Actions* > *Publication* > *Run workflow* > piste `internal`. Au bout d'environ 15 minutes, la nouvelle version
apparaît dans la Play Console (*Tests* > *Tests internes*) et sur le téléphone via le Play Store.

## Dépannage

- **403 / « The caller does not have permission »** : autorisations de l'étape 1.5 manquantes ou pas encore actives.
- **« APK specifies a version code that has already been used »** : relancer ; le code est recalculé à chaque fois.
- **Signature refusée par Play** : le keystore ou l'alias ne correspondent pas à la clé d'importation enregistrée
  (comparer l'empreinte SHA-1 du keystore, `keytool -list -v`, avec celle affichée dans Play Console > *Intégrité de l'appli*).
- L'export local reste possible avec `tools/export_release.ps1` ; penser alors à mettre un `version/code`
  plus grand que le dernier envoyé.

## Fichiers

- `.github/actions/setup-godot/` : installe Godot 4.7.2 et ses modèles d'export Android (mis en cache).
- `tools/ci/prepare_android.sh` : réglages SDK/JDK, `google-services.json`, modèle de build Android + plugin Google Services, import (télécharge aussi les bibliothèques AdMob).
- `tools/ci/patch_build_gradle.py` : ajoute le plugin Google Services au `build.gradle` du modèle.
- `tools/ci/set_version.py` : lit ou fixe `version/code` et `version/name` d'un preset.
- `tools/ci/play_publish.py` : calcule le prochain code de version et envoie l'AAB (API Android Publisher).
