import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();

  bool chargement = false;
  bool emailEnvoye = false;

  static const vert = Color(0xFF087C4B);

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  Future<void> reinitialiserPassword() async {
    if (chargement) return;
    if (!formKey.currentState!.validate()) return;

    setState(() {
      chargement = true;
      emailEnvoye = false;
    });

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: emailController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        emailEnvoye = true;
      });
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      if (e.code == 'user-not-found') {
        setState(() {
          emailEnvoye = true;
        });
        return;
      }

      String message = 'Une erreur est survenue.';

      switch (e.code) {
        case 'invalid-email':
          message = 'Adresse email invalide.';
          break;

        case 'too-many-requests':
          message = 'Trop de tentatives. Réessayez plus tard.';
          break;

        case 'network-request-failed':
          message = 'Vérifiez votre connexion Internet.';
          break;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de traiter la demande.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          chargement = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F5),

      appBar: AppBar(
        title: const Text('Mot de passe oublié'),
        backgroundColor: vert,
        foregroundColor: Colors.white,
      ),

      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),

            child: Card(
              elevation: 3,
              color: Colors.white,

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),

              child: Padding(
                padding: const EdgeInsets.all(28),

                child: Form(
                  key: formKey,

                  child: Column(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      Container(
                        width: 90,
                        height: 90,

                        decoration: BoxDecoration(
                          color: const Color(0xFFE5F5EC),
                          borderRadius: BorderRadius.circular(25),
                        ),

                        child: const Icon(
                          Icons.lock_reset,
                          size: 50,
                          color: vert,
                        ),
                      ),

                      const SizedBox(height: 24),

                      const Text(
                        'DZDS',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                          color: vert,
                        ),
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        'Mot de passe oublié ?',
                        textAlign: TextAlign.center,

                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        'Entrez votre adresse email pour '
                        'recevoir un lien de réinitialisation '
                        'de votre mot de passe.',
                        textAlign: TextAlign.center,

                        style: TextStyle(color: Colors.grey, fontSize: 15),
                      ),

                      const SizedBox(height: 30),

                      TextFormField(
                        controller: emailController,
                        enabled: !chargement,
                        keyboardType: TextInputType.emailAddress,

                        decoration: InputDecoration(
                          labelText: 'Adresse email',
                          hintText: 'exemple@gmail.com',

                          prefixIcon: const Icon(
                            Icons.email_outlined,
                            color: vert,
                          ),

                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),

                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Entrez votre adresse email';
                          }

                          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(value.trim())) {
                            return 'Adresse email invalide';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        height: 55,

                        child: ElevatedButton(
                          onPressed: chargement ? null : reinitialiserPassword,

                          style: ElevatedButton.styleFrom(
                            backgroundColor: vert,
                            foregroundColor: Colors.white,

                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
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
                                  'Envoyer le lien',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),

                      if (emailEnvoye) ...[
                        const SizedBox(height: 24),

                        Container(
                          padding: const EdgeInsets.all(18),

                          decoration: BoxDecoration(
                            color: const Color(0xFFE5F5EC),

                            borderRadius: BorderRadius.circular(14),
                          ),

                          child: const Column(
                            children: [
                              Icon(
                                Icons.mark_email_read,
                                color: vert,
                                size: 40,
                              ),

                              SizedBox(height: 12),

                              Text(
                                'Demande envoyée',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: vert,
                                  fontSize: 18,
                                ),
                              ),

                              SizedBox(height: 8),

                              Text(
                                'Si un compte existe avec cette '
                                'adresse, vous recevrez un lien '
                                'de réinitialisation. Vérifiez '
                                'également vos courriers indésirables.',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),

                      TextButton.icon(
                        onPressed: chargement
                            ? null
                            : () => Navigator.pop(context),

                        icon: const Icon(Icons.arrow_back, color: vert),

                        label: const Text(
                          'Retour à la connexion',
                          style: TextStyle(color: vert),
                        ),
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        'DZDS • Authentification Firebase',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
