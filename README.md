# Le Bouclier

Jeu de cartes **politique et stratégique**, multijoueur (2–8 joueurs), tour par tour, en salons privés entre amis.

**Plateformes cibles :** iOS · Android · Windows
**Produit final :** online uniquement — pas de mode local en production
**Stack :** Flutter + Dart 3 · Riverpod · Firebase Auth anonyme · Cloud Firestore

---

## Table des matières

1. [Règles du jeu](#1-règles-du-jeu)
2. [Architecture technique](#2-architecture-technique)
3. [game_core — détail des modules](#3-game_core--détail-des-modules)
4. [app Flutter — détail des modules](#4-app-flutter--détail-des-modules)
5. [Roadmap](#5-roadmap)
6. [Commandes de développement](#6-commandes-de-développement)
7. [Hors scope V1](#7-hors-scope-v1)

---

## 1. Règles du jeu

### 1.1 Deck

52 cartes standard.
Valeurs : **A = 1**, 2–10 valeur face, **J = 11**, **D = 12**, **R = 13**.

---

### 1.2 Setup de la partie

Chaque joueur dispose de **4 emplacements** :
- **1 bouclier** — carte posée à l'horizontale (paysage), devant les PV
- **3 cartes PV** — cartes posées à la verticale (portrait)

**Distribution :**
1. En rotation, chaque joueur pioche **une carte à la fois** et la pose **face cachée** dans un slot libre
2. L'ordre de remplissage des slots : bouclier en premier, puis les 3 PV
3. Une fois que **tous les joueurs** ont rempli leurs 4 slots, toutes les cartes sont **retournées face visible simultanément**
4. Les **PV de départ** de chaque joueur = somme des valeurs de ses 3 cartes PV

---

### 1.3 Structure d'un tour

**Tour normal :**
> Annoncer l'action → Piocher une carte → Exécuter l'action

**Tour Berserk** (joueur avec PV total ≤ 2) :
> Piocher une carte → Voir la carte → Annoncer l'action → Exécuter l'action

Le Berserk donne un avantage informationnel : le joueur voit sa carte avant de choisir son action.

---

### 1.4 Les trois actions

#### Action 1 — Changer le bouclier

Cible : **soi-même ou n'importe quel autre joueur**.

- La carte piochée remplace le bouclier de la cible
- L'ancien bouclier part à la **défausse**

---

#### Action 2 — Attaquer

Cible : **un adversaire uniquement** (pas soi-même).

**Calcul de l'attaque :**
```
valeur d'attaque = valeur carte piochée + valeurs des charges choisies (0 à toutes)
```

Les charges choisies appartiennent à **l'attaquant** — c'est lui qui décide combien il en utilise.

**Résolution :**

| Condition | Résultat |
|---|---|
| attaque > bouclier cible | **Percé** → dégâts = attaque − bouclier → PV cible réduits → **charges de la CIBLE** défaussées |
| attaque ≤ bouclier cible | **Bloqué** → rien ne se passe |

Dans tous les cas :
- Les charges **utilisées par l'attaquant** → défausse (percé ou bloqué)
- Le **bouclier de la cible reste en place** (il n'est pas détruit par une attaque)

---

#### Action 3 — Poser une charge

Cible : **soi-même ou n'importe quel autre joueur**.

- La carte piochée est posée **face cachée** sur la cible
- Un joueur peut accumuler **plusieurs charges** (cumulable)
- Les charges appartiennent au joueur **sur qui elles sont posées**
- Ce joueur les utilisera dans ses propres attaques futures

---

### 1.5 Mise à jour des PV après dégâts

Après une attaque qui perce :

```
nouveau total PV = ancien total PV − dégâts
```

**Si nouveau total ≤ 0 :** joueur éliminé, toutes ses cartes vont à la défausse.

**Si nouveau total > 0 :** le jeu cherche dans la **pile de défausse** la combinaison **minimale** de cartes (1, 2 ou 3 cartes maximum) atteignant **exactement** ce nouveau total.

- Si une combinaison exacte existe → ces cartes deviennent les nouvelles cartes PV du joueur
- Si impossible exactement → on prend le maximum atteignable **sans dépasser** le total (le joueur finit avec moins de PV que calculé)
- Les **anciennes cartes PV** du joueur partent à la défausse

La pile de défausse n'est **pas consultable manuellement** par les joueurs — seule la logique du jeu l'utilise.

---

### 1.6 La pile de défausse

Reçoit au fil du jeu :
- Les anciens boucliers remplacés
- Les charges utilisées ou perdues (bouclier percé)
- Les anciennes cartes PV après recalcul des dégâts

Elle est la **source des nouvelles cartes PV** lors d'une réduction de points de vie.

---

### 1.7 Berserk

- Déclenché automatiquement quand le **total PV ≤ 2**
- Irréversible tant que la condition est vraie
- Effet : le joueur **pioche sa carte avant d'annoncer** son action (clairvoyance)
- Aucun bonus de dégâts supplémentaire

---

### 1.8 Détermination du premier joueur

Au lancement de la partie :
1. Un **vote de 20 secondes** s'ouvre
2. Chaque joueur doit voter pour **un autre joueur** (pas soi-même — obligatoire)
3. Si le timer expire sans vote validé, la **dernière case cochée** est prise en compte
4. Si aucune case cochée → **aléatoire**
5. Le joueur avec le **plus de votes** commence
6. En cas d'égalité → **aléatoire** parmi les ex-æquo

Ensuite l'ordre de jeu est **fixe**, sens horaire, selon les seats attribués au début.

---

### 1.9 Auto-play (joueur inactif)

Déclenché si un joueur ne joue pas dans les **30 secondes** de son tour.

| État du joueur | Action automatique |
|---|---|
| Bouclier ≤ 6 | Changer son propre bouclier |
| Bouclier ≥ 7, aucune charge | Poser une charge sur le joueur le plus faible (moins de PV ; non chargé en priorité ; égalité → aléatoire) |
| Bouclier ≥ 7, avec charge(s) | Attaquer le joueur avec le plus de PV |

**2 tours consécutifs** joués en auto-play → **kick** de la partie (élimination forcée).

---

### 1.10 Condition de victoire

Le **dernier joueur en vie** remporte la partie.

---

## 2. Architecture technique

### 2.1 Stack

| Composant | Technologie |
|---|---|
| UI multiplateforme | Flutter (Dart 3+) |
| State management | Riverpod 2.x (`NotifierProvider`, `StateProvider`) |
| Authentification | Firebase Auth anonyme (frictionless, pas de compte requis) |
| Base de données temps réel | Cloud Firestore |
| Sécurité | Firebase Security Rules + Local Emulator Suite |
| Moteur de règles | Dart pur (package `game_core`, zéro dépendance externe) |

### 2.2 Monorepo

```
le-bouclier/
├── app/                    # Application Flutter — UI, navigation, providers Riverpod
│   └── lib/
│       ├── main.dart
│       ├── providers/
│       ├── screens/
│       └── widgets/
│
└── packages/
    ├── game_core/          # Dart pur — moteur de règles (ZÉRO dépendance Flutter/Firebase)
    │   └── lib/src/
    │       ├── models/     # GameCard, PlayerState, MatchState, GameAction
    │       └── engine/     # RuleEngine, TurnResolver, DamageCalculator, PvResolver, ...
    │
    ├── game_models/        # (Lot 3) Modèles transport/sérialisation JSON Firestore
    └── game_backend/       # (Lot 3) Couche Firebase — Auth, repositories Firestore
```

### 2.3 Modèle Firestore (Lot 3+)

```
rooms/{roomId}
  ├── code: string               # Code d'invitation à 6 caractères
  ├── hostUid: string            # UID de l'hôte (seul à pouvoir démarrer)
  ├── status: 'lobby'|'playing'|'finished'
  ├── matchState: map            # Snapshot sérialisé de MatchState (JSON)
  ├── version: int               # Incrément pour les transactions optimistes
  └── createdAt: timestamp

rooms/{roomId}/players/{uid}
  ├── nickname: string
  ├── ready: bool
  └── seatIndex: int

rooms/{roomId}/messages/{messageId}
  ├── authorUid: string
  ├── text: string
  └── createdAt: timestamp
```

### 2.4 Principes impératifs

- **Aucune règle métier dans les widgets Flutter** — tout passe par `game_core`
- **`game_core` = Dart pur** — zéro import Flutter, zéro appel réseau
- **Toute écriture Firestore via repository dédié** dans `game_backend`
- **Actions critiques via transaction Firestore** — lire version → valider → écrire + incrémenter
- **Ne jamais mélanger modèle Firestore et modèle métier** — deux structures distinctes
- **Pattern immuable** — toute modification d'état retourne une nouvelle instance (`copyWith`)
- **Pattern action → état** — `RuleEngine` reçoit un état + une action, retourne un nouvel état

### 2.5 Sécurité V1

- Auth anonyme obligatoire avant d'accéder à une room
- Seul l'hôte peut démarrer la partie
- Seul le joueur actif peut committer un tour
- V1 = confiance raisonnable entre amis (client calcule l'état)
- V2 = backend autoritaire si compétitif/public

---

## 3. game_core — détail des modules

Package Dart pur (`packages/game_core/`). Aucune dépendance externe. Pattern : **action → nouvel état**.

### Modèles (`lib/src/models/`)

| Fichier | Contenu |
|---|---|
| `card.dart` | `GameCard(value, suit)`, enum `Suit`, `buildStandardDeck()` (52 cartes) |
| `player_state.dart` | `PlayerState` — uid, nickname, seat, pvCards, shield, charges, consecutiveAutoPlayTurns. Getters : `totalPv`, `shieldValue`, `isBerserk`, `isEliminated`, `hasCharge` |
| `match_state.dart` | `MatchState` — phase, players, deck, discardPile, activePlayerUid, turnNumber, voteState, winnerUid. Enum `MatchPhase` (setup/voting/playing/finished) |
| `game_action.dart` | Sealed class : `ChangeShieldAction(targetUid)`, `AttackAction(targetUid, chargesUsed)`, `ChargeAction(targetUid)` |

### Moteur (`lib/src/engine/`)

| Fichier | Rôle |
|---|---|
| `rule_engine.dart` | **Point d'entrée principal.** `createMatch`, `drawSetupCard`, `registerVote`, `resolveVotes`, `validateAction`, `resolveTurn`, `resolveAutoPlay`, `shouldKick`, `kickPlayer` |
| `turn_resolver.dart` | Résolution d'un tour complet pour les 3 types d'action. Gestion du bouclier percé, défausse, avance de tour en seat order |
| `damage_calculator.dart` | `calculate(drawnCard, usedCharges, target)` → `AttackResult(pierced, damage, attackValue, shieldValue)` |
| `pv_resolver.dart` | BFS exhaustif sur 1, 2, 3 cartes pour atteindre exactement le nouveau total PV. Fallback = maximum atteignable ≤ total |
| `auto_play_resolver.dart` | Logique auto-play avec RNG injectable (déterministe en tests) |
| `win_condition_checker.dart` | Vérifie si un seul joueur reste en vie |

### Tests (`test/`)

```
auto_play_resolver_test.dart
card_test.dart
damage_calculator_test.dart
player_state_test.dart
pv_resolver_test.dart
rule_engine_test.dart
```

---

## 4. app Flutter — détail des modules

### Providers (`lib/providers/`)

**`game_provider.dart`**

```dart
// État de la partie
final gameProvider = NotifierProvider<GameNotifier, MatchState?>(GameNotifier.new);

// Carte piochée en cours de tour, en attente d'une action
final pendingCardProvider = StateProvider<GameCard?>((ref) => null);
```

`GameNotifier` expose :
- `startGame(List<String> playerNames)` — crée la partie, distribue les 4 cartes par joueur, détermine le premier joueur
- `beginTurn()` — tire la carte du deck, la stocke dans `pendingCardProvider` (appelé par la UI après l'animation de pioche)
- `commitAction(GameAction action)` — joue l'action avec la carte stockée, vide `pendingCardProvider` (appelé après l'animation de jeu)
- `resetGame()` — remet tout à zéro

**Pattern clé :** `beginTurn()` et `commitAction()` sont séparés pour que la UI contrôle le timing des animations entre les deux appels.

---

### Écrans (`lib/screens/`)

| Fichier | Rôle |
|---|---|
| `home_screen.dart` | Inputs pour 2–8 noms de joueurs, bouton Lancer la partie |
| `game_screen.dart` | Écran principal : table, animations, panneau d'action |
| `game_over_screen.dart` | Affiche le gagnant et ses PV restants, bouton Rejouer |

---

### Widgets (`lib/widgets/`)

**`card_widget.dart`**
- `CardWidget(card, width)` — portrait (width × width×1.4), valeur + symbole couleur
- `ShieldCardWidget(card, width)` — paysage (width×1.4 × width), dimensions inversées pour le bouclier horizontal
- `FaceDownCardWidget(width)` — face cachée avec "?"

**`player_zone.dart`**
- Affiche l'état complet d'un joueur : nom, badge JOUE/BERSERK, bouclier centré, ligne cartes PV + charges
- `compact: true` pour les adversaires (cartes petites), `compact: false` pour le joueur actif
- `pendingCard` : affiche la carte piochée du tour avec un contour orange (face cachée, ou face visible si berserk)

**`table_layout.dart`**
- Structure en `Column` : zone table (Expanded) + zone joueur actif (hauteur contrainte, max 540px, centrée)
- Adversaires positionnés sur une ellipse trigonométrique (angles de π à 0, passant par π/2 en haut = face au joueur actif)
- `ClipRect` sur la zone table pour éviter les débordements
- Y des adversaires clampé à 56px minimum pour ne pas chevaucher le header
- `GlobalKey` sur `_DeckPile` et sur la zone joueur actif → utilisés pour calculer les positions réelles des animations

---

### Système d'animation (`game_screen.dart`)

La `SafeArea` contient un `Stack` racine (`_stackKey`) sur lequel flottent les overlays.

**Animation pioche** (`_DrawCardOverlay`) :
- Durée : 3 secondes, `Curves.easeInOut`
- Lit les positions réelles du deck (`_deckKey`) et de la zone joueur (`_activeZoneKey`) **à chaque frame** via `GlobalKey → findRenderObject()` — garanti correct même après redimensionnement
- Carte face cachée glisse du centre du deck → zone cartes PV du joueur actif
- Fade out sur les 15 derniers %
- Fin d'animation → `beginTurn()` appelé → carte dans `pendingCardProvider`

**Animation jeu** (`_PlayCardOverlay`) :
- Durée : 500ms, `Curves.easeIn`
- Carte face visible part de la zone joueur actif, vole en direction de la cible
- Direction calculée via `cos(angle) / sin(angle)` de l'ellipse selon le seat de la cible
- Fade out sur les 35 derniers %
- Fin d'animation → `commitAction()` appelé

**Bandeau de statut** (header) :
- Pendant 3 secondes après une action : "Joueur X attaque Joueur Y avec 2 charges" en orange
- `AnimatedSwitcher` entre le message d'action et "Joueur X joue"

**Panneau d'action** (`_ActionPanel`) — 3 états sans chevauchement via `AnimatedSwitcher` :
1. **idle** : 3 boutons Bouclier / Charge / Attaque
2. **selecting** : bouton actif surligné + instruction de sélection de cible + Annuler
3. **confirming** : chip action → nom de la cible + sélecteur de charges (si attaque) + Confirmer / Annuler

Les boutons d'action sont **désactivés** pendant les animations (`actionsEnabled = pendingCard != null && !_playVisible`).

---

## 5. Roadmap

| Lot | Contenu | État |
|---|---|---|
| **Lot 0** | Règles officielles du jeu | ✅ Terminé |
| **Lot 1** | Package `game_core` + suite de tests unitaires | ✅ Terminé |
| **Lot 2** | Prototype Flutter hot-seat (validation visuelle des règles) | ⏳ En cours |
| **Lot 3** | Lobby online — Auth, create/join room, chat, ready/start | 🔜 À faire |
| **Lot 4** | Partie online synchronisée — Firestore, transactions | 🔜 À faire |
| **Lot 5** | Solidification — security rules, reconnexion, builds stores | 🔜 À faire |

### Lot 2 — détail des finitions restantes
- Valider visuellement le flux complet : pioche → sélection d'action → animation jeu vers cible → tour suivant
- Vérifier l'animation pioche sur toutes les tailles de fenêtre (GlobalKey positions)
- La phase de setup (distribution des cartes) n'a pas d'écran dédié pour le prototype — acceptable pour le hot-seat

### Lot 3 — détail

**Nouveau package `game_backend` :**
```
packages/game_backend/lib/
  auth/
    auth_service.dart         # Firebase Auth anonyme, getOrCreateUid
  repositories/
    room_repository.dart      # CRUD rooms, joinRoom (transaction), streamRoom
    message_repository.dart   # Stream messages chat
  models/
    room_model.dart           # Modèle Firestore ≠ modèle métier
```

**Nouveaux écrans dans `app` :**
- Accueil online : Créer salon / Rejoindre par code à 6 caractères
- Salon : code visible + copier, liste des joueurs avec statut prêt, chat temps réel, bouton Lancer (hôte uniquement)

**Transition Lot 2 → Lot 3 :**
- `home_screen.dart` remplacé par l'accueil online
- `game_provider.dart` étendu pour écouter le stream Firestore

### Lot 4 — détail

- `matchState` sérialisé en JSON dans `rooms/{roomId}.matchState`
- Chaque tour joué = transaction Firestore : lire version → valider action via `game_core` → écrire nouvel état + incrémenter version
- Provider Riverpod écoute `rooms/{roomId}` en stream → hydrate `gameProvider`
- Reconnexion : si uid présent dans la room → rejoindre automatiquement

### Lot 5 — détail

- Security Rules Firestore complètes, testées sur Local Emulator Suite
- Gestion reconnexion robuste (player présent mais déconnecté)
- Builds iOS App Store + Google Play + Windows
- Tests d'intégration de bout en bout sur émulateur

---

## 6. Commandes de développement

```bash
# Lancer le prototype hot-seat (Windows)
cd app
flutter run -d windows

# Build release Windows
cd app
flutter build windows

# Lancer les tests unitaires du moteur de règles
cd packages/game_core
dart test

# Vérifier l'analyse statique
cd app
flutter analyze

cd packages/game_core
dart analyze
```

---

## 7. Hors scope V1

Les éléments suivants sont **explicitement exclus** de la V1 :

- Mode local / hot-seat dans le produit final (le prototype hot-seat est temporaire et sera retiré)
- Matchmaking public (seulement salons privés par code)
- Classement, statistiques, profils
- Boutique, collection de cartes, cosmétiques
- Backend autoritaire / anti-triche fort (prévu V2 si usage public)
- Spectateurs, replay, historique de parties
- Notifications push
