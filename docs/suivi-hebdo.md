# Suivi hebdomadaire (rapport et réponses aux avis)

## Ce qui tourne tout seul

| Quand | Workflow | Ce qu'il fait |
|---|---|---|
| Chaque lundi, 10 h 17 UTC (5 h 17 à Toronto en hiver), ou à la main | **Rapport hebdo** (`.github/workflows/rapport-hebdo.yml`) | Lit en lecture seule Android vitals, les avis Google Play de la semaine, Firebase (Google Analytics) et AdMob, puis ouvre une issue « Rapport hebdo » avec le rapport, les alertes et les données brutes. |
| Un commentaire avec un bloc ` ```reponses-avis ` sur une issue « Rapport hebdo » | **Réponses aux avis** (`.github/workflows/repondre-avis.yml`) | Publie ces réponses sur Google Play et indique le résultat dans l'issue. |

Claude lit l'issue du lundi, résume ce qui compte, rédige les réponses aux avis et les publie
en commentant l'issue. Les seuils d'alerte sont dans `tools/metrics/report.py`.

Chaque source est facultative : sans ses accès, elle apparaît « Non configurée » dans le rapport.
Le workflow ne déclenche jamais de publication de l'appli (`tools/metrics/` est exclu de `release.yml`).

Format du bloc de réponses (350 caractères au plus par réponse, l'identifiant vient du rapport) :

````
```reponses-avis
[{"id": "gp:AOqpTO…", "text": "Merci pour votre avis ! …"}]
```
````

## Mise en place (une seule fois)

Tout se fait dans le projet Google Cloud du jeu (celui de Firebase), avec le compte de
service `play-publisher@<projet>.iam.gserviceaccount.com` qui sert déjà à la publication.

### 1. Android vitals et avis (Play Console)

1. [Google Cloud Console](https://console.cloud.google.com/apis/library) > *Bibliothèque* :
   activer **Google Play Developer Reporting API**.
2. [Play Console](https://play.google.com/console) > *Utilisateurs et autorisations* > le compte de service >
   *Autorisations des applis* > Template Game : garder ce qui est coché et ajouter **Répondre aux avis**.
   (Lecture des infos et de la qualité : déjà accordée.)

Rien à ajouter dans GitHub : le secret `PLAY_SERVICE_ACCOUNT_JSON` existe déjà.

### 2. Firebase / Google Analytics

1. Google Cloud Console > *Bibliothèque* : activer **Google Analytics Data API**.
2. [Firebase](https://console.firebase.google.com/) >
   *Paramètres du projet* > *Intégrations* > *Google Analytics* > *Gérer* : ouvre la propriété Google Analytics.
3. Google Analytics > *Administration* > *Gestion des accès à la propriété* > *+* > ajouter l'adresse du compte
   de service avec le rôle **Lecteur**, sans notification.
4. *Administration* > *Détails de la propriété* : copier l'**ID de propriété** (un nombre).
5. GitHub > *Settings* > *Secrets and variables* > *Actions* > onglet **Variables** > *New repository variable* :
   `GA4_PROPERTY_ID` = ce nombre.

### 3. AdMob

L'API AdMob n'accepte pas les comptes de service : il faut un jeton OAuth en lecture seule, créé une fois.

1. Google Cloud Console > *Bibliothèque* : activer **AdMob API**.
2. *API et services* > *Écran de consentement OAuth* : type **Externe**, nom « Template Game rapports »,
   ton adresse en contact. Ajouter le champ d'application `https://www.googleapis.com/auth/admob.readonly`.
   Dans *Branding*, renseigner la page d'accueil `https://frankybboy.github.io/`, la politique de confidentialité
   `https://frankybboy.github.io/templategame/privacy.html` et le domaine autorisé `frankybboy.github.io`.
   Puis, dans *Audience*, **Publier l'application** (statut « En production ») : en mode « Test », le jeton expire après 7 jours.
   Google affichera un écran « appli non validée » : normal pour un usage personnel, continuer.
3. *Identifiants* > *Créer des identifiants* > *ID client OAuth* > type **Application Web**,
   URI de redirection autorisé : `https://developers.google.com/oauthplayground`. Noter l'ID client et le secret.
4. [OAuth Playground](https://developers.google.com/oauthplayground) > roue dentée > cocher
   *Use your own OAuth credentials* > coller l'ID client et le secret.
   À gauche, saisir `https://www.googleapis.com/auth/admob.readonly` > *Authorize APIs* > se connecter avec le
   compte AdMob > *Exchange authorization code for tokens* > copier le **Refresh token**.
5. GitHub > *Secrets* : `ADMOB_CLIENT_ID`, `ADMOB_CLIENT_SECRET`, `ADMOB_REFRESH_TOKEN`.

### 4. Vérifier

GitHub > *Actions* > *Rapport hebdo* > *Run workflow*. Une issue « Rapport hebdo » apparaît ; le tableau
« Sources » en bas indique l'état de chaque source. Les autorisations Play peuvent prendre jusqu'à 24 h.

Tant que le jeu n'est pas en production, la plupart des chiffres seront vides : c'est attendu.
