import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const Color vert = Color(0xFF087C4B);
  static const Color fond = Color(0xFFF5F7F5);

  final formKey = GlobalKey<FormState>();

  final nomController = TextEditingController();
  final prenomController = TextEditingController();
  final emailController = TextEditingController();
  final telephoneController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmationController = TextEditingController();

  bool cacherPassword = true;
  bool cacherConfirmation = true;
  bool chargement = false;

  @override
  void dispose() {
    nomController.dispose();
    prenomController.dispose();
    emailController.dispose();
    telephoneController.dispose();
    passwordController.dispose();
    confirmationController.dispose();
    super.dispose();
  }

  void afficherMessage(String message, {bool succes = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: succes ? vert : Colors.red,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
      ),
    );
  }

  String messageErreur(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Cette adresse e-mail est déjà utilisée.';

      case 'invalid-email':
        return 'Adresse e-mail invalide.';

      case 'weak-password':
        return 'Le mot de passe est trop faible.';

      case 'operation-not-allowed':
        return 'Inscription non activée dans Firebase.';

      case 'network-request-failed':
        return 'Vérifiez votre connexion Internet.';

      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez plus tard.';

      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Adresse e-mail ou mot de passe incorrect.';

      default:
        return 'Erreur Firebase : ${e.code}';
    }
  }

  Future<void> inscription() async {
    if (chargement) return;

    if (!formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final nom = nomController.text.trim();
    final prenom = prenomController.text.trim();
    final email = emailController.text.trim();
    final telephone = telephoneController.text.trim();
    final password = passwordController.text;

    setState(() {
      chargement = true;
    });

    User? utilisateur;
    bool profilCree = false;

    try {
      // =====================================
      // CREATION DU COMPTE FIREBASE
      // =====================================

      final resultat = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      utilisateur = resultat.user;

      if (utilisateur == null) {
        throw Exception('Création du compte impossible.');
      }

      // =====================================
      // CREATION DU PROFIL FIRESTORE
      // =====================================

      final document = FirebaseFirestore.instance
          .collection('users')
          .doc(utilisateur.uid);

      await document.set({
        'uid': utilisateur.uid,
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'telephone': telephone,
        'adresse': '',
        'role': 'client',
        'dateCreation': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      profilCree = true;

      // =====================================
      // NOM DU CLIENT
      // =====================================

      await utilisateur.updateDisplayName('$prenom $nom');

      // =====================================
      // ENVOI EMAIL DE CONFIRMATION
      // =====================================

      bool emailEnvoye = false;

      try {
        await FirebaseAuth.instance.setLanguageCode('fr');

        await utilisateur.sendEmailVerification();

        emailEnvoye = true;

        debugPrint('DZDS : e-mail de vérification envoyé.');
      } on FirebaseAuthException catch (e) {
        debugPrint('DZDS vérification : ${e.code}');
      } catch (e) {
        debugPrint('DZDS erreur envoi e-mail : $e');
      }

      // =====================================
      // DECONNEXION
      // =====================================

      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      // =====================================
      // MESSAGE DE CONFIRMATION
      // =====================================

      await showDialog<void>(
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
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: const Icon(
                    Icons.check_circle_outline,
                    color: vert,
                    size: 55,
                  ),
                ),

                const SizedBox(height: 18),

                const Text(
                  'Compte créé !',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: vert, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Bienvenue $prenom sur DZDS !',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 15),

                Icon(
                  emailEnvoye
                      ? Icons.mark_email_read_outlined
                      : Icons.info_outline,
                  size: 45,
                  color: vert,
                ),

                const SizedBox(height: 15),

                Text(
                  emailEnvoye ? 'Un e-mail de confirmation a été envoyé à :' : 'Votre compte est créé, mais l’envoi de l’e-mail a échoué.',
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 10),

                Text(
                  email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: vert,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 15),

                Text(
                  emailEnvoye
                      ? 'Ouvrez votre boîte e-mail et cliquez sur le lien de vérification. Vérifiez également les courriers indésirables.'
                      : 'Vous pourrez demander un nouvel e-mail de vérification.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey, fontSize: 14),
                ),
              ],
            ),
            actions: [
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: vert,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Retour à la connexion',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      debugPrint('DZDS Authentication : ${e.code}');

      if (profilCree) {
        await FirebaseAuth.instance.signOut();

        afficherMessage(
          'Compte créé. Veuillez vous reconnecter.',
          succes: true,
        );
      } else {
        afficherMessage(messageErreur(e));
      }
    } on FirebaseException catch (e) {
      debugPrint('DZDS Firestore : ${e.code}');

      bool nettoyageReussi = true;

      if (utilisateur != null && !profilCree) {
        try {
          await utilisateur.delete();
        } catch (_) {
          nettoyageReussi = false;
        }
      }

      await FirebaseAuth.instance.signOut();

      if (profilCree) {
        afficherMessage(
          'Compte créé. Veuillez vous reconnecter.',
          succes: true,
        );
      } else if (!nettoyageReussi) {
        afficherMessage('Compte créé, mais profil incomplet : ${e.code}');
      } else {
        afficherMessage('Erreur Firestore : ${e.code}');
      }
    } catch (e) {
      debugPrint('DZDS inscription : $e');

      if (utilisateur != null && !profilCree) {
        try {
          await utilisateur.delete();
        } catch (_) {
          debugPrint('Impossible de supprimer le compte incomplet.');
        }
      }

      await FirebaseAuth.instance.signOut();

      afficherMessage(
        profilCree
            ? 'Compte créé. Veuillez vous reconnecter.'
            : 'Inscription impossible. Réessayez.',
      );
    } finally {
      if (mounted) {
        setState(() {
          chargement = false;
        });
      }
    }
  }

  // =====================================
  // RENVOYER EMAIL DE VERIFICATION
  // =====================================

  Future<void> renvoyerVerification() async {
    if (chargement) return;

    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      afficherMessage('Saisissez votre adresse e-mail et votre mot de passe.');

      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      chargement = true;
    });

    bool sessionOuverte = false;

    try {
      final resultat = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      sessionOuverte = true;

      final utilisateur = resultat.user;

      if (utilisateur == null) {
        afficherMessage('Compte introuvable.');

        return;
      }

      await utilisateur.reload();

      final utilisateurActualise = FirebaseAuth.instance.currentUser;

      if (utilisateurActualise == null) {
        afficherMessage('Session indisponible.');

        return;
      }

      if (utilisateurActualise.emailVerified) {
        afficherMessage(
          'Votre adresse e-mail est déjà vérifiée.',
          succes: true,
        );

        return;
      }

      await FirebaseAuth.instance.setLanguageCode('fr');

      await utilisateurActualise.sendEmailVerification();

      afficherMessage(
        'Un nouvel e-mail de vérification a été envoyé.',
        succes: true,
      );
    } on FirebaseAuthException catch (e) {
      afficherMessage(messageErreur(e));
    } catch (e) {
      debugPrint('DZDS renvoi vérification : $e');

      afficherMessage('Impossible de renvoyer le message.');
    } finally {
      try {
        if (sessionOuverte) {
          await FirebaseAuth.instance.signOut();
        }
      } finally {
        if (mounted) {
          setState(() {
            chargement = false;
          });
        }
      }
    }
  }

  // =====================================
  // DECORATION DES CHAMPS
  // =====================================

  InputDecoration decoration(
    String label,
    IconData icone, {
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icone, color: vert),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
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

  Widget champ({
    required TextEditingController controller,
    required String label,
    required IconData icone,
    TextInputType clavier = TextInputType.text,
    String? Function(String?)? validation,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !chargement,
      keyboardType: clavier,
      decoration: decoration(label, icone),
      validator:
          validation ??
          (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Ce champ est obligatoire.';
            }

            return null;
          },
    );
  }

  // =====================================
  // INTERFACE INSCRIPTION
  // =====================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fond,
      appBar: AppBar(
        backgroundColor: fond,
        title: const Text('Inscription DZDS'),
        centerTitle: true,
      ),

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
                    // LOGO

                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: vert,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: const Icon(
                        Icons.person_add_alt_1,
                        size: 48,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'Créer un compte',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: vert,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Rejoignez la communauté DZDS',
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.grey.shade600,
                      ),
                    ),

                    const SizedBox(height: 30),

                    // NOM
                    champ(
                      controller: nomController,
                      label: 'Nom',
                      icone: Icons.person_outline,
                    ),

                    const SizedBox(height: 15),

                    // PRENOM
                    champ(
                      controller: prenomController,
                      label: 'Prénom',
                      icone: Icons.person_outline,
                    ),

                    const SizedBox(height: 15),

                    // EMAIL
                    champ(
                      controller: emailController,
                      label: 'Adresse e-mail',
                      icone: Icons.email_outlined,
                      clavier: TextInputType.emailAddress,
                      validation: (value) {
                        final email = value?.trim() ?? '';

                        if (email.isEmpty) {
                          return 'Saisissez votre e-mail.';
                        }

                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(email)) {
                          return 'Adresse e-mail invalide.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 15),

                    // TELEPHONE
                    champ(
                      controller: telephoneController,
                      label: 'Numéro de téléphone',
                      icone: Icons.phone_outlined,
                      clavier: TextInputType.phone,
                      validation: (value) {
                        final numero = value?.trim() ?? '';

                        if (numero.isEmpty) {
                          return 'Saisissez votre téléphone.';
                        }

                        final chiffres = numero.replaceAll(RegExp(r'\D'), '');

                        if (chiffres.length < 8 || chiffres.length > 15) {
                          return 'Numéro de téléphone invalide.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 15),

                    // MOT DE PASSE
                    TextFormField(
                      controller: passwordController,
                      enabled: !chargement,
                      obscureText: cacherPassword,
                      decoration: decoration(
                        'Mot de passe',
                        Icons.lock_outline,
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
                        if (value == null || value.length < 8) {
                          return 'Minimum 8 caractères.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 15),

                    // CONFIRMATION MOT DE PASSE
                    TextFormField(
                      controller: confirmationController,
                      enabled: !chargement,
                      obscureText: cacherConfirmation,
                      decoration: decoration(
                        'Confirmer le mot de passe',
                        Icons.lock_outline,
                        suffixIcon: IconButton(
                          icon: Icon(
                            cacherConfirmation
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setState(() {
                              cacherConfirmation = !cacherConfirmation;
                            });
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value != passwordController.text) {
                          return 'Les mots de passe sont différents.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 25),

                    // BOUTON INSCRIPTION
                    SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: ElevatedButton(
                        onPressed: chargement ? null : inscription,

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
                            : const Text(
                                'Créer mon compte',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // RENVOYER EMAIL
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: chargement ? null : renvoyerVerification,

                        icon: const Icon(
                          Icons.mark_email_unread_outlined,
                          color: vert,
                        ),

                        label: const Text(
                          'Renvoyer l’e-mail de confirmation',
                          style: TextStyle(
                            color: vert,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: vert),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // RETOUR CONNEXION
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,

                      children: [
                        const Text('Déjà inscrit ?'),

                        TextButton(
                          onPressed: chargement
                              ? null
                              : () => Navigator.pop(context),

                          child: const Text(
                            'Se connecter',
                            style: TextStyle(
                              color: vert,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // INFORMATION VERIFICATION
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(15),
                      ),

                      child: const Row(
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            color: vert,
                            size: 30,
                          ),

                          SizedBox(width: 12),

                          Expanded(
                            child: Text(
                              'Vos identifiants sont protégés par Firebase Authentication. Un e-mail de vérification vous sera envoyé après votre inscription.',
                              style: TextStyle(color: vert),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 25),

                    const Text(
                      '© 2026 DZDS',
                      style: TextStyle(color: Colors.grey),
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
