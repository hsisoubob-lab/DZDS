import 'package:material_ui/material_ui.dart';

import '../services/order_service.dart';
import 'tracking_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const Color vert = Color(0xFF087C4B);
  static const Color fond = Color(0xFFF5F7F5);

  String filtre = 'Toutes';
  String recherche = '';

  final List<String> filtres = [
    'Toutes',
    'Confirmée',
    'En préparation',
    'Prête',
    'En livraison',
    'Livrée',
    'Annulée',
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

  // ==========================================
  // DONNEES DES COMMANDES
  // ==========================================

  List<Map<String, dynamic>> get commandes => OrderService.commandes;

  int get totalCommandes => commandes.length;

  int get commandesLivrees {
    return commandes.where((c) => c['statut'] == 'Livrée').length;
  }

  int get commandesActives {
    return commandes.where((c) {
      return c['statut'] != 'Livrée' && c['statut'] != 'Annulée';
    }).length;
  }

  double get totalDepenses {
    return commandes
        .where((c) => c['statut'] == 'Livrée')
        .fold<double>(
          0.0,
          (somme, c) => somme + (double.tryParse(c['total'].toString()) ?? 0.0),
        );
  }

  // ==========================================
  // RECHERCHE ET FILTRAGE
  // ==========================================

  List<Map<String, dynamic>> get commandesFiltrees {
    final liste = commandes.where((commande) {
      final statutValide = filtre == 'Toutes' || commande['statut'] == filtre;

      final texte = [
        commande['id'],
        commande['commerce'],
        commande['adresse'],
        commande['statut'],
        commande['paiement'],
      ].join(' ').toLowerCase();

      return statutValide && texte.contains(recherche.toLowerCase().trim());
    }).toList();

    liste.sort((a, b) {
      final dateA = convertirDate(a['date']);
      final dateB = convertirDate(b['date']);

      return dateB.compareTo(dateA);
    });

    return liste;
  }

  DateTime convertirDate(dynamic valeur) {
    if (valeur is DateTime) {
      return valeur;
    }

    return DateTime.tryParse(valeur.toString()) ??
        DateTime.fromMillisecondsSinceEpoch(0);
  }

  String montant(dynamic valeur) {
    final nombre = double.tryParse(valeur.toString()) ?? 0.0;

    return '${nombre.toStringAsFixed(2)} EUR';
  }

  String formaterDate(dynamic valeur) {
    if (valeur == null) return '-';

    final date = valeur is DateTime
        ? valeur
        : DateTime.tryParse(valeur.toString());

    if (date == null) return '-';

    final locale = date.toLocal();

    return '${locale.day.toString().padLeft(2, '0')}/'
        '${locale.month.toString().padLeft(2, '0')}/'
        '${locale.year} à '
        '${locale.hour.toString().padLeft(2, '0')}:'
        '${locale.minute.toString().padLeft(2, '0')}';
  }

  // ==========================================
  // COULEURS ET ICONES
  // ==========================================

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

  IconData iconeStatut(String statut) {
    switch (statut) {
      case 'Confirmée':
        return Icons.receipt_long;

      case 'En préparation':
        return Icons.restaurant;

      case 'Prête':
        return Icons.inventory_2;

      case 'En livraison':
        return Icons.delivery_dining;

      case 'Livrée':
        return Icons.check_circle;

      case 'Annulée':
        return Icons.cancel;

      default:
        return Icons.shopping_bag;
    }
  }

  // ==========================================
  // OUVRIR LE SUIVI
  // ==========================================

  void suivreCommande(Map<String, dynamic> commande) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            TrackingScreen(commandeId: commande['id'].toString()),
      ),
    );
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

      child: const Row(
        children: [
          Icon(Icons.history, color: Colors.white, size: 60),

          SizedBox(width: 18),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  'Mes commandes',

                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                SizedBox(height: 8),

                Text(
                  'Retrouvez et suivez vos commandes DZDS',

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
  // STATISTIQUES
  // ==========================================

  Widget carteStatistique(
    String titre,
    String valeur,
    IconData icone,
    Color couleur,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black12),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Container(
            padding: const EdgeInsets.all(12),

            decoration: BoxDecoration(
              color: couleur.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),

            child: Icon(icone, color: couleur, size: 28),
          ),

          const SizedBox(height: 15),

          Text(
            valeur,

            style: TextStyle(
              fontSize: 25,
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

        final colonnes = largeur >= 900
            ? 4
            : largeur >= 400
            ? 2
            : 1;

        final largeurCarte = (largeur - (colonnes - 1) * 12) / colonnes;

        final cartes = [
          carteStatistique(
            'Total commandes',
            '$totalCommandes',
            Icons.shopping_bag,
            vert,
          ),

          carteStatistique(
            'En cours',
            '$commandesActives',
            Icons.delivery_dining,
            Colors.orange,
          ),

          carteStatistique(
            'Livrées',
            '$commandesLivrees',
            Icons.check_circle,
            Colors.green,
          ),

          carteStatistique(
            'Total livré',
            montant(totalDepenses),
            Icons.account_balance_wallet,
            Colors.blue,
          ),
        ];

        return Wrap(
          spacing: 12,
          runSpacing: 12,

          children: cartes.map((carte) {
            return SizedBox(width: largeurCarte, child: carte);
          }).toList(),
        );
      },
    );
  }

  // ==========================================
  // RECHERCHE
  // ==========================================

  Widget barreRecherche() {
    return TextField(
      onChanged: (valeur) {
        setState(() {
          recherche = valeur;
        });
      },

      decoration: InputDecoration(
        hintText: 'Rechercher une commande...',
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: Colors.white,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget menuFiltres() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,

      children: filtres.map((statut) {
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
    );
  }

  // ==========================================
  // INFORMATIONS
  // ==========================================

  Widget information(IconData icone, String texte) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: Row(
        children: [
          Icon(icone, color: Colors.grey, size: 20),

          const SizedBox(width: 12),

          Expanded(child: Text(texte, style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
  }

  // ==========================================
  // CARTE COMMANDE
  // ==========================================

  Widget carteCommande(Map<String, dynamic> commande) {
    final statut = (commande['statut'] ?? 'Confirmée').toString();

    final couleur = couleurStatut(statut);

    final produits = commande['produits'];

    final terminee = statut == 'Livrée' || statut == 'Annulée';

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
                Container(
                  padding: const EdgeInsets.all(15),

                  decoration: BoxDecoration(
                    color: couleur.withAlpha(25),

                    borderRadius: BorderRadius.circular(15),
                  ),

                  child: Icon(iconeStatut(statut), color: couleur, size: 30),
                ),

                const SizedBox(width: 15),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        'Commande #${commande['id']}',

                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        formaterDate(commande['date']),

                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),

              decoration: BoxDecoration(
                color: couleur.withAlpha(25),
                borderRadius: BorderRadius.circular(25),
              ),

              child: Text(
                statut,

                style: TextStyle(color: couleur, fontWeight: FontWeight.bold),
              ),
            ),

            const Divider(height: 30),

            information(
              Icons.storefront,
              'Commerce : ${commande['commerce'] ?? '-'}',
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
                (produit) => ListTile(
                  contentPadding: EdgeInsets.zero,

                  leading: const Icon(Icons.fastfood, color: vert),

                  title: Text('${produit['nom'] ?? 'Produit'}'),

                  trailing: Text('x${produit['quantite'] ?? 1}'),
                ),
              ),
            ],

            if (statut == 'Livrée')
              information(
                Icons.check_circle,
                'Livrée le : '
                '${formaterDate(commande['dateLivraison'])}',
              ),

            const Divider(height: 25),

            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total',

                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),

                Text(
                  montant(commande['total']),

                  style: const TextStyle(
                    color: vert,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 52,

              child: ElevatedButton.icon(
                onPressed: () => suivreCommande(commande),

                icon: Icon(terminee ? Icons.visibility : Icons.delivery_dining),

                label: Text(
                  terminee ? 'Voir les détails' : 'Suivre ma commande',
                ),

                style: ElevatedButton.styleFrom(
                  backgroundColor: vert,
                  foregroundColor: Colors.white,

                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // HISTORIQUE VIDE
  // ==========================================

  Widget historiqueVide() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        children: [
          const Icon(Icons.shopping_bag_outlined, color: Colors.grey, size: 80),

          const SizedBox(height: 20),

          Text(
            commandes.isEmpty ? 'Aucune commande' : 'Aucun résultat',

            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          Text(
            commandes.isEmpty
                ? 'Vos prochaines commandes '
                      'apparaîtront ici.'
                : 'Aucune commande ne correspond '
                      'à votre recherche.',

            textAlign: TextAlign.center,

            style: const TextStyle(color: Colors.grey, fontSize: 16),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // INTERFACE PRINCIPALE
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final liste = commandesFiltrees;

    return Scaffold(
      backgroundColor: fond,

      appBar: AppBar(
        backgroundColor: vert,
        foregroundColor: Colors.white,

        title: const Text(
          'DZDS | Mes commandes',

          style: TextStyle(fontWeight: FontWeight.bold),
        ),

        actions: [
          IconButton(
            tooltip: 'Actualiser',
            icon: const Icon(Icons.refresh),
            onPressed: actualiser,
          ),
        ],
      ),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),

            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,

                children: [
                  banniere(),

                  const SizedBox(height: 25),

                  statistiques(),

                  const SizedBox(height: 25),

                  barreRecherche(),

                  const SizedBox(height: 18),

                  menuFiltres(),

                  const SizedBox(height: 25),

                  const Text(
                    'Historique des commandes',

                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    '${liste.length} commande(s)',

                    style: const TextStyle(color: Colors.grey),
                  ),

                  const SizedBox(height: 20),

                  if (liste.isEmpty)
                    historiqueVide()
                  else
                    ...liste.map(carteCommande),

                  const SizedBox(height: 25),

                  const Text(
                    'DZDS - Historique des commandes',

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
    );
  }
}
