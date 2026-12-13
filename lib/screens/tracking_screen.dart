import 'package:material_ui/material_ui.dart';

import '../services/order_service.dart';

class TrackingScreen extends StatefulWidget {
  final String commandeId;

  const TrackingScreen({super.key, required this.commandeId});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  static const Color vert = Color(0xFF087C4B);
  static const Color fond = Color(0xFFF5F7F5);

  final List<String> etapes = [
    'Confirmée',
    'En préparation',
    'Prête',
    'En livraison',
    'Livrée',
  ];

  final List<String> descriptions = [
    'Votre commande a bien été enregistrée.',
    'Le commerçant prépare votre commande.',
    'Votre commande attend un livreur.',
    'Votre livreur est en route.',
    'Votre commande a été livrée.',
  ];

  final List<IconData> icones = [
    Icons.receipt_long,
    Icons.restaurant,
    Icons.inventory_2,
    Icons.delivery_dining,
    Icons.check_circle,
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

  Map<String, dynamic>? get commande {
    return OrderService.trouverCommande(widget.commandeId);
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

  // ==========================================
  // BANNIERE DE SUIVI
  // ==========================================

  Widget banniere(String statut) {
    final index = etapes.indexOf(statut);

    final annulee = statut == 'Annulée';

    final couleur = annulee ? Colors.red.shade700 : vert;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),

      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [couleur, couleur.withAlpha(200)]),

        borderRadius: BorderRadius.circular(25),
      ),

      child: Column(
        children: [
          Icon(
            annulee
                ? Icons.cancel
                : index >= 0
                ? icones[index]
                : Icons.shopping_bag,

            color: Colors.white,
            size: 75,
          ),

          const SizedBox(height: 20),

          Text(
            statut,

            textAlign: TextAlign.center,

            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            annulee
                ? 'Votre commande a été annulée.'
                : index >= 0
                ? descriptions[index]
                : 'Statut non disponible.',

            textAlign: TextAlign.center,

            style: const TextStyle(color: Colors.white70, fontSize: 17),
          ),

          const SizedBox(height: 20),

          Text(
            'Commande #${widget.commandeId}',

            textAlign: TextAlign.center,

            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // BARRE DE PROGRESSION
  // ==========================================

  Widget progression(String statut) {
    final index = etapes.indexOf(statut);

    final valeur = index < 0 ? 0.0 : (index + 1) / etapes.length;

    return Container(
      padding: const EdgeInsets.all(22),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Progression de votre commande',

            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 18),

          LinearProgressIndicator(
            value: valeur,
            minHeight: 12,
            color: vert,
            backgroundColor: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(20),
          ),

          const SizedBox(height: 12),

          Text(
            index < 0
                ? 'Progression indisponible'
                : 'Étape ${index + 1} sur ${etapes.length}',

            style: const TextStyle(color: vert, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // ETAPES DE LIVRAISON
  // ==========================================

  Widget carteEtape({required int index, required int actuelle}) {
    final terminee = index < actuelle;

    final active = index == actuelle;

    final couleur = terminee || active ? vert : Colors.grey;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Column(
          children: [
            Container(
              width: 50,
              height: 50,

              decoration: BoxDecoration(
                color: terminee || active
                    ? const Color(0xFFE0F3E8)
                    : Colors.grey.shade100,

                shape: BoxShape.circle,

                border: Border.all(color: couleur, width: active ? 2 : 1),
              ),

              child: Icon(
                terminee ? Icons.check : icones[index],
                color: couleur,
                size: 26,
              ),
            ),

            if (index < etapes.length - 1)
              Container(
                width: 3,
                height: 40,

                color: terminee ? vert : Colors.grey.shade300,
              ),
          ],
        ),

        const SizedBox(width: 18),

        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 5),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  etapes[index],

                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: couleur,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  descriptions[index],

                  style: const TextStyle(color: Colors.grey, fontSize: 14),
                ),

                if (active)
                  Container(
                    margin: const EdgeInsets.only(top: 8),

                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),

                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F3E8),

                      borderRadius: BorderRadius.circular(20),
                    ),

                    child: const Text(
                      'Étape actuelle',

                      style: TextStyle(
                        color: vert,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget suiviCommande(String statut) {
    final actuelle = etapes.indexOf(statut);

    return Container(
      padding: const EdgeInsets.all(25),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Suivi de votre livraison',

            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 25),

          ...List.generate(
            etapes.length,
            (index) => carteEtape(index: index, actuelle: actuelle),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // INFORMATIONS
  // ==========================================

  Widget information(IconData icone, String titre, String valeur) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),

      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),

            decoration: BoxDecoration(
              color: const Color(0xFFE0F3E8),

              borderRadius: BorderRadius.circular(12),
            ),

            child: Icon(icone, color: vert, size: 25),
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  titre,

                  style: const TextStyle(color: Colors.grey, fontSize: 14),
                ),

                const SizedBox(height: 5),

                Text(
                  valeur,

                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // DETAILS DE LA COMMANDE
  // ==========================================

  Widget detailsCommande(Map<String, dynamic> data) {
    final produits = data['produits'];

    return Container(
      padding: const EdgeInsets.all(25),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Détails de la commande',

            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 25),

          information(
            Icons.storefront,
            'Commerce',
            (data['commerce'] ?? '-').toString(),
          ),

          information(
            Icons.location_on,
            'Adresse de livraison',
            (data['adresse'] ?? '-').toString(),
          ),

          information(
            Icons.phone,
            'Téléphone',
            (data['telephone'] ?? '-').toString(),
          ),

          information(
            Icons.payment,
            'Mode de paiement',
            (data['paiement'] ?? '-').toString(),
          ),

          information(
            Icons.calendar_today,
            'Date de commande',
            formaterDate(data['date']),
          ),

          if (produits is List && produits.isNotEmpty) ...[
            const Divider(),

            const Text(
              'Produits commandés',

              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            ...produits.whereType<Map>().map(
              (produit) => ListTile(
                contentPadding: EdgeInsets.zero,

                leading: const Icon(Icons.fastfood, color: vert),

                title: Text('${produit['nom'] ?? 'Produit'}'),

                trailing: Text('x${produit['quantite'] ?? 1}'),
              ),
            ),
          ],

          const Divider(),

          const SizedBox(height: 15),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total de la commande',

                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
              ),

              Text(
                montant(data['total']),

                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: vert,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // INFORMATIONS DU LIVREUR
  // ==========================================

  Widget detailsLivreur(Map<String, dynamic> data) {
    final livreur = (data['livreur'] ?? '').toString().trim();

    return Container(
      padding: const EdgeInsets.all(25),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Votre livreur',

            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              const CircleAvatar(
                radius: 35,

                backgroundColor: Color(0xFFE0F3E8),

                child: Icon(Icons.delivery_dining, color: vert, size: 38),
              ),

              const SizedBox(width: 18),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      livreur.isEmpty ? 'En attente d’un livreur' : livreur,

                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      livreur.isEmpty
                          ? 'Aucun livreur attribué'
                          : 'Livreur DZDS',

                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // LIVRAISON TERMINEE
  // ==========================================

  Widget livraisonTerminee(Map<String, dynamic> data) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),

      decoration: BoxDecoration(
        color: const Color(0xFFE0F3E8),
        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        children: [
          const Icon(Icons.check_circle, color: vert, size: 70),

          const SizedBox(height: 15),

          const Text(
            'Livraison réussie !',

            style: TextStyle(
              color: vert,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            'Livrée le : '
            '${formaterDate(data['dateLivraison'])}',

            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 10),

          const Text(
            'Merci pour votre confiance et à bientôt '
            'sur DZDS !',

            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ==========================================
  // COMMANDE INTROUVABLE
  // ==========================================

  Widget commandeIntrouvable() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            const Icon(Icons.search_off, color: Colors.grey, size: 80),

            const SizedBox(height: 20),

            const Text(
              'Commande introuvable',

              style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            const Text(
              'Cette commande n’est pas disponible.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 25),

            ElevatedButton(
              onPressed: () {
                Navigator.maybePop(context);
              },

              child: const Text('Retour'),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // INTERFACE PRINCIPALE
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final data = commande;

    final statut = (data?['statut'] ?? '').toString();

    return Scaffold(
      backgroundColor: fond,

      appBar: AppBar(
        backgroundColor: vert,
        foregroundColor: Colors.white,

        title: const Text(
          'DZDS | Suivi commande',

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

      body: data == null
          ? commandeIntrouvable()
          : SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),

                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 850),

                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,

                      children: [
                        banniere(statut),

                        const SizedBox(height: 20),

                        if (statut != 'Annulée') ...[
                          progression(statut),

                          const SizedBox(height: 20),

                          suiviCommande(statut),

                          const SizedBox(height: 20),

                          detailsLivreur(data),

                          const SizedBox(height: 20),
                        ],

                        detailsCommande(data),

                        const SizedBox(height: 20),

                        if (statut == 'Livrée') ...[
                          livraisonTerminee(data),

                          const SizedBox(height: 20),
                        ],

                        Container(
                          padding: const EdgeInsets.all(15),

                          decoration: BoxDecoration(
                            color: couleurStatut(statut).withAlpha(25),

                            borderRadius: BorderRadius.circular(15),
                          ),

                          child: Row(
                            children: [
                              Icon(Icons.sync, color: couleurStatut(statut)),

                              const SizedBox(width: 12),

                              const Expanded(
                                child: Text(
                                  'Suivi actualisé automatiquement '
                                  'dans cette application.',
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 25),

                        SizedBox(
                          height: 55,

                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.maybePop(context);
                            },

                            icon: const Icon(Icons.arrow_back),

                            label: const Text('Retour'),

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

                        const Text(
                          'DZDS - Suivi de livraison',

                          textAlign: TextAlign.center,

                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
