# DZDS - Application mobile de livraison

## Présentation du projet

DZDS est une application mobile de livraison destinée
au marché algérien, développée avec Flutter, Dart et Firebase.

L'application met en relation les clients, les commerçants,
les livreurs et les administrateurs.

## Auteur

- Nom : Ahcene Nekali
- Établissement : Collège Boréal
- Programme : Techniques des systèmes informatiques
- Projet : Développement d'applications mobiles
- Version : 1.0.0

## Objectifs du projet

- Faciliter les commandes en ligne.
- Simplifier la gestion des livraisons.
- Centraliser la gestion des commandes.
- Proposer une interface moderne et intuitive.
- Sécuriser l'accès aux espaces utilisateurs.

## Technologies utilisées

- Flutter
- Dart
- Firebase Authentication
- Cloud Firestore
- Git
- GitHub
- Visual Studio Code
- Android Studio

## Fonctionnalités

### Espace client

- Inscription et connexion.
- Réinitialisation du mot de passe.
- Consultation des produits.
- Gestion du panier.
- Choix du mode de paiement.
- Suivi des commandes.
- Historique des commandes.
- Modification du profil.

### Espace commerçant

- Tableau de bord.
- Gestion des produits.
- Réception des commandes.
- Acceptation des commandes.
- Gestion de la préparation.
- Consultation des statistiques.

### Espace livreur

- Tableau de bord.
- Gestion de la disponibilité.
- Consultation des commandes disponibles.
- Acceptation des livraisons.
- Confirmation de livraison.
- Historique des livraisons.
- Consultation des gains.

### Espace administrateur

- Tableau de bord général.
- Supervision des commandes.
- Consultation des statistiques.
- Suivi des activités des utilisateurs.

## Architecture du projet

```text
DZDS/
├── android/
├── ios/
├── lib/
│   ├── models/
│   ├── screens/
│   │   ├── admin_screen.dart
│   │   ├── cart_screen.dart
│   │   ├── detail_screen.dart
│   │   ├── driver_screen.dart
│   │   ├── forgot_password_screen.dart
│   │   ├── history_screen.dart
│   │   ├── home_screen.dart
│   │   ├── login_screen.dart
│   │   ├── merchant_screen.dart
│   │   ├── payment_screen.dart
│   │   ├── profile_screen.dart
│   │   ├── register_screen.dart
│   │   └── tracking_screen.dart
│   ├── services/
│   │   ├── auth_service.dart
│   │   └── order_service.dart
│   ├── widgets/
│   ├── firebase_options.dart
│   └── main.dart
├── test/
├── web/
├── pubspec.yaml
└── README.md
```

## Installation

### Prérequis

- Flutter SDK
- Git
- Android Studio ou Visual Studio Code
- Un émulateur ou un appareil Android
- Une configuration Firebase valide

### Cloner le projet

```bash
git clone https://github.com/hsisoubob-lab/DZDS.git
cd DZDS
```

### Installer les dépendances

```bash
flutter pub get
```

### Vérifier le code

```bash
flutter analyze
```

### Lancer l'application

```bash
flutter run
```

### Lancer la version Web

```bash
flutter run -d chrome
```

### Générer un fichier APK

```bash
flutter build apk --release
```

## Cycle de vie des commandes

1. Commande confirmée.
2. Commande en préparation.
3. Commande prête.
4. Commande en livraison.
5. Commande livrée.

Une commande peut également être annulée selon son statut.

## Sécurité

Le projet utilise Firebase Authentication pour
l'authentification des utilisateurs.

Les espaces utilisateurs sont organisés selon quatre rôles :

- Client
- Commerçant
- Livreur
- Administrateur

Les règles Cloud Firestore doivent limiter les accès
aux données selon les autorisations de chaque utilisateur.

Les mots de passe et les clés privées ne doivent jamais
être publiés dans le dépôt GitHub.

## Tests et validation

Les vérifications recommandées sont :

- Test de connexion.
- Test d'inscription.
- Test de réinitialisation du mot de passe.
- Test du panier.
- Test de création de commande.
- Test du suivi de livraison.
- Test des autorisations utilisateurs.
- Analyse statique du code Flutter.

```bash
flutter test
flutter analyze
```

## Améliorations futures

- Géolocalisation GPS en temps réel.
- Intégration de Google Maps.
- Notifications push.
- Paiement électronique sécurisé.
- Système de notation des livreurs.
- Gestion des promotions.
- Assistance client.
- Support multilingue.

## Gestion des versions

Git et GitHub sont utilisés pour assurer le suivi
des modifications et la gestion du code source.

## Conclusion

DZDS est un projet académique de développement mobile
qui vise à proposer une solution numérique de gestion
des commandes et des livraisons en Algérie.

## Développeur

Ahcene Nekali

Collège Boréal - Toronto

Projet académique 2026.