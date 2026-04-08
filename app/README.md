# App Flutter

Ce dossier contient l'application Flutter du prototype local de **Le Bouclier**.

## Entrees principales

- `lib/main.dart`
- `lib/screens/home_screen.dart`
- `lib/screens/pregame_screen.dart`
- `lib/screens/game_screen.dart`
- `lib/screens/animation_lab_screen.dart`

## Role du dossier

`app/` porte:
- l'interface du prototype
- le pont vers `packages/game_core`
- les layouts de table et de zones joueur
- les animations de cartes
- le labo d'animations debug

Le document projet de reference reste a la racine du monorepo:
- `../README.md`

## Commandes utiles

```bash
flutter run -d windows
flutter analyze
flutter test
```

## Animation Lab

Le labo est visible:
- en debug
- ou via `--dart-define=ANIMATION_LAB=true`

Exemple:

```bash
flutter run -d windows --dart-define=ANIMATION_LAB=true
```
