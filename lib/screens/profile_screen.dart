import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'login_screen.dart';
import 'history_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color vert = Color(0xFF087C4B);

  final formKey = GlobalKey<FormState>();

  final nomController = TextEditingController();
  final prenomController = TextEditingController();
  final emailController = TextEditingController();
  final telephoneController = TextEditingController();
  final adresseController = TextEditingController();

  final FirebaseAuth auth = FirebaseAuth.instance;
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  bool chargement = true;
  bool enregistrement = false;
  bool deconnexionEnCours = false;
  bool profilDisponible = false;

  String role = '';
  String uid = '';
  String erreur = '';

  @override
  void initState() {
    super.initState();
    chargerProfil();
  }

  String get roleAffiche {
    switch (role.toLowerCase()) {
      case 'admin':
        return 'Administrateur';

      case 'merchant':
      case 'commerce':
      case 'commercant':
        return 'Commerçant';

      case 'driver':
      case 'livreur':
        return 'Livreur';

      case 'client':
        return 'Client';

      default:
        return 'Non défini';
    }
  }

  Future<void> chargerProfil() async {
    setState(() {
      chargement = true;
      profilDisponible = false;
      erreur = '';
    });

    try {
      final utilisateur = auth.currentUser;

      if (utilisateur == null) {
        throw Exception('Utilisateur non connecté');
      }

      final document = await firestore
          .collection('users')
          .doc(utilisateur.uid)
          .get();

      if (!mounted) return;

      if (!document.exists) {
        throw Exception('Profil Firebase introuvable');
      }

      final data = document.data() ?? {};

      setState(() {
        uid = utilisateur.uid;

        nomController.text = data['nom']?.toString() ?? '';

        prenomController.text = data['prenom']?.toString() ?? '';

        emailController.text = utilisateur.email ?? '';

        telephoneController.text = data['telephone']?.toString() ?? '';

        adresseController.text = data['adresse']?.toString() ?? '';

        role = data['role']?.toString() ?? '';

        profilDisponible = true;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        erreur = 'Impossible de charger votre profil Firebase.';
      });
    } finally {
      if (mounted) {
        setState(() {
          chargement = false;
        });
      }
    }
  }

  void afficherMessage(String message, {bool estErreur = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: estErreur ? Colors.red : vert,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> enregistrerProfil() async {
    if (enregistrement || deconnexionEnCours) return;

    if (!profilDisponible) return;

    if (!formKey.currentState!.validate()) return;

    final utilisateur = auth.currentUser;

    if (utilisateur == null || utilisateur.uid != uid) {
      afficherMessage('Veuillez vous reconnecter.', estErreur: true);
      return;
    }

    setState(() {
      enregistrement = true;
    });

    try {
      await firestore.collection('users').doc(utilisateur.uid).update({
        'nom': nomController.text.trim(),
        'prenom': prenomController.text.trim(),
        'telephone': telephoneController.text.trim(),
        'adresse': adresseController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      afficherMessage('Votre profil a été enregistré avec succès !');
    } on FirebaseException catch (e) {
      if (!mounted) return;

      if (e.code == 'permission-denied') {
        afficherMessage(
          'Accès refusé par les règles Firebase.',
          estErreur: true,
        );
      } else {
        afficherMessage('Erreur lors de la sauvegarde.', estErreur: true);
      }
    } catch (_) {
      afficherMessage(
        'Impossible de sauvegarder votre profil.',
        estErreur: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          enregistrement = false;
        });
      }
    }
  }

  Future<void> modifierMotDePasse() async {
    final email = auth.currentUser?.email;

    if (email == null || email.isEmpty) {
      afficherMessage('Adresse email introuvable.', estErreur: true);
      return;
    }

    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.lock_reset, color: vert, size: 40),

        title: const Text('Modifier le mot de passe'),

        content: Text('Envoyer un lien de réinitialisation à $email ?'),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),

          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );

    if (!mounted || confirmation != true) return;

    try {
      await auth.sendPasswordResetEmail(email: email);

      afficherMessage('Demande envoyée. Vérifiez votre boîte email.');
    } catch (_) {
      afficherMessage('Impossible d’envoyer le lien.', estErreur: true);
    }
  }

  Future<void> deconnexion() async {
    if (deconnexionEnCours || enregistrement) return;

    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.logout, color: Colors.red, size: 40),

        title: const Text('Déconnexion'),

        content: const Text('Voulez-vous vraiment vous déconnecter ?'),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),

          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),

            child: const Text(
              'Déconnexion',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (!mounted || confirmation != true) return;

    setState(() {
      deconnexionEnCours = true;
    });

    try {
      await auth.signOut();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    } catch (_) {
      afficherMessage('Erreur lors de la déconnexion.', estErreur: true);
    } finally {
      if (mounted) {
        setState(() {
          deconnexionEnCours = false;
        });
      }
    }
  }

  @override
  void dispose() {
    nomController.dispose();
    prenomController.dispose();
    emailController.dispose();
    telephoneController.dispose();
    adresseController.dispose();

    super.dispose();
  }

  Widget champ(
    String titre,
    IconData icone,
    TextEditingController controller, {
    TextInputType clavier = TextInputType.text,
    int lignes = 1,
    bool lectureSeule = false,
    bool obligatoire = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),

      child: TextFormField(
        controller: controller,
        keyboardType: clavier,
        maxLines: lignes,
        readOnly: lectureSeule,

        enabled: !enregistrement && !deconnexionEnCours,

        decoration: InputDecoration(
          labelText: titre,

          prefixIcon: Icon(icone, color: vert),

          suffixIcon: lectureSeule
              ? const Icon(Icons.lock_outline, color: Colors.grey)
              : null,

          filled: true,

          fillColor: lectureSeule ? const Color(0xFFF0F0F0) : Colors.white,

          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),

          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),

            borderSide: const BorderSide(color: vert, width: 2),
          ),
        ),

        validator: (value) {
          final texte = value?.trim() ?? '';

          if (texte.isEmpty) {
            return obligatoire ? 'Veuillez remplir ce champ' : null;
          }

          if (clavier == TextInputType.phone) {
            final numero = texte.replaceAll(RegExp(r'\D'), '');

            if (numero.length < 8 ||
                numero.length > 15 ||
                !RegExp(r'^\+?[\d\s().-]+$').hasMatch(texte)) {
              return 'Numéro de téléphone invalide';
            }
          }

          return null;
        },
      ),
    );
  }

  Widget titreSection(String titre) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 18),

      child: Text(
        titre,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget carteAction({
    required IconData icone,
    required String titre,
    required String sousTitre,
    required VoidCallback? action,
    Color couleur = vert,
  }) {
    return Card(
      elevation: 1,
      color: Colors.white,

      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),

      child: ListTile(
        contentPadding: const EdgeInsets.all(14),

        leading: Container(
          width: 48,
          height: 48,

          decoration: BoxDecoration(
            color: couleur.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),

          child: Icon(icone, color: couleur),
        ),

        title: Text(
          titre,
          style: TextStyle(fontWeight: FontWeight.bold, color: couleur),
        ),

        subtitle: Text(sousTitre),

        trailing: const Icon(Icons.chevron_right),

        onTap: action,
      ),
    );
  }

  Widget enteteProfil() {
    final nomComplet = '${prenomController.text} ${nomController.text}'.trim();

    return Column(
      children: [
        const CircleAvatar(
          radius: 55,
          backgroundColor: vert,

          child: Icon(Icons.person, size: 65, color: Colors.white),
        ),

        const SizedBox(height: 20),

        Text(
          nomComplet.isEmpty ? 'Mon compte DZDS' : nomComplet,

          textAlign: TextAlign.center,

          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 8),

        Text(
          emailController.text,
          textAlign: TextAlign.center,

          style: const TextStyle(color: Colors.grey, fontSize: 15),
        ),

        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),

          decoration: BoxDecoration(
            color: const Color(0xFFE2F1E8),
            borderRadius: BorderRadius.circular(30),
          ),

          child: Row(
            mainAxisSize: MainAxisSize.min,

            children: [
              const Icon(Icons.badge_outlined, color: vert, size: 20),

              const SizedBox(width: 8),

              Text(
                roleAffiche,
                style: const TextStyle(
                  color: vert,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget messageFirebase() {
    return Container(
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: const Color(0xFFE2F1E8),
        borderRadius: BorderRadius.circular(15),
      ),

      child: const Row(
        children: [
          Icon(Icons.cloud_done_outlined, color: vert, size: 30),

          SizedBox(width: 12),

          Expanded(
            child: Text(
              'Votre profil est connecté à Firebase. '
              'Vos informations sont sauvegardées '
              'dans votre compte DZDS.',
              style: TextStyle(color: vert),
            ),
          ),
        ],
      ),
    );
  }

  Widget afficherErreur() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 65),

            const SizedBox(height: 20),

            Text(erreur, textAlign: TextAlign.center),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: chargerProfil,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),

            TextButton(
              onPressed: deconnexionEnCours ? null : deconnexion,
              child: const Text('Se déconnecter'),
            ),
          ],
        ),
      ),
    );
  }

  Widget contenuProfil() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(25),

        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),

          child: Form(
            key: formKey,

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,

              children: [
                enteteProfil(),

                const SizedBox(height: 25),

                messageFirebase(),

                const SizedBox(height: 25),

                titreSection('Informations personnelles'),

                champ('Nom', Icons.person_outline, nomController),

                champ('Prénom', Icons.person, prenomController),

                champ(
                  'Adresse email',
                  Icons.email_outlined,
                  emailController,
                  clavier: TextInputType.emailAddress,
                  lectureSeule: true,
                ),

                champ(
                  'Téléphone',
                  Icons.phone_outlined,
                  telephoneController,
                  clavier: TextInputType.phone,
                ),

                champ(
                  'Adresse de livraison',
                  Icons.location_on_outlined,
                  adresseController,
                  lignes: 2,
                  obligatoire: false,
                ),

                const SizedBox(height: 10),

                SizedBox(
                  height: 55,

                  child: ElevatedButton.icon(
                    onPressed: enregistrement || deconnexionEnCours
                        ? null
                        : enregistrerProfil,

                    icon: enregistrement
                        ? const SizedBox(
                            width: 22,
                            height: 22,

                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save),

                    label: Text(
                      enregistrement
                          ? 'Enregistrement...'
                          : 'Enregistrer mon profil',

                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    style: ElevatedButton.styleFrom(
                      backgroundColor: vert,
                      foregroundColor: Colors.white,

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                titreSection('Mon activité'),

                carteAction(
                  icone: Icons.history,
                  titre: 'Mes commandes',
                  sousTitre: 'Consulter mon historique',

                  action: enregistrement || deconnexionEnCours
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const HistoryScreen(),
                            ),
                          );
                        },
                ),

                const SizedBox(height: 20),

                titreSection('Sécurité du compte'),

                carteAction(
                  icone: Icons.lock_reset,
                  titre: 'Modifier mon mot de passe',
                  sousTitre: 'Recevoir un lien par email',

                  action: enregistrement || deconnexionEnCours
                      ? null
                      : modifierMotDePasse,
                ),

                const SizedBox(height: 10),

                carteAction(
                  icone: Icons.refresh,
                  titre: 'Actualiser mon profil',
                  sousTitre: 'Recharger les données Firebase',

                  action: enregistrement || deconnexionEnCours
                      ? null
                      : chargerProfil,
                ),

                const SizedBox(height: 10),

                carteAction(
                  icone: Icons.logout,
                  titre: 'Se déconnecter',
                  sousTitre: 'Fermer ma session DZDS',
                  couleur: Colors.red,

                  action: enregistrement || deconnexionEnCours
                      ? null
                      : deconnexion,
                ),

                const SizedBox(height: 35),

                const Icon(Icons.delivery_dining, size: 45, color: vert),

                const SizedBox(height: 8),

                const Text(
                  'DZDS',
                  textAlign: TextAlign.center,

                  style: TextStyle(
                    color: vert,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                const Text(
                  'Version 1.0.0 • Firebase',
                  textAlign: TextAlign.center,

                  style: TextStyle(color: Colors.grey),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F5),

      appBar: AppBar(
        title: const Text('Mon profil'),
        backgroundColor: vert,
        foregroundColor: Colors.white,

        actions: [
          IconButton(
            onPressed: chargement || enregistrement || deconnexionEnCours
                ? null
                : chargerProfil,

            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),

      body: chargement
          ? const Center(child: CircularProgressIndicator(color: vert))
          : !profilDisponible
          ? afficherErreur()
          : contenuProfil(),
    );
  }
}
