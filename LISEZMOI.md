# HydroPocket — pilote « groupe Francis », étape 2

L'écran Explorer réel en Flutter, avec les ressources produites à l'étape 1, et un
script qui mesure tout sur ton Galaxy A36. Aucune bibliothèque externe : le projet
n'utilise que le SDK Flutter.

## Ce que fait l'appli

- Vues Groupe, Roue et Alternateur (WebP qualité 75, décodées à la taille de l'écran).
- Toucher un organe : surbrillance vectorielle de son contour et fiche en bas d'écran.
- Points lumineux et flux d'eau animés ; les animations s'arrêtent après 8 s sans interaction.
- Zoom et déplacement à deux doigts (jusqu'à ×3).
- Bouton **Mesurer** : rejoue toujours le même parcours (3 vues, zooms, sélections)
  et affiche la fluidité mesurée.

## Prérequis (une seule fois)

1. Flutter : https://docs.flutter.dev/get-started/install/windows/mobile
   (avec Android Studio pour le SDK Android). Vérifie avec `flutter doctor`.
2. Sur le Galaxy A36 : Paramètres › À propos du téléphone › Informations sur le logiciel,
   touche 7 fois « Numéro de version » ; puis Options de développement › Débogage USB.
3. Brancher le téléphone en USB et accepter l'autorisation de débogage.

## Construire

Dans un dossier de travail :

```
flutter create --org com.raphfabre --project-name hydropocket_pilote --platforms android hydropocket_pilote
```

Copie ensuite dans le dossier `hydropocket_pilote` créé, en remplaçant les fichiers existants :
`lib/main.dart`, `pubspec.yaml`, le dossier `assets`, `mesurer.ps1`. Puis :

```
cd hydropocket_pilote
flutter pub get
flutter build apk --release --target-platform android-arm64 --split-per-abi --analyze-size
```

`--analyze-size` affiche la répartition du poids de l'APK (moteur, code, ressources).

## Mesurer

```
powershell -ExecutionPolicy Bypass -File mesurer.ps1
```

Le script installe l'APK, mesure 10 démarrages à froid, te demande d'appuyer sur
**Mesurer** dans l'appli, relève la mémoire, puis écrit `rapport_mesures.md`.
Envoie-moi ce fichier et la sortie de `--analyze-size`.

## Bon à savoir

- Pas de permission Internet : la version de production générée par Flutter n'en déclare pas.
- Le tracé du flux d'eau est indicatif : il sera dessiné le long des vraies conduites
  avec la modélisation détaillée.
- Si la compilation échoue, copie-moi le message d'erreur tel quel.
