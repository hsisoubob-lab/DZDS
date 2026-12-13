import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/order_service.dart';
import 'tracking_screen.dart';

class PaymentScreen extends StatefulWidget {
  final double total;
  final List<Map<String, dynamic>>? panier;

  const PaymentScreen({super.key, required this.total, this.panier});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  static const Color vert = Color(0xFF087C4B);
  static const Color fond = Color(0xFFF5F7F5);

  final formKey = GlobalKey<FormState>();

  final nomController = TextEditingController();
  final adresseController = TextEditingController();
  final telephoneController = TextEditingController();

  String modePaiement = 'Espèces à la livraison';

  bool chargementProfil = true;
  bool commandeConfirmee = false;
  bool conditionsAcceptees = false;

  @override
  void initState() {
    super.initState();
    chargerProfil();
  }

  @override
  void dispose() {
    nomController.dispose();
    adresseController.dispose();
    telephoneController.dispose();
    super.dispose();
  }

  // CHARGEMENT DU PROFIL FIREBASE

  Future<void> chargerProfil() async {
    try {
      final utilisateur = FirebaseAuth.instance.currentUser;

      if (utilisateur == null) {
        if (!mounted) return;

        setState(() {
          chargementProfil = false;
        });

        notification('Veuillez vous connecter.', couleur: Colors.orange);

        return;
      }

      final document = await FirebaseFirestore.instance
          .collection('users')
          .doc(utilisateur.uid)
          .get();

      final profil = document.data() ?? {};

      if (!mounted) return;

      setState(() {
        nomController.text = (profil['nom'] ?? utilisateur.displayName ?? '')
            .toString();

        adresseController.text = (profil['adresse'] ?? '').toString();

        telephoneController.text = (profil['telephone'] ?? '').toString();

        chargementProfil = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        chargementProfil = false;
      });

      notification('Veuillez saisir vos informations.', couleur: Colors.orange);
    }
  }

  void notification(String message, {Color couleur = vert}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: couleur,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String montant(dynamic valeur) {
    final nombre = double.tryParse(valeur.toString()) ?? 0.0;

    return '${nombre.toStringAsFixed(2)} EUR';
  }

  // ENREGISTREMENT FIREBASE

  Future<void> confirmerCommande() async {
    if (commandeConfirmee || chargementProfil) {
      return;
    }

    if (FirebaseAuth.instance.currentUser == null) {
      notification('Veuillez vous connecter.', couleur: Colors.red);
      return;
    }

    if (formKey.currentState?.validate() != true) {
      return;
    }

    if (!widget.total.isFinite || widget.total <= 0) {
      notification(
        'Le montant de la commande est invalide.',
        couleur: Colors.red,
      );
      return;
    }

    if (!conditionsAcceptees) {
      notification(
        'Veuillez confirmer les informations.',
        couleur: Colors.orange,
      );
      return;
    }

    setState(() {
      commandeConfirmee = true;
    });

    late final String commandeId;

    try {
      final produits = (widget.panier ?? <Map<String, dynamic>>[])
          .map((produit) => Map<String, dynamic>.from(produit))
          .toList();

      commandeId = await OrderService.ajouterCommande(
        total: widget.total,
        adresse: adresseController.text.trim(),
        telephone: telephoneController.text.trim(),
        paiement: modePaiement,
        client: nomController.text.trim(),
        commerce: 'Pizza Délices',
        commerceId: 'pizza_delices',
        produits: produits,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        commandeConfirmee = false;
      });

      notification('Impossible de créer la commande : $e', couleur: Colors.red);

      return;
    }

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 80),
        title: const Text(
          'Commande enregistrée !',
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Votre commande a été enregistrée.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Text(
              'Commande #$commandeId',
              textAlign: TextAlign.center,
              style: const TextStyle(color: vert, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 15),
            Text(
              montant(widget.total),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: vert,
              ),
            ),
            const SizedBox(height: 15),
            const Text(
              'Vous pouvez maintenant suivre '
              'la préparation et la livraison.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              icon: const Icon(Icons.delivery_dining),
              label: const Text('Suivre ma commande'),
              style: ElevatedButton.styleFrom(
                backgroundColor: vert,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => TrackingScreen(commandeId: commandeId),
      ),
    );
  }

  // COMPOSANTS GRAPHIQUES

  Widget titreSection(String titre, IconData icone) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE1F1E7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icone, color: vert, size: 25),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              titre,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget carte({required List<Widget> enfants}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      margin: const EdgeInsets.only(bottom: 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: enfants,
      ),
    );
  }

  Widget champ({
    required TextEditingController controller,
    required String titre,
    required String indication,
    required IconData icone,
    TextInputType type = TextInputType.text,
    int lignes = 1,
    String? Function(String?)? validation,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !commandeConfirmee,
      keyboardType: type,
      maxLines: lignes,
      validator: validation,
      decoration: InputDecoration(
        labelText: titre,
        hintText: indication,
        prefixIcon: Icon(icone, color: vert),
        filled: true,
        fillColor: const Color(0xFFF7F9F7),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: vert, width: 2),
        ),
      ),
    );
  }

  Widget banniere() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      margin: const EdgeInsets.only(bottom: 25),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF087C4B), Color(0xFF10A66A)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.shopping_cart_checkout,
            size: 55,
            color: Colors.white,
          ),
          const SizedBox(width: 18),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Finaliser ma commande',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Livraison rapide avec DZDS',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // INFORMATIONS DU CLIENT

  Widget informationsClient() {
    return carte(
      enfants: [
        titreSection('Informations personnelles', Icons.person_outline),
        champ(
          controller: nomController,
          titre: 'Nom complet',
          indication: 'Votre nom complet',
          icone: Icons.person,
          validation: (valeur) {
            if (valeur == null || valeur.trim().length < 2) {
              return 'Veuillez saisir votre nom.';
            }

            return null;
          },
        ),
        const SizedBox(height: 18),
        champ(
          controller: telephoneController,
          titre: 'Téléphone',
          indication: 'Votre numéro de téléphone',
          icone: Icons.phone,
          type: TextInputType.phone,
          validation: (valeur) {
            final numero = (valeur ?? '').replaceAll(RegExp(r'\D'), '');

            if (numero.length < 8 || numero.length > 15) {
              return 'Numéro de téléphone invalide.';
            }

            return null;
          },
        ),
        const SizedBox(height: 18),
        champ(
          controller: adresseController,
          titre: 'Adresse de livraison',
          indication: 'Rue, numéro, ville...',
          icone: Icons.location_on,
          lignes: 3,
          type: TextInputType.streetAddress,
          validation: (valeur) {
            if (valeur == null || valeur.trim().length < 5) {
              return 'Veuillez saisir une adresse valide.';
            }

            return null;
          },
        ),
      ],
    );
  }

  // MODES DE PAIEMENT

  Widget optionPaiement({
    required String titre,
    required String description,
    required IconData icone,
  }) {
    final selectionne = modePaiement == titre;

    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: commandeConfirmee
          ? null
          : () {
              setState(() {
                modePaiement = titre;
              });
            },
      child: Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: selectionne ? const Color(0xFFEAF7EF) : Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selectionne ? vert : Colors.grey.shade300,
            width: selectionne ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icone, size: 32, color: selectionne ? vert : Colors.grey),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
            ),
            Icon(
              selectionne ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selectionne ? vert : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  Widget paiement() {
    return carte(
      enfants: [
        titreSection('Mode de paiement', Icons.payment),
        optionPaiement(
          titre: 'Espèces à la livraison',
          description: 'Payez votre commande au livreur.',
          icone: Icons.payments,
        ),
        optionPaiement(
          titre: 'Carte bancaire (simulation)',
          description: 'Démonstration uniquement, aucun débit réel.',
          icone: Icons.credit_card,
        ),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF4DC),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: Colors.orange),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Le paiement bancaire réel '
                  'n’est pas encore disponible.',
                  style: TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // RECAPITULATIF

  Widget ligneMontant(String titre, String valeur, {bool important = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              titre,
              style: TextStyle(
                fontSize: important ? 20 : 15,
                fontWeight: important ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Text(
            valeur,
            style: TextStyle(
              color: important ? vert : Colors.black87,
              fontSize: important ? 25 : 15,
              fontWeight: important ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget recapitulatif() {
    final produits = widget.panier ?? <Map<String, dynamic>>[];

    return carte(
      enfants: [
        titreSection('Récapitulatif de la commande', Icons.receipt_long),
        const Row(
          children: [
            Icon(Icons.storefront, color: vert),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Pizza Délices',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (produits.isNotEmpty)
          ...produits.map((produit) {
            final nom = produit['nom'] ?? produit['name'] ?? 'Produit';

            final quantite =
                int.tryParse(
                  (produit['quantite'] ?? produit['quantity'] ?? 1).toString(),
                ) ??
                1;

            final prix =
                double.tryParse(
                  (produit['prix'] ?? produit['price'] ?? 0).toString(),
                ) ??
                0.0;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE1F1E7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.fastfood, color: vert),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '$nom x$quantite',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  Text(
                    montant(prix * quantite),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            );
          })
        else
          const Text(
            'Votre commande DZDS',
            style: TextStyle(color: Colors.grey),
          ),
        const Divider(height: 30),
        ligneMontant(
          'Total de la commande',
          montant(widget.total),
          important: true,
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF7EF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            children: [
              Icon(Icons.delivery_dining, color: vert),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Suivez votre commande en temps réel.',
                  style: TextStyle(color: vert, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // CONFIRMATION

  Widget confirmationInformations() {
    return carte(
      enfants: [
        titreSection('Confirmation', Icons.verified_user_outlined),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: vert,
          controlAffinity: ListTileControlAffinity.leading,
          value: conditionsAcceptees,
          onChanged: commandeConfirmee
              ? null
              : (valeur) {
                  setState(() {
                    conditionsAcceptees = valeur ?? false;
                  });
                },
          title: const Text(
            'Je confirme que mes informations '
            'de livraison sont correctes.',
            style: TextStyle(fontSize: 15),
          ),
        ),
        const SizedBox(height: 15),
        const Row(
          children: [
            Icon(Icons.lock_outline, color: vert, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Commande associée à votre compte DZDS.',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget boutonCommander() {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton(
        onPressed: commandeConfirmee || chargementProfil
            ? null
            : confirmerCommande,
        style: ElevatedButton.styleFrom(
          backgroundColor: vert,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey.shade400,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: commandeConfirmee
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 23,
                    height: 23,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  ),
                  SizedBox(width: 15),
                  Text(
                    'Enregistrement...',
                    style: TextStyle(color: Colors.white, fontSize: 17),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_outline),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Commander - ${montant(widget.total)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // INTERFACE PRINCIPALE

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fond,
      appBar: AppBar(
        title: const Text(
          'DZDS | Paiement',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: vert,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: chargementProfil
            ? const Center(child: CircularProgressIndicator(color: vert))
            : Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          banniere(),
                          LayoutBuilder(
                            builder: (context, contraintes) {
                              if (contraintes.maxWidth >= 850) {
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: Column(
                                        children: [
                                          informationsClient(),
                                          paiement(),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 22),
                                    Expanded(
                                      flex: 2,
                                      child: Column(
                                        children: [
                                          recapitulatif(),
                                          confirmationInformations(),
                                          boutonCommander(),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              }

                              return Column(
                                children: [
                                  informationsClient(),
                                  paiement(),
                                  recapitulatif(),
                                  confirmationInformations(),
                                  boutonCommander(),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 30),
                          const Text(
                            'DZDS - Livraison | Version 1.0.0',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Plateforme de démonstration',
                            textAlign: TextAlign.center,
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
