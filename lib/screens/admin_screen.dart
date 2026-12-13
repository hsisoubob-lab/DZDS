import 'package:material_ui/material_ui.dart';

import '../services/order_service.dart';
import '../services/auth_service.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  static const Color vert = Color(0xFF087C4B);
  static const Color fond = Color(0xFFF5F7F5);

  int onglet = 0;
  String filtre = 'Toutes';
  String recherche = '';
  bool deconnexionEnCours = false;

  final TextEditingController rechercheController = TextEditingController();

  final List<String> statuts = [
    'Confirmée',
    'En préparation',
    'Prête',
    'En livraison',
    'Livrée',
    'Annulée',
  ];

  String get nomAdmin =>
      AuthService.utilisateur?.displayName ??
      AuthService.utilisateur?.email ??
      'Administrateur';

  @override
  void initState() {
    super.initState();
    OrderService.notifications.addListener(actualiser);
  }

  @override
  void dispose() {
    OrderService.notifications.removeListener(actualiser);
    rechercheController.dispose();
    super.dispose();
  }

  void actualiser() {
    if (mounted) {
      setState(() {});
    }
  }

  List<Map<String, dynamic>> get commandes => OrderService.commandes;

  int get totalCommandes => commandes.length;

  int compter(String statut) {
    return commandes.where((c) => c['statut'] == statut).length;
  }

  int get commandesLivrees => compter('Livrée');

  int get commandesAnnulees => compter('Annulée');

  int get commandesActives =>
      totalCommandes - commandesLivrees - commandesAnnulees;

  double nombre(dynamic valeur) {
    return double.tryParse(valeur.toString()) ?? 0.0;
  }

  String montant(dynamic valeur) {
    return '${nombre(valeur).toStringAsFixed(2)} EUR';
  }

  double get chiffreAffaires {
    return commandes
        .where((c) => c['statut'] == 'Livrée')
        .fold<double>(0.0, (somme, c) => somme + nombre(c['total']));
  }

  double get gainsLivreurs {
    return commandes
        .where((c) => c['statut'] == 'Livrée')
        .fold<double>(0.0, (somme, c) => somme + nombre(c['gainLivreur']));
  }

  double get panierMoyen {
    if (commandesLivrees == 0) return 0;
    return chiffreAffaires / commandesLivrees;
  }

  double get tauxLivraison {
    if (totalCommandes == 0) return 0;
    return commandesLivrees / totalCommandes * 100;
  }

  // ==========================================
  // COMMERCANTS
  // ==========================================

  List<String> get commercants {
    final noms = <String>{};

    for (final commande in commandes) {
      final nom = (commande['commerce'] ?? '').toString().trim();

      if (nom.isNotEmpty) {
        noms.add(nom);
      }
    }

    return noms.toList()..sort();
  }

  List<Map<String, dynamic>> commandesCommerce(String commerce) {
    return commandes.where((c) => c['commerce'] == commerce).toList();
  }

  double ventesCommerce(String commerce) {
    return commandesCommerce(commerce)
        .where((c) => c['statut'] == 'Livrée')
        .fold<double>(0.0, (somme, c) => somme + nombre(c['total']));
  }

  // ==========================================
  // LIVREURS
  // ==========================================

  Map<String, String> get livreurs {
    final resultat = <String, String>{};

    for (final commande in commandes) {
      final id = (commande['livreurId'] ?? '').toString();

      final nom = (commande['livreur'] ?? '').toString();

      if (id.isNotEmpty) {
        resultat[id] = nom.isEmpty ? 'Livreur DZDS' : nom;
      }
    }

    return resultat;
  }

  List<Map<String, dynamic>> livraisonsLivreur(String id) {
    return commandes.where((c) => c['livreurId'] == id).toList();
  }

  double gainsLivreur(String id) {
    return livraisonsLivreur(id)
        .where((c) => c['statut'] == 'Livrée')
        .fold<double>(0.0, (somme, c) => somme + nombre(c['gainLivreur']));
  }

  // ==========================================
  // CLIENTS
  // ==========================================

  Map<String, String> get clients {
    final resultat = <String, String>{};

    for (final commande in commandes) {
      final telephone = (commande['telephone'] ?? '').toString().trim();

      final nom = (commande['client'] ?? '').toString().trim();

      if (telephone.isNotEmpty) {
        resultat[telephone] = nom.isEmpty ? 'Client DZDS' : nom;
      }
    }

    return resultat;
  }

  List<Map<String, dynamic>> commandesClient(String telephone) {
    return commandes.where((c) {
      return (c['telephone'] ?? '').toString().trim() == telephone;
    }).toList();
  }

  // ==========================================
  // RECHERCHE ET FILTRES
  // ==========================================

  List<Map<String, dynamic>> get commandesFiltrees {
    return commandes.where((commande) {
      final statutValide = filtre == 'Toutes' || commande['statut'] == filtre;

      final texte = [
        commande['id'],
        commande['client'],
        commande['commerce'],
        commande['livreur'],
        commande['livreurId'],
        commande['adresse'],
        commande['telephone'],
        commande['paiement'],
      ].join(' ').toLowerCase();

      return statutValide && texte.contains(recherche.toLowerCase().trim());
    }).toList();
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

  String formaterDate(dynamic valeur) {
    if (valeur == null) {
      return 'Non disponible';
    }

    final date = valeur is DateTime
        ? valeur
        : DateTime.tryParse(valeur.toString());

    if (date == null) {
      return 'Non disponible';
    }

    final locale = date.toLocal();

    return '${locale.day.toString().padLeft(2, '0')}/'
        '${locale.month.toString().padLeft(2, '0')}/'
        '${locale.year} à '
        '${locale.hour.toString().padLeft(2, '0')}:'
        '${locale.minute.toString().padLeft(2, '0')}';
  }

  // ==========================================
  // MODIFICATION DES COMMANDES
  // ==========================================

  List<String> transitionsAutorisees(Map<String, dynamic> commande) {
    switch (commande['statut']) {
      case 'Confirmée':
        return ['Confirmée', 'En préparation', 'Annulée'];

      case 'En préparation':
        return ['En préparation', 'Prête', 'Annulée'];

      case 'Prête':
        return ['Prête', 'Annulée'];

      case 'En livraison':
        return ['En livraison', 'Livrée'];

      case 'Livrée':
        return ['Livrée'];

      case 'Annulée':
        return ['Annulée'];

      default:
        return [];
    }
  }

  Future<void> modifierCommande(Map<String, dynamic> commande) async {
    final choix = transitionsAutorisees(commande);

    if (choix.length <= 1) {
      notification('Aucune modification disponible.', couleur: Colors.orange);
      return;
    }

    String nouveauStatut = commande['statut'].toString();

    final resultat = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, modifierEtat) {
            return AlertDialog(
              title: const Text('Modifier le statut'),
              content: DropdownButtonFormField<String>(
                initialValue: nouveauStatut,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Statut de la commande',
                  border: OutlineInputBorder(),
                ),
                items: choix.map((statut) {
                  return DropdownMenuItem(value: statut, child: Text(statut));
                }).toList(),
                onChanged: (valeur) {
                  if (valeur != null) {
                    modifierEtat(() {
                      nouveauStatut = valeur;
                    });
                  }
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: vert,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(dialogContext, nouveauStatut),
                  child: const Text('Enregistrer'),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted || resultat == null) return;

    final id = commande['id'].toString();

    final actuelle = OrderService.trouverCommande(id);

    if (actuelle == null) {
      notification('Commande introuvable.', couleur: Colors.red);
      return;
    }

    if (actuelle['statut'] == resultat) return;

    if (!transitionsAutorisees(actuelle).contains(resultat)) {
      notification('Modification impossible.', couleur: Colors.red);
      return;
    }

    switch (resultat) {
      case 'En préparation':
        OrderService.accepterCommande(id);
        break;

      case 'Prête':
        OrderService.commandePrete(id);
        break;

      case 'Livrée':
        OrderService.terminerLivraison(id);
        break;

      case 'Annulée':
        OrderService.annulerCommande(id);
        break;
    }

    if (OrderService.trouverCommande(id)?['statut'] == resultat) {
      notification('Statut mis à jour avec succès');
    } else {
      notification('Modification impossible.', couleur: Colors.red);
    }
  }

  // ==========================================
  // SUPPRESSION DES COMMANDES
  // ==========================================

  Future<void> supprimerCommande(Map<String, dynamic> commande) async {
    if (commande['statut'] != 'Annulée') {
      notification(
        'Seules les commandes annulées peuvent être supprimées.',
        couleur: Colors.orange,
      );
      return;
    }

    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.warning_amber, color: Colors.red, size: 50),
        title: const Text('Supprimer la commande'),
        content: const Text(
          'Voulez-vous vraiment supprimer cette commande ? '
          'Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (!mounted || confirmation != true) return;

    final id = commande['id'].toString();

    if (OrderService.trouverCommande(id)?['statut'] != 'Annulée') {
      notification('Suppression impossible.', couleur: Colors.red);
      return;
    }

    OrderService.supprimerCommande(id);

    notification('Commande supprimée');
  }

  // ==========================================
  // COMPOSANTS GRAPHIQUES
  // ==========================================

  Widget titreSection(String titre) {
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 18),
      child: Text(
        titre,
        style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget carteStatistique({
    required String titre,
    required String valeur,
    required IconData icone,
    required Color couleur,
  }) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: couleur.withAlpha(25),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icone, color: couleur, size: 30),
          ),
          const SizedBox(height: 18),
          Text(
            valeur,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: couleur,
            ),
          ),
          const SizedBox(height: 7),
          Text(titre, style: const TextStyle(fontSize: 15, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget grilleStatistiques(List<Widget> cartes) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final largeur = contraintes.maxWidth;

        final colonnes = largeur >= 1050
            ? 4
            : largeur >= 750
            ? 3
            : largeur >= 450
            ? 2
            : 1;

        final largeurCarte = (largeur - (colonnes - 1) * 15) / colonnes;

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

  Widget information(IconData icone, String texte) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icone, size: 21, color: Colors.grey),
          const SizedBox(width: 12),
          Expanded(child: Text(texte, style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
  }

  Widget sectionVide(String message, IconData icone) {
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
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // CARTE COMMANDE
  // ==========================================

  Widget carteCommande(Map<String, dynamic> commande) {
    final statut = (commande['statut'] ?? '').toString();

    final couleur = couleurStatut(statut);

    final produits = commande['produits'];

    final livreur = (commande['livreur'] ?? '').toString();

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
                if (statut == 'Annulée')
                  IconButton(
                    tooltip: 'Supprimer',
                    onPressed: () => supprimerCommande(commande),
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                  ),
              ],
            ),
            const Divider(height: 30),
            information(
              Icons.calendar_today,
              'Date : ${formaterDate(commande['date'])}',
            ),
            information(Icons.person, 'Client : ${commande['client'] ?? '-'}'),
            information(
              Icons.storefront,
              'Commerce : ${commande['commerce'] ?? '-'}',
            ),
            information(
              Icons.delivery_dining,
              'Livreur : ${livreur.isEmpty ? 'Non attribué' : livreur}',
            ),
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
            if (produits is List && produits.isNotEmpty) ...[
              const Divider(),
              const Text(
                'Produits commandés',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...produits.whereType<Map>().map(
                (produit) => information(
                  Icons.fastfood,
                  '${produit['nom'] ?? 'Produit'} '
                  'x${produit['quantite'] ?? 1}',
                ),
              ),
            ],
            if (statut == 'Livrée')
              information(
                Icons.check_circle,
                'Livrée le : ${formaterDate(commande['dateLivraison'])}',
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: couleur.withAlpha(25),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Text(
                    statut,
                    style: TextStyle(
                      color: couleur,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  montant(commande['total']),
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: vert,
                  ),
                ),
              ],
            ),
            if (statut == 'Livrée') ...[
              const SizedBox(height: 15),
              Text(
                'Gain livreur : ${montant(commande['gainLivreur'])}',
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (transitionsAutorisees(commande).length > 1)
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () => modifierCommande(commande),
                  icon: const Icon(Icons.edit),
                  label: const Text('Modifier le statut'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: vert,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // BANNIERE ADMINISTRATEUR
  // ==========================================

  Widget banniere() {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF087C4B), Color(0xFF12A66A)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          const Icon(Icons.admin_panel_settings, color: Colors.white, size: 60),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bienvenue, $nomAdmin',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Supervisez votre plateforme DZDS',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TABLEAU DE BORD
  // ==========================================

  Widget tableauDeBord() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        banniere(),
        titreSection('Vue d’ensemble'),
        grilleStatistiques([
          carteStatistique(
            titre: 'Total des commandes',
            valeur: '$totalCommandes',
            icone: Icons.shopping_bag,
            couleur: vert,
          ),
          carteStatistique(
            titre: 'Commandes actives',
            valeur: '$commandesActives',
            icone: Icons.pending_actions,
            couleur: Colors.orange,
          ),
          carteStatistique(
            titre: 'Nouvelles commandes',
            valeur: '${compter('Confirmée')}',
            icone: Icons.notifications_active,
            couleur: Colors.orange,
          ),
          carteStatistique(
            titre: 'En préparation',
            valeur: '${compter('En préparation')}',
            icone: Icons.restaurant,
            couleur: Colors.blue,
          ),
          carteStatistique(
            titre: 'Prêtes à livrer',
            valeur: '${compter('Prête')}',
            icone: Icons.inventory_2,
            couleur: Colors.teal,
          ),
          carteStatistique(
            titre: 'En livraison',
            valeur: '${compter('En livraison')}',
            icone: Icons.delivery_dining,
            couleur: Colors.purple,
          ),
          carteStatistique(
            titre: 'Commandes livrées',
            valeur: '$commandesLivrees',
            icone: Icons.check_circle,
            couleur: Colors.green,
          ),
          carteStatistique(
            titre: 'Commandes annulées',
            valeur: '$commandesAnnulees',
            icone: Icons.cancel,
            couleur: Colors.red,
          ),
        ]),
        titreSection('Performances financières'),
        grilleStatistiques([
          carteStatistique(
            titre: 'Ventes livrées simulées',
            valeur: montant(chiffreAffaires),
            icone: Icons.account_balance_wallet,
            couleur: vert,
          ),
          carteStatistique(
            titre: 'Gains des livreurs',
            valeur: montant(gainsLivreurs),
            icone: Icons.payments,
            couleur: Colors.blue,
          ),
          carteStatistique(
            titre: 'Panier moyen livré',
            valeur: montant(panierMoyen),
            icone: Icons.shopping_cart,
            couleur: Colors.orange,
          ),
          carteStatistique(
            titre: 'Taux de livraison',
            valeur: '${tauxLivraison.toStringAsFixed(1)} %',
            icone: Icons.analytics,
            couleur: Colors.green,
          ),
        ]),
        titreSection('Utilisateurs identifiés'),
        grilleStatistiques([
          carteStatistique(
            titre: 'Commerçants avec commandes',
            valeur: '${commercants.length}',
            icone: Icons.storefront,
            couleur: Colors.orange,
          ),
          carteStatistique(
            titre: 'Livreurs avec commandes',
            valeur: '${livreurs.length}',
            icone: Icons.delivery_dining,
            couleur: Colors.blue,
          ),
          carteStatistique(
            titre: 'Clients avec commandes',
            valeur: '${clients.length}',
            icone: Icons.people,
            couleur: vert,
          ),
        ]),
        titreSection('Commandes récentes'),
        if (commandes.isEmpty)
          sectionVide(
            'Aucune commande enregistrée',
            Icons.shopping_bag_outlined,
          )
        else
          ...commandes.take(3).map(carteCommande),
      ],
    );
  }

  // ==========================================
  // GESTION DES COMMANDES
  // ==========================================

  Widget gestionCommandes() {
    final liste = commandesFiltrees;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titreSection('Gestion des commandes'),
        TextField(
          controller: rechercheController,
          onChanged: (valeur) {
            setState(() {
              recherche = valeur;
            });
          },
          decoration: InputDecoration(
            hintText: 'Rechercher une commande...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              tooltip: 'Effacer',
              icon: const Icon(Icons.clear),
              onPressed: () {
                rechercheController.clear();

                setState(() {
                  recherche = '';
                });
              },
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: ['Toutes', ...statuts].map((statut) {
            return ChoiceChip(
              label: Text(statut),
              selected: filtre == statut,
              selectedColor: vert,
              labelStyle: TextStyle(
                color: filtre == statut ? Colors.white : Colors.black87,
              ),
              checkmarkColor: Colors.white,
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
          sectionVide('Aucune commande disponible', Icons.inventory_2_outlined)
        else
          ...liste.map(carteCommande),
      ],
    );
  }

  // ==========================================
  // CARTE UTILISATEUR
  // ==========================================

  Widget carteUtilisateur({
    required String nom,
    required IconData icone,
    required List<Widget> informations,
    required String rechercheCommande,
  }) {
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
                CircleAvatar(
                  radius: 30,
                  backgroundColor: const Color(0xFFE1F1E7),
                  child: Icon(icone, color: vert, size: 32),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Text(
                    nom,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 30),
            ...informations,
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {
                rechercheController.text = rechercheCommande;

                setState(() {
                  recherche = rechercheCommande;
                  filtre = 'Toutes';
                  onglet = 1;
                });
              },
              icon: const Icon(Icons.visibility),
              label: const Text('Voir les commandes'),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // GESTION DES COMMERCANTS
  // ==========================================

  Widget gestionCommercants() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titreSection('Commerçants'),
        carteStatistique(
          titre: 'Commerçants avec commandes',
          valeur: '${commercants.length}',
          icone: Icons.storefront,
          couleur: vert,
        ),
        const SizedBox(height: 20),
        if (commercants.isEmpty)
          sectionVide('Aucun commerçant identifié', Icons.storefront)
        else
          ...commercants.map((commerce) {
            final liste = commandesCommerce(commerce);

            final livrees = liste.where((c) => c['statut'] == 'Livrée').length;

            return carteUtilisateur(
              nom: commerce,
              icone: Icons.storefront,
              rechercheCommande: commerce,
              informations: [
                information(
                  Icons.shopping_bag,
                  'Total commandes : ${liste.length}',
                ),
                information(Icons.check_circle, 'Commandes livrées : $livrees'),
                information(
                  Icons.account_balance_wallet,
                  'Ventes : ${montant(ventesCommerce(commerce))}',
                ),
              ],
            );
          }),
      ],
    );
  }

  // ==========================================
  // GESTION DES LIVREURS
  // ==========================================

  Widget gestionLivreurs() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titreSection('Livreurs'),
        grilleStatistiques([
          carteStatistique(
            titre: 'Livreurs identifiés',
            valeur: '${livreurs.length}',
            icone: Icons.delivery_dining,
            couleur: vert,
          ),
          carteStatistique(
            titre: 'Livraisons en cours',
            valeur: '${compter('En livraison')}',
            icone: Icons.local_shipping,
            couleur: Colors.blue,
          ),
          carteStatistique(
            titre: 'Gains cumulés simulés',
            valeur: montant(gainsLivreurs),
            icone: Icons.payments,
            couleur: Colors.green,
          ),
        ]),
        const SizedBox(height: 20),
        if (livreurs.isEmpty)
          sectionVide('Aucun livreur identifié', Icons.delivery_dining)
        else
          ...livreurs.entries.map((livreur) {
            final liste = livraisonsLivreur(livreur.key);

            final actives = liste
                .where((c) => c['statut'] == 'En livraison')
                .length;

            final terminees = liste
                .where((c) => c['statut'] == 'Livrée')
                .length;

            return carteUtilisateur(
              nom: livreur.value,
              icone: Icons.delivery_dining,
              rechercheCommande: livreur.key,
              informations: [
                information(Icons.badge, 'Identifiant : ${livreur.key}'),
                information(
                  Icons.local_shipping,
                  'Livraisons actives : $actives',
                ),
                information(
                  Icons.check_circle,
                  'Livraisons terminées : $terminees',
                ),
                information(
                  Icons.account_balance_wallet,
                  'Gains simulés : ${montant(gainsLivreur(livreur.key))}',
                ),
              ],
            );
          }),
      ],
    );
  }

  // ==========================================
  // GESTION DES CLIENTS
  // ==========================================

  Widget gestionClients() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titreSection('Clients'),
        carteStatistique(
          titre: 'Clients identifiés par téléphone',
          valeur: '${clients.length}',
          icone: Icons.people,
          couleur: vert,
        ),
        const SizedBox(height: 20),
        if (clients.isEmpty)
          sectionVide('Aucun client enregistré', Icons.people_outline)
        else
          ...clients.entries.map((client) {
            final liste = commandesClient(client.key);

            final depenses = liste
                .where((c) => c['statut'] == 'Livrée')
                .fold<double>(0.0, (somme, c) => somme + nombre(c['total']));

            return carteUtilisateur(
              nom: client.value,
              icone: Icons.person,
              rechercheCommande: client.key,
              informations: [
                information(Icons.phone, 'Téléphone : ${client.key}'),
                information(Icons.shopping_bag, 'Commandes : ${liste.length}'),
                information(
                  Icons.payments,
                  'Total livré : ${montant(depenses)}',
                ),
              ],
            );
          }),
      ],
    );
  }

  // ==========================================
  // NAVIGATION
  // ==========================================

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
          label: 'Accueil',
        ),
        NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long, color: vert),
          label: 'Commandes',
        ),
        NavigationDestination(
          icon: Icon(Icons.storefront),
          selectedIcon: Icon(Icons.storefront, color: vert),
          label: 'Commerces',
        ),
        NavigationDestination(
          icon: Icon(Icons.delivery_dining),
          selectedIcon: Icon(Icons.delivery_dining, color: vert),
          label: 'Livreurs',
        ),
        NavigationDestination(
          icon: Icon(Icons.people_outline),
          selectedIcon: Icon(Icons.people, color: vert),
          label: 'Clients',
        ),
      ],
    );
  }

  // ==========================================
  // DECONNEXION FIREBASE
  // ==========================================

  Future<void> deconnexion() async {
    if (deconnexionEnCours) return;

    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous quitter l’espace administrateur ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: vert,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );

    if (!mounted || confirmation != true) return;

    setState(() {
      deconnexionEnCours = true;
    });

    try {
      await AuthService.deconnexion();

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    } catch (erreur) {
      if (!mounted) return;

      notification(AuthService.messageErreur(erreur), couleur: Colors.red);
    } finally {
      if (mounted) {
        setState(() {
          deconnexionEnCours = false;
        });
      }
    }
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
          'DZDS | Administration',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              actualiser();
              notification('Données actualisées');
            },
          ),
          if (deconnexionEnCours)
            const Padding(
              padding: EdgeInsets.all(15),
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Déconnexion',
              icon: const Icon(Icons.logout),
              onPressed: deconnexion,
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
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
                  if (onglet == 2) gestionCommercants(),
                  if (onglet == 3) gestionLivreurs(),
                  if (onglet == 4) gestionClients(),
                  const SizedBox(height: 35),
                  const Text(
                    'DZDS Administration - Version 1.0.0',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Plateforme de démonstration',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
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
