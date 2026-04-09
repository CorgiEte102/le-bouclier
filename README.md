# Le Bouclier

Le Bouclier est un jeu de cartes en tour par tour developpe comme **monorepo Dart/Flutter**.

Le repo est maintenant organise pour une architecture proche du dossier technique:
- `game_core` reste le **domaine pur**
- `game_application` orchestre les cas d'usage locaux
- `app` reste la **presentation Flutter**
- les packages `game_models`, `game_protocol`, `game_sync`, `game_persistence` et `game_net` preparents la future couche online

Aujourd'hui, le prototype reste **local / desktop-first**, mais la structure du repo n'est plus bloquee sur ce mode.

## Etat du projet

Le prototype actuel sait deja gerer:
- un ecran d'accueil local
- le vote du premier joueur
- une mise en place automatique autour de la table
- une partie locale `1 humain + bots`
- les tours normaux et le mode berserk
- les actions `Bouclier`, `Charge` et `Attaque`
- les animations de pioche, charge, remplacement de bouclier et attaque
- un `Animation Lab` pour rejouer des scenes deterministes

La cible online du dossier technique n'est pas encore branchée au gameplay, mais les couches preparatoires existent desormais dans le monorepo.

## Regles actuellement implementees

### Deck

Le jeu utilise un deck standard de 52 cartes:
- `A = 1`
- `2..10 = valeur faciale`
- `J = 11`
- `D = 12`
- `R = 13`

### Plateau d'un joueur

Chaque joueur possede:
- `1 bouclier`
- `3 cartes PV`
- `0..n charges`

Le total de PV affiche dans l'interface est la somme des 3 cartes PV visibles.

### Debut de partie

Le debut de partie se deroule ainsi:
1. Les joueurs votent pour designer le premier joueur.
2. Personne ne peut voter pour soi-meme.
3. Si un vote n'est pas valide avant la fin du timer, le jeu choisit automatiquement.
4. Une fois le premier joueur connu, la mise en place distribue les cartes initiales autour de la table.

Dans le prototype actuel, la mise en place est jouee automatiquement et animee directement sur l'ecran de jeu.

### Tour normal

Un tour suit ce flux:
1. Le joueur choisit une action.
2. Le jeu pioche la carte du tour.
3. L'action est resolue.

### Mode berserk

Un joueur passe en berserk si son total PV est inferieur ou egal a `2`.

Effet:
- il voit sa carte piochee avant de choisir son action

### Actions

#### Changer le bouclier

La carte piochee remplace le bouclier de la cible.

Cible possible:
- soi-meme
- un autre joueur

L'ancien bouclier part a la defausse.

#### Poser une charge

La carte piochee devient une charge de la cible.

Cible possible:
- soi-meme
- un autre joueur

#### Attaquer

Valeur d'attaque:

```text
carte piochee + charges choisies
```

Si l'attaque depasse le bouclier adverse:
- l'attaque perce
- les PV sont recalcules
- les charges de la cible sont defaussees

Sinon:
- l'attaque est bloquee

### Recalcul des PV

Apres une attaque qui perce:
- le jeu calcule le nouveau total de PV
- il cherche ensuite dans la defausse une combinaison de cartes qui atteint ce total
- si le total exact est impossible, il vise le meilleur total sans depasser

Cette logique est portee par `PvResolver` dans `packages/game_core`.

### Auto-play

Le moteur sait jouer automatiquement pour un joueur inactif.

Le prototype s'appuie deja dessus pour:
- les bots
- certaines reprises automatiques si un joueur humain ne valide pas a temps

## Architecture

### Monorepo

```text
le-bouclier/
|-- app/
|-- packages/
|   |-- game_application/
|   |-- game_core/
|   |-- game_models/
|   |-- game_protocol/
|   |-- game_sync/
|   |-- game_persistence/
|   `-- game_net/
`-- README.md
```

### `packages/game_core`

`game_core` est un package Dart pur, sans Flutter. C'est la source de verite metier du projet.

Responsabilites:
- modeles immuables
- vote du premier joueur
- setup
- validation des actions
- resolution des tours
- calcul des degats
- recalcul des PV
- auto-play
- victoire
- remelange defausse -> pioche quand necessaire

Fichiers clefs:
- `packages/game_core/lib/src/engine/rule_engine.dart`
- `packages/game_core/lib/src/engine/turn_resolver.dart`
- `packages/game_core/lib/src/engine/damage_calculator.dart`
- `packages/game_core/lib/src/engine/pv_resolver.dart`
- `packages/game_core/lib/src/engine/auto_play_resolver.dart`

### `packages/game_application`

`game_application` est une couche Dart pure placee entre l'UI et le moteur.

Responsabilites actuelles:
- controller de session locale
- etat applicatif de session
- port principal consomme par l'app

Objectif:
- sortir progressivement l'orchestration de `app/`
- preparer les modes `local`, `host` et `client`

### `packages/game_models`

DTOs seralisables et mappers domaine `<->` JSON.

Responsabilites:
- `MatchStateDto`
- `PlayerStateDto`
- `GameActionDto`
- `SnapshotDto`
- `EventDto`

### `packages/game_protocol`

Types de messages reseau et enveloppes versionnees.

Responsabilites:
- `ProtocolEnvelope`
- `ClientCommand`
- `ServerEvent`
- validation structurelle de base

### `packages/game_sync`

Couche de synchronisation et de reprise.

Responsabilites:
- snapshots
- journal d'evenements
- curseur de sync
- etat de migration d'hote

### `packages/game_persistence`

Adapters de stockage local, actuellement bases sur fichiers JSON / JSONL.

Responsabilites:
- lecture / ecriture de snapshots
- lecture / ecriture du journal d'evenements

### `packages/game_net`

Adapters reseau WebSocket.

Responsabilites:
- client WebSocket
- serveur WebSocket
- transport de `ProtocolEnvelope`

### `app`

`app` contient l'application Flutter du prototype.

Blocs principaux:
- `app/lib/bootstrap/session_port_provider.dart`
  composition locale de session
- `app/lib/providers/game_provider.dart`
  adaptateur Riverpod vers `game_application`
- `app/lib/screens/home_screen.dart`
  entree locale du prototype
- `app/lib/screens/pregame_screen.dart`
  ecran de vote
- `app/lib/screens/game_screen.dart`
  table de jeu et orchestration du flux de partie
- `app/lib/screens/game_screen_widgets.dart`
  widgets extraits de l'ecran principal
- `app/lib/widgets/table_layout.dart`
  placement des joueurs autour de la table
- `app/lib/widgets/player_zone.dart`
  rendu d'une zone joueur
- `app/lib/animation/card_animator.dart`
  orchestration des overlays d'animation
- `app/lib/animation/scene_anchor_registry.dart`
  registre d'ancres partage entre jeu et lab
- `app/lib/widgets/flying_card.dart`
  rendu des sequences animees

### Animation Lab

Le repo contient un labo d'animations integre a l'app pour iterer rapidement sur les effets visuels.

Objectifs:
- lancer une scene en un clic
- scruber sa progression
- ralentir ou accelerer
- tester des presets deterministes
- regler les timings sans attendre une vraie partie

Fichiers principaux:
- `app/lib/screens/animation_lab_screen.dart`
- `app/lib/animation/animation_profile.dart`
- `app/lib/animation/animation_lab_models.dart`

## Lancer le projet

### App Flutter

```bash
cd app
flutter run -d windows
```

### App Flutter avec labo force

```bash
cd app
flutter run -d windows --dart-define=ANIMATION_LAB=true
```

## Verification locale

### Analyse statique

```bash
dart pub get

cd app
flutter analyze

cd ..
dart analyze packages/game_core
dart analyze packages/game_application
dart analyze packages/game_models
dart analyze packages/game_protocol
dart analyze packages/game_sync
dart analyze packages/game_persistence
dart analyze packages/game_net
```

### Tests

```bash
cd app
flutter test

cd ..
dart test packages/game_core
dart test packages/game_application
dart test packages/game_models
dart test packages/game_protocol
dart test packages/game_sync
dart test packages/game_persistence
dart test packages/game_net
```

## Conventions importantes

- `game_core` reste la seule source de verite metier
- `game_application` orchestre les cas d'usage sans dependre de Flutter
- l'UI Flutter ne doit pas reimplementer les regles du jeu
- les animations et le labo sont des outils de presentation, pas la logique de resolution
- `game_models`, `game_protocol`, `game_sync`, `game_persistence` et `game_net` restent des couches d'infrastructure ou de frontiere, pas du domaine
- le prototype local actuel n'est pas encore la version online ciblee

## Roadmap courte

Les prochains gros chantiers probables sont:
- brancher le transport WebSocket sur `game_application`
- ajouter create/join lobby dans l'app
- brancher snapshots + journal dans le flow de session
- ajouter reconnexion puis migration d'hote
- stabiliser et peaufiner le labo d'animations
