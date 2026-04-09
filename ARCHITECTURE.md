# Architecture — Le Bouclier

## Vue d'ensemble

```
┌─────────────────────────────────────────────────────────────────────────┐
│                          MONOREPO (pubspec.yaml)                        │
│                                                                         │
│  ┌──────────────────────────────────────────────────────────────────┐   │
│  │                      app/  (Flutter Desktop)                     │   │
│  │                                                                  │   │
│  │  ┌────────────┐   ┌──────────────────┐   ┌────────────────────┐ │   │
│  │  │   Screens  │   │    Providers     │   │    Widgets         │ │   │
│  │  │            │   │  (Riverpod)      │   │                    │ │   │
│  │  │ HomeScreen │   │                  │   │ card_widget        │ │   │
│  │  │ PregameScr │──▶│  gameProvider    │   │ player_zone        │ │   │
│  │  │ GameScreen │   │  (GameNotifier)  │   │ table_layout       │ │   │
│  │  │ GameOverScr│   │                  │   │ setup_table_layout │ │   │
│  │  │ AnimLabScr │   │  pendingCard     │   │ flying_card        │ │   │
│  │  └─────┬──────┘   │  setupCard       │   │ flying_card_attack │ │   │
│  │        │          │  humanUid        │   │ flying_card_effects│ │   │
│  │        │          └────────┬─────────┘   └────────────────────┘ │   │
│  │        │                   │                                     │   │
│  │        │          ┌────────▼─────────────────────────────────┐  │   │
│  │        │          │            Animation System               │  │   │
│  │        │          │                                           │  │   │
│  │        │          │  CardAnimator ──▶ SceneAnchorRegistry     │  │   │
│  │        │          │       │           (positions GlobalKey)   │  │   │
│  │        │          │       ├──▶ AttackVisualPlan               │  │   │
│  │        │          │       ├──▶ AttackTimeline                 │  │   │
│  │        │          │       └──▶ ChargePileLayout               │  │   │
│  │        │          │  AnimationProfile (timings debug/prod)    │  │   │
│  │        │          │  AnimationLabModels (scénarios de test)   │  │   │
│  │        │          └──────────────────────────────────────────┘  │   │
│  └────────┼──────────────────────────────────────────────────────── ┘  │
│           │ dépend de                                                   │
│           ▼                                                             │
│  ┌──────────────────────────────────────────────────────────────────┐   │
│  │                 packages/game_core/  (Pure Dart)                 │   │
│  │                                                                  │   │
│  │  ┌─────────────────────┐   ┌──────────────────────────────────┐ │   │
│  │  │       Models        │   │            Engines               │ │   │
│  │  │                     │   │                                  │ │   │
│  │  │  GameCard           │   │  RuleEngine  ◀── point d'entrée  │ │   │
│  │  │  PlayerState        │   │      │                           │ │   │
│  │  │  MatchState         │   │      ├──▶ TurnResolver           │ │   │
│  │  │  GameAction         │   │      ├──▶ DamageCalculator       │ │   │
│  │  │  (sealed)           │   │      ├──▶ PvResolver             │ │   │
│  │  │  ├ ChangeShield     │   │      ├──▶ AutoPlayResolver       │ │   │
│  │  │  ├ Attack           │   │      └──▶ WinConditionChecker    │ │   │
│  │  │  └ Charge           │   │                                  │ │   │
│  │  └─────────────────────┘   └──────────────────────────────────┘ │   │
│  │                                                                  │   │
│  │  (aucune dépendance externe — 100% testable)                     │   │
│  └──────────────────────────────────────────────────────────────────┘   │
│                                                                         │
│  ┌──────────────────┐   ┌───────────────────┐                          │
│  │ packages/        │   │ packages/         │                          │
│  │ game_models/     │   │ game_backend/     │   ← À venir              │
│  │ (sérialisation)  │   │ (auth + Firestore) │                         │
│  └──────────────────┘   └───────────────────┘                          │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Flux de jeu (GameScreen)

```
main.dart
   │
   └──▶ HomeScreen
            │ saisie noms joueurs
            ▼
        PregameScreen
            │ vote premier joueur (20s/joueur)
            ▼
        GameScreen
            │
            ├──[Phase SETUP]──────────────────────────────────────────┐
            │   drawSetupCard() → animation → placeSetupCard()        │
            │   (bouclier ou PV, pour chaque joueur)                  │
            │                                                         │
            └──[Phase PLAYING]────────────────────────────────────────┘
                    │
                    ▼
              beginTurn()          ← pioche une carte (pendingCard)
                    │
                    ├──[Joueur humain]──▶ choix action (bouton UI)
                    │                           │
                    └──[Bot]────────────────▶ commitBotTurn()
                                               │
                                         commitAction(action)
                                               │
                              ┌────────────────┴──────────────────┐
                              │         RuleEngine.resolveTurn()   │
                              │                                    │
                              │  ChangeShield → nouveau bouclier   │
                              │  Charge       → pile de charges     │
                              │  Attack       → DamageCalc         │
                              │                 → PvResolver        │
                              │                 → WinCondition      │
                              └────────────────────────────────────┘
                                               │
                                     CardAnimator.animateAttackReveal()
                                               │
                                         joueur suivant
                                               │
                                     ┌── encore des joueurs en vie ?
                                     │
                                  oui│                  non│
                                     ▼                     ▼
                              beginTurn()           GameOverScreen
```

---

## Couches et responsabilités

| Couche            | Technologie        | Rôle                                          |
|-------------------|--------------------|-----------------------------------------------|
| **UI / Screens**  | Flutter + Widgets  | Affichage, navigation, saisie utilisateur     |
| **State**         | Riverpod           | Bridge entre logique métier et UI             |
| **Animation**     | AnimationController| Mouvements de cartes via Overlay + GlobalKey  |
| **Game Core**     | Pure Dart          | Règles, calculs, état immuable                |
| **Tests**         | dart:test          | Couverture unitaire du core et des widgets    |

---

## Modules game_core en détail

```
RuleEngine
   │
   ├── createMatch()        → initialise MatchState + deck mélangé
   ├── drawSetupCard()      → pioche pour la phase de setup
   ├── placeSetupCard()     → place en bouclier ou PV
   ├── registerVote()       → enregistre un vote
   ├── resolveVotes()       → détermine le premier joueur
   ├── drawCard()           → pioche du tour
   ├── validateAction()     → vérifie qu'une action est légale
   ├── resolveTurn()        → délègue à TurnResolver
   └── resolveAutoPlay()    → délègue à AutoPlayResolver

TurnResolver
   ├── _resolveChangeShield()  → met à jour PlayerState.shield
   ├── _resolveCharge()        → ajoute à PlayerState.charges
   ├── _resolveAttack()        → appelle DamageCalculator + PvResolver
   ├── _advanceTurn()          → passe au joueur suivant
   └── _updateAutoPlayCounter()

DamageCalculator
   └── calculate(drawn, charges, shield) → AttackResult
       ├── pierced: bool    (total attaque > bouclier)
       └── damage: int      (valeur des PV perdus)

PvResolver
   └── resolve(currentPv, damage, discard) → PvResolutionResult
       └── sélectionne combinaison ≤3 cartes de la défausse

AutoPlayResolver
   └── resolve(player, state) → GameAction
       ├── bouclier ≤ 6  → ChangeShield
       ├── ≥ 7 sans charges → Charge (cible le plus faible)
       └── ≥ 7 avec charges → Attack (cible le plus fort)
```
