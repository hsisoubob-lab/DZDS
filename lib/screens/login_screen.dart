import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'home_screen.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';
import 'admin_screen.dart';
import 'driver_screen.dart';
import 'merchant_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color vert = Color(0xFF087C4B);
  static const Color fond = Color(0xFFF5F7F5);

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  bool cacherPassword = true;
  bool chargement = false;

  String role = 'Client';

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void afficherMessage(String message, {bool succes = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: succes ? vert : Colors.red.shade700,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  // ==========================================
  // GESTION DES ROLES FIREBASE
  // ==========================================

  String normaliserRole(dynamic valeur) {
    final texte = (valeur ?? '').toString().toLowerCase().trim();

    switch (texte) {
      case 'admin':
      case 'administrateur':
        return 'admin';

      case 'livreur':
      case 'driver':
        return 'driver';

      case 'commercant':
      case 'commerçant':
      case 'merchant':
        return 'merchant';

      case 'client':
        return 'client';

      default:
        return '';
    }
  }

  String obtenirRoleAttendu() {
    switch (role) {
      case 'Administrateur':
        return 'admin';

      case 'Livreur':
        return 'driver';

      case 'Commerçant':
        return 'merchant';

      default:
        return 'client';
    }
  }

  // ==========================================
  // GESTION DES ERREURS
  // ==========================================

  String messageErreur(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Adresse e-mail invalide.';

      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Adresse e-mail ou mot de passe incorrect.';

      case 'user-disabled':
        return 'Votre compte a été désactivé.';

      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez plus tard.';

      case 'network-request-failed':
        return 'Vérifiez votre connexion Internet.';

      case 'operation-not-allowed':
        return 'Cette opération est désactivée dans Firebase.';

      default:
        return 'Erreur Firebase : ${e.code}';
    }
  }

  // ==========================================
  // FENETRE DE VERIFICATION EMAIL
  // ==========================================

  Future<void> afficherVerification(User utilisateur) async {
    if (!mounted) return;

    final renvoyer = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Column(
            children: [
              Container(
                width: 85,
                height: 85,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(45),
                ),
                child: const Icon(
                  Icons.mark_email_unread_outlined,
                  color: vert,
                  size: 48,
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                'Vérifiez votre e-mail',
                textAlign: TextAlign.center,
                style: TextStyle(color: vert, fontWeight: FontWeight.bold),
              ),
            ],
          ),

          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Votre adresse e-mail doit être confirmée avant de vous connecter à DZDS.',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 15),

              Text(
                utilisateur.email ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: vert,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 15),

              const Text(
                'Consultez votre boîte de réception et vos courriers indésirables.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),

          actions: [
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                icon: const Icon(Icons.email_outlined),
                label: const Text('Renvoyer le lien'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: vert,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text(
                  'Retour à la connexion',
                  style: TextStyle(color: vert),
                ),
              ),
            ),
          ],
        );
      },
    );

    if (renvoyer == true) {
      try {
        await FirebaseAuth.instance.setLanguageCode('fr');

        await utilisateur.sendEmailVerification();

        afficherMessage(
          'Un nouvel e-mail de confirmation a été envoyé.',
          succes: true,
        );
      } on FirebaseAuthException catch (e) {
        afficherMessage(messageErreur(e));
      }
    }
  }

  // ==========================================
  // CONNEXION FIREBASE
  // ==========================================

  Future<void> connexion() async {
    if (chargement) return;
    if (!formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      chargement = true;
    });

    bool connexionAutorisee = false;

    try {
      final resultat = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      final utilisateur = resultat.user;

      if (utilisateur == null) {
        afficherMessage('Utilisateur introuvable.');
        return;
      }

      // Actualisation du statut de verification.

      await utilisateur.reload();

      final utilisateurActualise = FirebaseAuth.instance.currentUser;

      if (utilisateurActualise == null) {
        afficherMessage('Session indisponible.');
        return;
      }

      // Actualisation du jeton Firebase.

      await utilisateurActualise.getIdToken(true);

      // Recuperation du profil Firestore.

      final document = await FirebaseFirestore.instance
          .collection('users')
          .doc(utilisateurActualise.uid)
          .get();

      if (!document.exists) {
        afficherMessage('Profil introuvable. Contactez le support DZDS.');
        return;
      }

      final donnees = document.data()!;

      final roleFirebase = normaliserRole(donnees['role']);

      final roleAttendu = obtenirRoleAttendu();

      // Verification du statut du compte.

      if (donnees['active'] == false) {
        afficherMessage('Votre compte est désactivé.');
        return;
      }

      // Verification des autorisations.

      if (roleFirebase.isEmpty || roleFirebase != roleAttendu) {
        afficherMessage(
          'Votre compte ne possède pas les droits pour cet espace.',
        );
        return;
      }

      // Verification obligatoire pour les clients.

      if (roleFirebase == 'client' && !utilisateurActualise.emailVerified) {
        await afficherVerification(utilisateurActualise);
        return;
      }

      // Redirection selon le role.

      Widget destination;

      switch (roleFirebase) {
        case 'admin':
          destination = const AdminScreen();
          break;

        case 'driver':
          destination = const DriverScreen();
          break;

        case 'merchant':
          destination = const MerchantScreen();
          break;

        case 'client':
          destination = const HomeScreen();
          break;

        default:
          afficherMessage('Rôle utilisateur non autorisé.');
          return;
      }

      if (!mounted) return;

      connexionAutorisee = true;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => destination),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      debugPrint('DZDS Authentication : ${e.code}');

      afficherMessage(messageErreur(e));
    } on FirebaseException catch (e) {
      debugPrint('DZDS Firestore : ${e.code}');

      afficherMessage('Erreur Firestore : ${e.code}');
    } catch (e) {
      debugPrint('DZDS connexion : $e');

      afficherMessage('Erreur de connexion. Vérifiez votre profil Firebase.');
    } finally {
      if (!connexionAutorisee) {
        try {
          await FirebaseAuth.instance.signOut();
        } catch (e) {
          debugPrint('DZDS déconnexion : $e');
        }
      }

      if (mounted) {
        setState(() {
          chargement = false;
        });
      }
    }
  }

  // ==========================================
  // CARTES DE SELECTION DU ROLE
  // ==========================================

  Widget carteRole(String titre, IconData icone) {
    final selectionne = role == titre;

    return InkWell(
      borderRadius: BorderRadius.circular(18),

      onTap: chargement
          ? null
          : () {
              setState(() {
                role = titre;
              });
            },

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),

        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),

        decoration: BoxDecoration(
          color: selectionne ? vert : Colors.white,

          borderRadius: BorderRadius.circular(18),

          border: Border.all(color: selectionne ? vert : Colors.grey.shade300),
        ),

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Icon(icone, size: 34, color: selectionne ? Colors.white : vert),

            const SizedBox(height: 10),

            Text(
              titre,
              textAlign: TextAlign.center,

              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: selectionne ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // DECORATION DES CHAMPS
  // ==========================================

  InputDecoration decoration({
    required String label,
    required IconData icone,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,

      prefixIcon: Icon(icone, color: vert),

      suffixIcon: suffixIcon,

      filled: true,
      fillColor: Colors.white,

      contentPadding: const EdgeInsets.symmetric(vertical: 19, horizontal: 16),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: vert, width: 2),
      ),
    );
  }

  // ==========================================
  // INTERFACE DE CONNEXION
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fond,

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 550),

              child: Form(
                key: formKey,

                child: Column(
                  children: [
                    // LOGO DZDS

                    Container(
                      width: 95,
                      height: 95,

                      decoration: BoxDecoration(
                        color: vert,
                        borderRadius: BorderRadius.circular(26),
                      ),

                      child: const Icon(
                        Icons.delivery_dining,
                        color: Colors.white,
                        size: 58,
                      ),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'DZDS',

                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        color: vert,
                        letterSpacing: 3,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      'Votre livraison, notre priorité',

                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.grey.shade600,
                      ),
                    ),

                    const SizedBox(height: 30),

                    const Text(
                      'Bienvenue !',

                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Choisissez votre espace de connexion',

                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ESPACES CLIENT ET LIVREUR
                    Row(
                      children: [
                        Expanded(
                          child: carteRole('Client', Icons.person_outline),
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: carteRole('Livreur', Icons.delivery_dining),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // ESPACES COMMERCE ET ADMIN
                    Row(
                      children: [
                        Expanded(
                          child: carteRole('Commerçant', Icons.storefront),
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: carteRole(
                            'Administrateur',
                            Icons.admin_panel_settings,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // ADRESSE EMAIL
                    TextFormField(
                      controller: emailController,
                      enabled: !chargement,

                      keyboardType: TextInputType.emailAddress,

                      textInputAction: TextInputAction.next,

                      autofillHints: const [AutofillHints.email],

                      decoration: decoration(
                        label: 'Adresse e-mail',
                        icone: Icons.email_outlined,
                      ),

                      validator: (value) {
                        final email = value?.trim() ?? '';

                        if (email.isEmpty) {
                          return 'Saisissez votre adresse e-mail.';
                        }

                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(email)) {
                          return 'Adresse e-mail invalide.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // MOT DE PASSE
                    TextFormField(
                      controller: passwordController,
                      enabled: !chargement,
                      obscureText: cacherPassword,

                      textInputAction: TextInputAction.done,

                      autofillHints: const [AutofillHints.password],

                      onFieldSubmitted: (_) {
                        connexion();
                      },

                      decoration: decoration(
                        label: 'Mot de passe',
                        icone: Icons.lock_outline,

                        suffixIcon: IconButton(
                          icon: Icon(
                            cacherPassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),

                          onPressed: () {
                            setState(() {
                              cacherPassword = !cacherPassword;
                            });
                          },
                        ),
                      ),

                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Saisissez votre mot de passe.';
                        }

                        if (value.length < 6) {
                          return 'Minimum 6 caractères.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 8),

                    // MOT DE PASSE OUBLIE
                    Align(
                      alignment: Alignment.centerRight,

                      child: TextButton(
                        onPressed: chargement
                            ? null
                            : () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const ForgotPasswordScreen(),
                                  ),
                                );
                              },

                        child: const Text(
                          'Mot de passe oublié ?',

                          style: TextStyle(
                            color: vert,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // BOUTON CONNEXION
                    SizedBox(
                      width: double.infinity,
                      height: 58,

                      child: ElevatedButton(
                        onPressed: chargement ? null : connexion,

                        style: ElevatedButton.styleFrom(
                          backgroundColor: vert,
                          foregroundColor: Colors.white,

                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),

                        child: chargement
                            ? const SizedBox(
                                width: 25,
                                height: 25,

                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 3,
                                ),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,

                                children: [
                                  Text(
                                    'Se connecter',

                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),

                                  SizedBox(width: 12),

                                  Icon(Icons.arrow_forward),
                                ],
                              ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // INSCRIPTION
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,

                      children: [
                        const Text('Pas encore de compte ?'),

                        TextButton(
                          onPressed: chargement
                              ? null
                              : () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const RegisterScreen(),
                                    ),
                                  );
                                },

                          child: const Text(
                            "S'inscrire",

                            style: TextStyle(
                              color: vert,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // INFORMATION SECURITE
                    Container(
                      padding: const EdgeInsets.all(14),

                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),

                        borderRadius: BorderRadius.circular(14),
                      ),

                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,

                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            color: vert,
                            size: 24,
                          ),

                          SizedBox(width: 10),

                          Flexible(
                            child: Text(
                              'Connexion sécurisée Firebase et vérification de votre adresse e-mail.',

                              style: TextStyle(
                                color: vert,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    Text(
                      '© 2026 DZDS - Tous droits réservés',

                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
