import 'package:material_ui/material_ui.dart';

import 'payment_screen.dart';

class CartScreen extends StatefulWidget {
  final List<Map<String, dynamic>> panier;

  const CartScreen({super.key, required this.panier});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  static const Color vert = Color(0xFF087C4B);
  static const Color fond = Color(0xFFF5F7F5);

  bool paiementEnCours = false;

  List<Map<String, dynamic>> get panier => widget.panier;

  // ==========================================
  // GESTION DES PRODUITS
  // ==========================================

  String nomProduit(Map<String, dynamic> produit) {
    return (produit['nom'] ?? produit['name'] ?? produit['titre'] ?? 'Produit')
        .toString();
  }

  double prixProduit(Map<String, dynamic> produit) {
    final valeur = produit['prix'] ?? produit['price'] ?? 0;

    if (valeur is num) {
      return valeur.toDouble();
    }

    return double.tryParse(valeur.toString().replaceAll(',', '.')) ?? 0.0;
  }

  int quantiteProduit(Map<String, dynamic> produit) {
    final valeur = produit['quantite'] ?? produit['quantity'] ?? 1;

    final quantite = int.tryParse(valeur.toString()) ?? 1;

    return quantite < 1 ? 1 : quantite;
  }

  double totalProduit(Map<String, dynamic> produit) {
    return prixProduit(produit) * quantiteProduit(produit);
  }

  String montant(double valeur) {
    return '${valeur.toStringAsFixed(2)} EUR';
  }

  // ==========================================
  // CALCUL DES MONTANTS
  // ==========================================

  int get nombreArticles {
    return panier.fold<int>(
      0,
      (somme, produit) => somme + quantiteProduit(produit),
    );
  }

  double get sousTotal {
    return panier.fold<double>(
      0.0,
      (somme, produit) => somme + totalProduit(produit),
    );
  }

  double get fraisLivraison {
    if (panier.isEmpty) return 0.0;

    return 2.50;
  }

  double get fraisService => 0.0;

  double get total {
    return sousTotal + fraisLivraison + fraisService;
  }

  // ==========================================
  // NOTIFICATIONS
  // ==========================================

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

  // ==========================================
  // MODIFICATION DES QUANTITES
  // ==========================================

  void modifierQuantite(int index, int quantite) {
    if (paiementEnCours) return;

    if (index < 0 || index >= panier.length) {
      return;
    }

    if (quantite < 1 || quantite > 99) {
      return;
    }

    setState(() {
      panier[index]['quantite'] = quantite;

      if (panier[index].containsKey('quantity')) {
        panier[index]['quantity'] = quantite;
      }
    });
  }

  void augmenterQuantite(int index) {
    modifierQuantite(index, quantiteProduit(panier[index]) + 1);
  }

  void diminuerQuantite(int index) {
    final quantite = quantiteProduit(panier[index]);

    if (quantite > 1) {
      modifierQuantite(index, quantite - 1);
    } else {
      supprimerProduit(index);
    }
  }

  // ==========================================
  // SUPPRIMER UN PRODUIT
  // ==========================================

  Future<void> supprimerProduit(int index) async {
    if (paiementEnCours) return;

    if (index < 0 || index >= panier.length) {
      return;
    }

    final produit = panier[index];

    final nom = nomProduit(produit);

    final confirmation = await showDialog<bool>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 55),

        title: const Text('Supprimer le produit'),

        content: Text('Voulez-vous retirer $nom de votre panier ?'),

        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },

            child: const Text('Annuler'),
          ),

          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },

            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),

            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (!mounted || confirmation != true) {
      return;
    }

    setState(() {
      panier.remove(produit);
    });

    notification('$nom retiré du panier.');
  }

  // ==========================================
  // VIDER LE PANIER
  // ==========================================

  Future<void> viderPanier() async {
    if (panier.isEmpty || paiementEnCours) {
      return;
    }

    final confirmation = await showDialog<bool>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.remove_shopping_cart,
          color: Colors.red,
          size: 60,
        ),

        title: const Text('Vider le panier'),

        content: const Text(
          'Voulez-vous supprimer tous les produits '
          'de votre panier ?',
        ),

        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },

            child: const Text('Annuler'),
          ),

          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },

            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),

            child: const Text('Vider'),
          ),
        ],
      ),
    );

    if (!mounted || confirmation != true) {
      return;
    }

    setState(() {
      panier.clear();
    });

    notification('Votre panier a été vidé.');
  }

  // ==========================================
  // PASSER AU PAIEMENT
  // ==========================================

  Future<void> passerPaiement() async {
    if (paiementEnCours) return;

    if (panier.isEmpty) {
      notification('Votre panier est vide.', couleur: Colors.orange);

      return;
    }

    if (!total.isFinite ||
        total <= 0 ||
        panier.any(
          (produit) =>
              !prixProduit(produit).isFinite || prixProduit(produit) <= 0,
        )) {
      notification('Le prix d’un produit est invalide.', couleur: Colors.red);

      return;
    }

    setState(() {
      paiementEnCours = true;
    });

    try {
      await Navigator.push(
        context,

        MaterialPageRoute(
          builder: (context) => PaymentScreen(total: total, panier: panier),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          paiementEnCours = false;
        });
      }
    }
  }

  // ==========================================
  // BANNIERE
  // ==========================================

  Widget banniere() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF087C4B), Color(0xFF10A66A)],
        ),

        borderRadius: BorderRadius.circular(22),
      ),

      child: Row(
        children: [
          const Icon(Icons.shopping_cart, color: Colors.white, size: 60),

          const SizedBox(width: 20),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const Text(
                  'Mon panier',

                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  '$nombreArticles article(s) '
                  'dans votre panier',

                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // IMAGE DU PRODUIT
  // ==========================================

  Widget imageProduit(Map<String, dynamic> produit) {
    final image =
        (produit['image'] ?? produit['imageUrl'] ?? produit['image_url'] ?? '')
            .toString();

    Widget imageDefaut() {
      return Container(
        color: const Color(0xFFE0F3E8),

        child: const Center(child: Icon(Icons.fastfood, color: vert, size: 40)),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(15),

      child: SizedBox(
        width: 90,
        height: 90,

        child: image.isEmpty
            ? imageDefaut()
            : image.startsWith('https://') || image.startsWith('http://')
            ? Image.network(
                image,
                fit: BoxFit.cover,

                errorBuilder: (context, erreur, trace) {
                  return imageDefaut();
                },
              )
            : Image.asset(
                image,
                fit: BoxFit.cover,

                errorBuilder: (context, erreur, trace) {
                  return imageDefaut();
                },
              ),
      ),
    );
  }

  // ==========================================
  // BOUTONS DE QUANTITE
  // ==========================================

  Widget boutonQuantite({
    required IconData icone,
    required VoidCallback action,
    bool principal = false,
  }) {
    return Container(
      width: 38,
      height: 38,

      decoration: BoxDecoration(
        color: principal ? vert : const Color(0xFFE0F3E8),

        borderRadius: BorderRadius.circular(10),
      ),

      child: IconButton(
        padding: EdgeInsets.zero,

        onPressed: paiementEnCours ? null : action,

        icon: Icon(icone, size: 20, color: principal ? Colors.white : vert),
      ),
    );
  }

  // ==========================================
  // CARTE PRODUIT
  // ==========================================

  Widget carteProduit(int index) {
    final produit = panier[index];

    final nom = nomProduit(produit);

    final prix = prixProduit(produit);

    final quantite = quantiteProduit(produit);

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(20),

        border: Border.all(color: Colors.black12),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              imageProduit(produit),

              const SizedBox(width: 15),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      nom,

                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      '${montant(prix)} / unité',

                      style: const TextStyle(color: Colors.grey, fontSize: 14),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      montant(prix * quantite),

                      style: const TextStyle(
                        color: vert,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              IconButton(
                tooltip: 'Supprimer',

                onPressed: paiementEnCours
                    ? null
                    : () => supprimerProduit(index),

                icon: const Icon(Icons.delete_outline, color: Colors.red),
              ),
            ],
          ),

          const Divider(height: 30),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Quantité',

                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ),

              boutonQuantite(
                icone: Icons.remove,

                action: () => diminuerQuantite(index),
              ),

              SizedBox(
                width: 45,

                child: Text(
                  '$quantite',

                  textAlign: TextAlign.center,

                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              boutonQuantite(
                icone: Icons.add,

                principal: true,

                action: () => augmenterQuantite(index),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // INFORMATION DE LIVRAISON
  // ==========================================

  Widget informationLivraison() {
    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: const Color(0xFFE0F3E8),

        borderRadius: BorderRadius.circular(18),
      ),

      child: const Row(
        children: [
          Icon(Icons.delivery_dining, color: vert, size: 45),

          SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  'Livraison DZDS',

                  style: TextStyle(
                    fontSize: 18,
                    color: vert,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                SizedBox(height: 5),

                Text(
                  'Suivez votre commande '
                  'après sa confirmation.',

                  style: TextStyle(color: Colors.black54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // LIGNE DU RECAPITULATIF
  // ==========================================

  Widget ligneMontant(String titre, double valeur, {bool principal = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),

      child: Row(
        children: [
          Expanded(
            child: Text(
              titre,

              style: TextStyle(
                fontSize: principal ? 20 : 16,

                fontWeight: principal ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),

          Text(
            montant(valeur),

            style: TextStyle(
              fontSize: principal ? 26 : 17,

              fontWeight: FontWeight.bold,

              color: principal ? vert : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // RECAPITULATIF FINANCIER
  // ==========================================

  Widget recapitulatif() {
    return Container(
      padding: const EdgeInsets.all(25),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(22),

        border: Border.all(color: Colors.black12),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Récapitulatif',

            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 25),

          ligneMontant('Sous-total', sousTotal),

          ligneMontant('Frais de livraison', fraisLivraison),

          ligneMontant('Frais de service', fraisService),

          const Divider(height: 30),

          ligneMontant('Total à payer', total, principal: true),

          const SizedBox(height: 8),

          SizedBox(
            width: double.infinity,
            height: 58,

            child: ElevatedButton.icon(
              onPressed: paiementEnCours ? null : passerPaiement,

              icon: const Icon(Icons.payment),

              label: const Text(
                'Passer au paiement',

                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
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

          const SizedBox(height: 15),

          const Row(
            mainAxisAlignment: MainAxisAlignment.center,

            children: [
              Icon(Icons.info_outline, color: vert, size: 18),

              SizedBox(width: 8),

              Flexible(
                child: Text(
                  'Paiement à la livraison',

                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // PANIER VIDE
  // ==========================================

  Widget panierVide() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(30),

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Container(
              width: 150,
              height: 150,

              decoration: const BoxDecoration(
                color: Color(0xFFE0F3E8),
                shape: BoxShape.circle,
              ),

              child: const Icon(
                Icons.shopping_cart_outlined,
                color: vert,
                size: 85,
              ),
            ),

            const SizedBox(height: 30),

            const Text(
              'Votre panier est vide',

              textAlign: TextAlign.center,

              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            const Text(
              'Découvrez nos produits et ajoutez '
              'vos articles préférés au panier.',

              textAlign: TextAlign.center,

              style: TextStyle(color: Colors.grey, fontSize: 17),
            ),

            const SizedBox(height: 30),

            ElevatedButton.icon(
              onPressed: () {
                Navigator.maybePop(context);
              },

              icon: const Icon(Icons.shopping_bag),

              label: const Text('Continuer mes achats'),

              style: ElevatedButton.styleFrom(
                backgroundColor: vert,
                foregroundColor: Colors.white,

                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // INTERFACE DU PANIER
  // ==========================================

  Widget contenuPanier() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1150),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,

            children: [
              banniere(),

              const SizedBox(height: 25),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Mes articles ($nombreArticles)',

                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  TextButton.icon(
                    onPressed: paiementEnCours ? null : viderPanier,

                    icon: const Icon(Icons.delete_outline, color: Colors.red),

                    label: const Text(
                      'Vider',

                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 15),

              LayoutBuilder(
                builder: (context, contraintes) {
                  final produits = Column(
                    children: [
                      ...List.generate(panier.length, carteProduit),

                      const SizedBox(height: 10),

                      informationLivraison(),
                    ],
                  );

                  if (contraintes.maxWidth >= 850) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        Expanded(flex: 3, child: produits),

                        const SizedBox(width: 25),

                        Expanded(flex: 2, child: recapitulatif()),
                      ],
                    );
                  }

                  return Column(
                    children: [
                      produits,

                      const SizedBox(height: 25),

                      recapitulatif(),
                    ],
                  );
                },
              ),

              const SizedBox(height: 25),

              OutlinedButton.icon(
                onPressed: paiementEnCours
                    ? null
                    : () {
                        Navigator.maybePop(context);
                      },

                icon: const Icon(Icons.arrow_back),

                label: const Text('Continuer mes achats'),

                style: OutlinedButton.styleFrom(
                  foregroundColor: vert,

                  padding: const EdgeInsets.all(18),

                  side: const BorderSide(color: vert),
                ),
              ),

              const SizedBox(height: 30),

              const Text(
                'DZDS - Votre service de livraison',

                textAlign: TextAlign.center,

                style: TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // INTERFACE PRINCIPALE
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fond,

      appBar: AppBar(
        backgroundColor: vert,
        foregroundColor: Colors.white,

        title: const Text(
          'DZDS | Mon panier',

          style: TextStyle(fontWeight: FontWeight.bold),
        ),

        actions: [
          if (panier.isNotEmpty)
            IconButton(
              tooltip: 'Vider le panier',

              onPressed: paiementEnCours ? null : viderPanier,

              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),

      body: SafeArea(child: panier.isEmpty ? panierVide() : contenuPanier()),
    );
  }
}
