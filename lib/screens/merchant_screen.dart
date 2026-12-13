import 'package:material_ui/material_ui.dart';

import '../services/order_service.dart';
import '../services/auth_service.dart';

class MerchantScreen extends StatefulWidget {
  const MerchantScreen({super.key});

  @override
  State<MerchantScreen> createState() => _MerchantScreenState();
}

class _MerchantScreenState extends State<MerchantScreen> {
  static const Color vert = Color(0xFF087C4B);
  static const Color fond = Color(0xFFF5F7F5);

  static bool commerceOuvert = true;

  int onglet = 0;
  String recherche = '';
  String filtre = 'Toutes';

  static final List<Map<String, dynamic>> produits = [
    {
      'nom': 'Pizza Margherita',
      'description': 'Tomate, mozzarella et basilic frais',
      'prix': 8.0,
      'categorie': 'Pizza',
      'disponible': true,
    },
    {
      'nom': 'Pizza Quatre Fromages',
      'description': 'Sélection de quatre fromages',
      'prix': 10.0,
      'categorie': 'Pizza',
      'disponible': true,
    },
    {
      'nom': 'Pizza Poulet',
      'description': 'Poulet grillé et mozzarella',
      'prix': 12.0,
      'categorie': 'Pizza',
      'disponible': true,
    },
    {
      'nom': 'Pizza Végétarienne',
      'description': 'Légumes frais et fromage',
      'prix': 9.0,
      'categorie': 'Pizza',
      'disponible': true,
    },
  ];

  @override
  void initState() {
    super.initState();
    OrderService.notifications.addListener(actualiser);
  }

  @override
  void dispose() {
    OrderService.notifications.removeListener(actualiser);
    super.dispose();
  }

  void actualiser() {
    if (mounted) {
      setState(() {});
    }
  }

  List<Map<String, dynamic>> get commandes {
    return OrderService.commandesCommerce('Pizza Délices');
  }

  int compter(String statut) {
    return commandes.where((c) => c['statut'] == statut).length;
  }

  double get chiffreAffaires {
    return commandes
        .where((c) => c['statut'] == 'Livrée')
        .fold<double>(
          0.0,
          (somme, c) => somme + (double.tryParse(c['total'].toString()) ?? 0.0),
        );
  }

  String montant(dynamic valeur) {
    final prix = double.tryParse(valeur.toString()) ?? 0.0;
    return '${prix.toStringAsFixed(2)} EUR';
  }

  void notification(String message, {bool erreur = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: erreur ? Colors.red : vert,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Color couleurStatut(String statut) {
    switch (statut) {
      case 'Confirmée':
        return Colors.orange;
      case 'En préparation':
        return Colors.blue;
      case 'Prête':
        return Colors.teal;
      case 'En livraison':
        return Colors.purple;
      case 'Livrée':
        return Colors.green;
      case 'Annulée':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void modifierStatut(Map<String, dynamic> commande, String statut) {
    final id = commande['id'].toString();

    switch (statut) {
      case 'En préparation':
        OrderService.accepterCommande(id);
        break;

      case 'Prête':
        OrderService.commandePrete(id);
        break;

      case 'Annulée':
        OrderService.annulerCommande(id);
        break;

      default:
        return;
    }

    final nouveauStatut = OrderService.trouverCommande(id)?['statut'];

    if (nouveauStatut == statut) {
      notification('Commande : $statut');
    } else {
      notification('Modification impossible', erreur: true);
    }
  }

  Future<void> confirmerAnnulation(Map<String, dynamic> commande) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Annuler la commande'),
        content: const Text('Voulez-vous vraiment annuler cette commande ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Retour'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirmer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (!mounted || confirmation != true) return;

    modifierStatut(commande, 'Annulée');
  }

  Widget titreSection(String titre) {
    return Padding(
      padding: const EdgeInsets.only(top: 25, bottom: 18),
      child: Text(
        titre,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget carteStatistique(
    String titre,
    String valeur,
    IconData icone,
    Color couleur,
  ) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: couleur.withAlpha(25),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icone, color: couleur, size: 28),
          ),
          const SizedBox(height: 20),
          Text(
            valeur,
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: couleur,
            ),
          ),
          const SizedBox(height: 8),
          Text(titre, style: const TextStyle(color: Colors.grey, fontSize: 14)),
        ],
      ),
    );
  }

  Widget statistiques() {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final largeur = contraintes.maxWidth;

        final colonnes = largeur >= 950
            ? 3
            : largeur >= 550
            ? 2
            : 1;

        final largeurCarte = (largeur - (colonnes - 1) * 15) / colonnes;

        final cartes = [
          carteStatistique(
            'Nouvelles commandes',
            '${compter('Confirmée')}',
            Icons.shopping_bag,
            Colors.orange,
          ),
          carteStatistique(
            'En préparation',
            '${compter('En préparation')}',
            Icons.restaurant,
            Colors.blue,
          ),
          carteStatistique(
            'Prêtes à livrer',
            '${compter('Prête')}',
            Icons.inventory_2,
            Colors.teal,
          ),
          carteStatistique(
            'En livraison',
            '${compter('En livraison')}',
            Icons.delivery_dining,
            Colors.purple,
          ),
          carteStatistique(
            'Commandes livrées',
            '${compter('Livrée')}',
            Icons.check_circle,
            Colors.green,
          ),
          carteStatistique(
            'Ventes simulées',
            montant(chiffreAffaires),
            Icons.account_balance_wallet,
            vert,
          ),
        ];

        return Wrap(
          spacing: 15,
          runSpacing: 15,
          children: cartes.map((carte) {
            return SizedBox(width: largeurCarte, child: carte);
          }).toList(),
        );
      },
    );
  }

  Widget banniere() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF087C4B), Color(0xFF10A568)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Row(
        children: [
          Icon(Icons.storefront, color: Colors.white, size: 55),
          SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bienvenue, Commerçant',
                  style: TextStyle(
                    fontSize: 26,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Gérez votre commerce avec DZDS',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget statutCommerce() {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: SwitchListTile(
          secondary: Icon(
            Icons.store,
            color: commerceOuvert ? vert : Colors.red,
            size: 35,
          ),
          title: Text(
            commerceOuvert
                ? 'Votre commerce est ouvert'
                : 'Votre commerce est fermé',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          subtitle: Text(
            commerceOuvert
                ? 'Disponible pour les commandes'
                : 'Temporairement indisponible',
          ),
          value: commerceOuvert,
          onChanged: (value) {
            setState(() {
              commerceOuvert = value;
            });

            notification(value ? 'Commerce ouvert' : 'Commerce fermé');
          },
        ),
      ),
    );
  }

  Widget information(IconData icone, String texte) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icone, size: 20, color: Colors.grey),
          const SizedBox(width: 10),
          Expanded(child: Text(texte, style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
  }

  Widget boutonAction(
    String texte,
    IconData icone,
    VoidCallback action, {
    Color couleur = vert,
  }) {
    return ElevatedButton.icon(
      onPressed: action,
      icon: Icon(icone),
      label: Text(texte),
      style: ElevatedButton.styleFrom(
        backgroundColor: couleur,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      ),
    );
  }

  Widget carteCommande(Map<String, dynamic> commande) {
    final statut = (commande['statut'] ?? 'Confirmée').toString();

    final couleur = couleurStatut(statut);
    final articles = commande['produits'];

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.shopping_bag, color: vert, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Commande #${commande['id']}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(),

            information(
              Icons.calendar_today,
              'Date : ${commande['date'] ?? '-'}',
            ),

            information(Icons.person, 'Client : ${commande['client'] ?? '-'}'),

            information(
              Icons.location_on,
              'Adresse : ${commande['adresse'] ?? '-'}',
            ),

            information(
              Icons.phone,
              'Téléphone : ${commande['telephone'] ?? '-'}',
            ),

            information(
              Icons.payment,
              'Paiement : ${commande['paiement'] ?? '-'}',
            ),

            if ((commande['livreur'] ?? '').toString().isNotEmpty)
              information(
                Icons.delivery_dining,
                'Livreur : ${commande['livreur']}',
              ),

            if (articles is List && articles.isNotEmpty) ...[
              const Divider(),
              const Text(
                'Produits commandés',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),

              ...articles.whereType<Map>().map((article) {
                return information(
                  Icons.fastfood,
                  '${article['nom'] ?? 'Produit'} '
                  'x${article['quantite'] ?? 1}',
                );
              }),
            ],

            const SizedBox(height: 15),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
              decoration: BoxDecoration(
                color: couleur.withAlpha(25),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                statut,
                style: TextStyle(color: couleur, fontWeight: FontWeight.bold),
              ),
            ),

            const SizedBox(height: 20),

            Text(
              'Total : ${montant(commande['total'])}',
              style: const TextStyle(
                color: vert,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (statut == 'Confirmée') ...[
                  boutonAction(
                    'Accepter la commande',
                    Icons.check,
                    () => modifierStatut(commande, 'En préparation'),
                  ),

                  boutonAction(
                    'Refuser',
                    Icons.close,
                    () => confirmerAnnulation(commande),
                    couleur: Colors.red,
                  ),
                ],

                if (statut == 'En préparation')
                  boutonAction(
                    'Commande prête',
                    Icons.inventory_2,
                    () => modifierStatut(commande, 'Prête'),
                  ),

                if (statut == 'Prête')
                  const Text(
                    'En attente d’un livreur disponible',
                    style: TextStyle(
                      color: Colors.teal,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                if (statut == 'En livraison')
                  const Text(
                    'Commande en cours de livraison',
                    style: TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                if (statut == 'Livrée')
                  const Text(
                    'Commande livrée avec succès',
                    style: TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                if (statut == 'Annulée')
                  const Text(
                    'Cette commande a été annulée',
                    style: TextStyle(color: Colors.red),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget etatVide(IconData icone, String titre, String description) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(icone, size: 65, color: Colors.grey),
          const SizedBox(height: 15),
          Text(
            titre,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget gestionCommandes() {
    final liste = commandes.where((commande) {
      return filtre == 'Toutes' || commande['statut'] == filtre;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titreSection('Gestion des commandes'),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              [
                'Toutes',
                'Confirmée',
                'En préparation',
                'Prête',
                'En livraison',
                'Livrée',
                'Annulée',
              ].map((statut) {
                final selectionne = filtre == statut;

                return ChoiceChip(
                  label: Text(statut),
                  selected: selectionne,
                  selectedColor: vert,
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(
                    color: selectionne ? Colors.white : Colors.black87,
                  ),
                  onSelected: (_) {
                    setState(() {
                      filtre = statut;
                    });
                  },
                );
              }).toList(),
        ),

        const SizedBox(height: 20),

        Text(
          '${liste.length} commande(s)',
          style: const TextStyle(color: Colors.grey),
        ),

        const SizedBox(height: 15),

        if (liste.isEmpty)
          etatVide(
            Icons.receipt_long,
            'Aucune commande',
            'Les nouvelles commandes apparaîtront ici.',
          )
        else
          ...liste.map(carteCommande),
      ],
    );
  }

  Future<void> formulaireProduit({Map<String, dynamic>? produit}) async {
    final resultat = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _ProduitDialog(produit: produit),
    );

    if (!mounted || resultat == null) return;

    setState(() {
      if (produit == null) {
        produits.add(resultat);
      } else {
        produit.addAll(resultat);
      }
    });

    notification(
      produit == null
          ? 'Produit ajouté avec succès'
          : 'Produit modifié avec succès',
    );
  }

  Future<void> supprimerProduit(Map<String, dynamic> produit) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer le produit'),
        content: Text('Voulez-vous supprimer ${produit['nom']} ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (!mounted || confirmation != true) return;

    setState(() {
      produits.remove(produit);
    });

    notification('Produit supprimé');
  }

  Widget carteProduit(Map<String, dynamic> produit) {
    final disponible = produit['disponible'] == true;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 75,
                  height: 75,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE1F1E7),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(Icons.fastfood, color: vert, size: 42),
                ),

                const SizedBox(width: 15),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        produit['nom'].toString(),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 7),

                      Text(
                        produit['description'].toString(),
                        style: const TextStyle(color: Colors.grey),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        montant(produit['prix']),
                        style: const TextStyle(
                          color: vert,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        'Catégorie : ${produit['categorie']}',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),
            const Divider(),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                disponible ? 'Produit disponible' : 'Produit indisponible',
                style: TextStyle(color: disponible ? vert : Colors.red),
              ),
              value: disponible,
              onChanged: (value) {
                setState(() {
                  produit['disponible'] = value;
                });
              },
            ),

            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: () => formulaireProduit(produit: produit),
                  icon: const Icon(Icons.edit),
                  label: const Text('Modifier'),
                  style: OutlinedButton.styleFrom(foregroundColor: vert),
                ),

                OutlinedButton.icon(
                  onPressed: () => supprimerProduit(produit),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Supprimer'),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget gestionProduits() {
    final liste = produits.where((produit) {
      final texte = '${produit['nom']} ${produit['categorie']}'.toLowerCase();

      return texte.contains(recherche.toLowerCase().trim());
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titreSection('Gestion des produits'),

        boutonAction(
          'Ajouter un produit',
          Icons.add,
          () => formulaireProduit(),
        ),

        const SizedBox(height: 20),

        TextFormField(
          initialValue: recherche,
          onChanged: (value) {
            setState(() {
              recherche = value;
            });
          },
          decoration: InputDecoration(
            hintText: 'Rechercher un produit...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),

        const SizedBox(height: 20),

        Text(
          '${liste.length} produit(s)',
          style: const TextStyle(color: Colors.grey),
        ),

        const SizedBox(height: 15),

        if (liste.isEmpty)
          etatVide(
            Icons.inventory_2_outlined,
            'Aucun produit',
            'Ajoutez un produit ou modifiez votre recherche.',
          )
        else
          ...liste.map(carteProduit),
      ],
    );
  }

  Widget tableauDeBord() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        banniere(),

        const SizedBox(height: 25),

        statutCommerce(),

        titreSection('Tableau de bord'),

        statistiques(),

        titreSection('Informations du commerce'),

        Card(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                information(Icons.storefront, 'Commerce : Pizza Délices'),
                information(Icons.category, 'Catégorie : Restauration'),
                information(Icons.schedule, 'Horaires : 09h00 - 23h00'),
                information(
                  Icons.inventory,
                  '${produits.length} produits au catalogue',
                ),
                information(
                  Icons.check_circle,
                  '${produits.where((p) => p['disponible'] == true).length} produits disponibles',
                ),
              ],
            ),
          ),
        ),

        titreSection('Commandes récentes'),

        if (commandes.isEmpty)
          etatVide(
            Icons.shopping_bag_outlined,
            'Aucune commande récente',
            'Votre activité apparaîtra ici.',
          )
        else
          ...commandes.take(3).map(carteCommande),
      ],
    );
  }

  Widget menuNavigation() {
    return NavigationBar(
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xFFD9F0E3),
      selectedIndex: onglet,
      onDestinationSelected: (index) {
        setState(() {
          onglet = index;
        });
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard, color: vert),
          label: 'Tableau de bord',
        ),

        NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long, color: vert),
          label: 'Commandes',
        ),

        NavigationDestination(
          icon: Icon(Icons.inventory_2_outlined),
          selectedIcon: Icon(Icons.inventory_2, color: vert),
          label: 'Produits',
        ),
      ],
    );
  }

  // Déconnexion Firebase sécurisée

  Future<void> deconnexion() async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous quitter votre espace commerçant ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),

          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );

    if (!mounted || confirmation != true) return;

    try {
      await AuthService.deconnexion();

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    } catch (e) {
      notification(AuthService.messageErreur(e), erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fond,

      appBar: AppBar(
        title: const Text(
          'DZDS | Espace commerçant',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: vert,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: () {
              actualiser();
              notification('Tableau de bord actualisé');
            },
            icon: const Icon(Icons.refresh),
          ),

          IconButton(
            tooltip: 'Déconnexion',
            onPressed: deconnexion,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1150),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ValueListenableBuilder<String?>(
                    valueListenable: OrderService.erreurSauvegarde,
                    builder: (context, erreur, child) {
                      if (erreur == null) {
                        return const SizedBox.shrink();
                      }

                      return const Card(
                        color: Color(0xFFFFE5E5),
                        child: Padding(
                          padding: EdgeInsets.all(15),
                          child: Text(
                            'Erreur de sauvegarde locale. '
                            'Les modifications peuvent être perdues.',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      );
                    },
                  ),

                  if (onglet == 0) tableauDeBord(),

                  if (onglet == 1) gestionCommandes(),

                  if (onglet == 2) gestionProduits(),

                  const SizedBox(height: 30),

                  const Text(
                    'DZDS - Espace professionnel',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),

                  const SizedBox(height: 15),
                ],
              ),
            ),
          ),
        ),
      ),

      bottomNavigationBar: menuNavigation(),
    );
  }
}

// FORMULAIRE AJOUT ET MODIFICATION PRODUIT

class _ProduitDialog extends StatefulWidget {
  final Map<String, dynamic>? produit;

  const _ProduitDialog({this.produit});

  @override
  State<_ProduitDialog> createState() => _ProduitDialogState();
}

class _ProduitDialogState extends State<_ProduitDialog> {
  static const Color vert = Color(0xFF087C4B);

  final formKey = GlobalKey<FormState>();

  late final TextEditingController nom;
  late final TextEditingController description;
  late final TextEditingController prix;
  late final TextEditingController categorie;

  @override
  void initState() {
    super.initState();

    nom = TextEditingController(text: widget.produit?['nom']?.toString() ?? '');

    description = TextEditingController(
      text: widget.produit?['description']?.toString() ?? '',
    );

    prix = TextEditingController(
      text: widget.produit?['prix']?.toString() ?? '',
    );

    categorie = TextEditingController(
      text: widget.produit?['categorie']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    nom.dispose();
    description.dispose();
    prix.dispose();
    categorie.dispose();
    super.dispose();
  }

  Widget champ(String titre, IconData icone, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: titre,
          prefixIcon: Icon(icone, color: vert),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Veuillez remplir ce champ';
          }

          return null;
        },
      ),
    );
  }

  void enregistrer() {
    if (!formKey.currentState!.validate()) return;

    Navigator.pop(context, {
      'nom': nom.text.trim(),
      'description': description.text.trim(),
      'categorie': categorie.text.trim(),
      'prix': double.parse(prix.text.trim().replaceAll(',', '.')),
      'disponible': widget.produit?['disponible'] ?? true,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.produit == null ? 'Ajouter un produit' : 'Modifier le produit',
      ),

      content: SizedBox(
        width: 450,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                champ('Nom du produit', Icons.fastfood, nom),

                champ('Description', Icons.description, description),

                champ('Catégorie', Icons.category, categorie),

                TextFormField(
                  controller: prix,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Prix en EUR',
                    prefixIcon: const Icon(Icons.euro, color: vert),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (value) {
                    final nombre = double.tryParse(
                      (value ?? '').trim().replaceAll(',', '.'),
                    );

                    if (nombre == null || !nombre.isFinite || nombre <= 0) {
                      return 'Entrez un prix valide';
                    }

                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),

      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),

        ElevatedButton.icon(
          onPressed: enregistrer,
          icon: const Icon(Icons.save),
          label: const Text('Enregistrer'),
          style: ElevatedButton.styleFrom(
            backgroundColor: vert,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }
}
