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
- la presentation Flutter
- l'adaptation Riverpod vers `packages/game_application`
- les layouts de table et de zones joueur
- les animations de cartes
- le labo d'animations debug

Le document projet de reference reste a la racine du monorepo:
- `../README.md`

## Commandes utiles

```bash
dart pub get
flutter run -d windows
flutter analyze
flutter test
```

## Architecture locale actuelle

Le flux local passe maintenant par:
- `lib/bootstrap/session_port_provider.dart`
- `lib/providers/game_provider.dart`
- `packages/game_application`
- `packages/game_core`

En clair:
- l'ecran Flutter envoie une intention
- `game_provider` delegue a la couche application
- la couche application orchestre le moteur
- `game_core` applique les regles

## Animation Lab

Le labo est visible:
- en debug
- ou via `--dart-define=ANIMATION_LAB=true`

Exemple:

```bash
flutter run -d windows --dart-define=ANIMATION_LAB=true
```
