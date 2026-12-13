import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Utilisateur actuellement connecté
  static User? get utilisateur => _auth.currentUser;

  static bool get estConnecte => utilisateur != null;

  static String? get uid => utilisateur?.uid;

  // Surveillance de la connexion
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Inscription d'un nouveau client
  static Future<User?> inscription({
    required String nom,
    required String email,
    required String telephone,
    required String motDePasse,
  }) async {
    final resultat = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: motDePasse,
    );

    final user = resultat.user;

    if (user != null) {
      await _db.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'nom': nom.trim(),
        'email': email.trim(),
        'telephone': telephone.trim(),
        'role': 'client',
        'dateCreation': FieldValue.serverTimestamp(),
      });

      await user.updateDisplayName(nom.trim());
    }

    return user;
  }

  // Connexion Firebase
  static Future<User?> connexion({
    required String email,
    required String motDePasse,
  }) async {
    final resultat = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: motDePasse,
    );

    return resultat.user;
  }

  // Récupération du profil Firestore
  static Future<Map<String, dynamic>?> obtenirProfil() async {
    final user = utilisateur;

    if (user == null) return null;

    final document = await _db.collection('users').doc(user.uid).get();

    return document.data();
  }

  // Récupération du rôle
  static Future<String?> obtenirRole() async {
    final profil = await obtenirProfil();

    return profil?['role'] as String?;
  }

  // Vérification du rôle
  static Future<bool> verifierRole(String role) async {
    final roleUtilisateur = await obtenirRole();

    return roleUtilisateur == role;
  }

  // Modification du profil
  static Future<void> modifierProfil({
    required String nom,
    required String telephone,
  }) async {
    final user = utilisateur;

    if (user == null) {
      throw Exception('Utilisateur non connecté.');
    }

    await _db.collection('users').doc(user.uid).update({
      'nom': nom.trim(),
      'telephone': telephone.trim(),
      'dateModification': FieldValue.serverTimestamp(),
    });

    await user.updateDisplayName(nom.trim());
  }

  // Réinitialisation du mot de passe
  static Future<void> motDePasseOublie(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // Vérification de l'adresse e-mail
  static Future<void> verifierEmail() async {
    await utilisateur?.sendEmailVerification();
  }

  // Déconnexion
  static Future<void> deconnexion() async {
    await _auth.signOut();
  }

  // Messages d'erreur en français
  static String messageErreur(Object erreur) {
    if (erreur is FirebaseAuthException) {
      switch (erreur.code) {
        case 'user-not-found':
          return 'Aucun compte trouvé.';

        case 'wrong-password':
        case 'invalid-credential':
          return 'E-mail ou mot de passe incorrect.';

        case 'email-already-in-use':
          return 'Cette adresse e-mail est déjà utilisée.';

        case 'invalid-email':
          return 'Adresse e-mail invalide.';

        case 'weak-password':
          return 'Le mot de passe est trop faible.';

        case 'user-disabled':
          return 'Ce compte est désactivé.';

        case 'too-many-requests':
          return 'Trop de tentatives. Réessayez plus tard.';

        case 'network-request-failed':
          return 'Vérifiez votre connexion Internet.';

        case 'operation-not-allowed':
          return 'Cette méthode de connexion est désactivée.';

        default:
          return 'Erreur d’authentification.';
      }
    }

    if (erreur is FirebaseException) {
      if (erreur.code == 'permission-denied') {
        return 'Accès refusé par les règles de sécurité.';
      }
    }

    return 'Une erreur est survenue.';
  }
}
