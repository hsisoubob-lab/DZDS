import 'package:material_ui/material_ui.dart';

import '../services/order_service.dart';
import '../services/auth_service.dart';

class DriverScreen extends StatefulWidget {
  const DriverScreen({super.key});

  @override
  State<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends State<DriverScreen> {
  static const Color vert = Color(0xFF087C4B);
  static const Color fond = Color(0xFFF5F7F5);
  static const double gainLivraison = 2.50;

  String get livreurId => AuthService.uid ?? '';

  String get nomLivreur =>
      AuthService.utilisateur?.displayName ??
      AuthService.utilisateur?.email ??
      'Livreur DZDS';

  bool disponible = false;
  bool operationEnCours = false;
  int onglet = 0;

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

  String identifiant(Map<String, dynamic> commande) {
    return commande['id'].toString();
  }

  String statut(Map<String, dynamic> commande) {
    return (commande['statut'] ?? 'Confirmée').toString();
  }

  String montant(dynamic valeur) {
    final nombre = double.tryParse(valeur.toString()) ?? 0.0;

    return '${nombre.toStringAsFixed(2)} EUR';
  }

  List<Map<String, dynamic>> get commandesDisponibles {
    if (livreurId.isEmpty) return [];
    return OrderService.commandesDisponibles;
  }

  List<Map<String, dynamic>> get commandesActives {
    if (livreurId.isEmpty) return [];

    return OrderService.livraisonsDuLivreur(livreurId)
        .where((c) => c['statut'] == 'En livraison')
        .toList();
  }

  List<Map<String, dynamic>> get historique {
    if (livreurId.isEmpty) return [];

    return OrderService.livraisonsDuLivreur(livreurId)
        .where((c) => c['statut'] == 'Livrée')
        .toList();
  }

  double get gains {
    if (livreurId.isEmpty) return 0.0;

    return OrderService.gainsDuLivreur(livreurId);
  }

  double get gainsAujourdHui {
    final maintenant = DateTime.now();

    return historique
        .where((commande) {
          final date = DateTime.tryParse(commande['dateLivraison'].toString());

          if (date == null) return false;

          final locale = date.toLocal();

          return locale.year == maintenant.year &&
              locale.month == maintenant.month &&
              locale.day == maintenant.day;
        })
        .fold<double>(
          0.0,
          (somme, commande) =>
              somme +
              (double.tryParse(commande['gainLivreur'].toString()) ?? 0.0),
        );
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

  // ACCEPTATION FIREBASE

  Future<void> accepterCommande(Map<String, dynamic> commande) async {
    if (operationEnCours) return;

    if (livreurId.isEmpty) {
      notification('Veuillez vous connecter.', couleur: Colors.red);
      return;
    }

    if (!disponible) {
      notification('Vous devez être en ligne.', couleur: Colors.orange);
      return;
    }

    setState(() {
      operationEnCours = true;
    });

    try {
      final succes = await OrderService.attribuerLivreur(
        identifiant(commande),
        nomLivreur,
        livreurId: livreurId,
      );

      if (!mounted) return;

      if (!succes) {
        notification(
          'Cette commande ne peut pas être acceptée.',
          couleur: Colors.red,
        );
        return;
      }

      setState(() {
        onglet = 1;
      });

      notification('Commande acceptée avec succès !');
    } catch (e) {
      notification('Erreur lors de l’acceptation.', couleur: Colors.red);
    } finally {
      if (mounted) {
        setState(() {
          operationEnCours = false;
        });
      }
    }
  }

  // CONFIRMATION FIREBASE

  Future<void> terminerLivraison(Map<String, dynamic> commande) async {
    if (operationEnCours) return;

    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.check_circle_outline, color: vert, size: 55),
        title: const Text('Confirmer la livraison'),
        content: const Text('Avez-vous remis la commande au client ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: vert,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );

    if (!mounted || confirmation != true) return;

    final id = identifiant(commande);
    final actuelle = OrderService.trouverCommande(id);

    if (livreurId.isEmpty ||
        actuelle == null ||
        actuelle['livreurId'] != livreurId ||
        actuelle['statut'] != 'En livraison') {
      notification(
        'Cette livraison ne peut pas être terminée.',
        couleur: Colors.red,
      );
      return;
    }

    setState(() {
      operationEnCours = true;
    });

    try {
      final succes = await OrderService.terminerLivraison(id);

      if (!mounted) return;

      if (succes) {
        notification('Livraison terminée avec succès !');
      } else {
        notification(
          'Impossible de terminer la livraison.',
          couleur: Colors.red,
        );
      }
    } catch (e) {
      notification('Erreur de connexion Firebase.', couleur: Colors.red);
    } finally {
      if (mounted) {
        setState(() {
          operationEnCours = false;
        });
      }
    }
  }

  Color couleurStatut(String valeur) {
    switch (valeur) {
      case 'Prête':
        return Colors.orange;
      case 'En livraison':
        return Colors.blue;
      case 'Livrée':
        return Colors.green;
      case 'Annulée':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget statistique(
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
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icone, color: couleur, size: 30),
          ),
          const SizedBox(height: 20),
          Text(
            valeur,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: couleur,
            ),
          ),
          const SizedBox(height: 8),
          Text(titre, style: const TextStyle(color: Colors.grey, fontSize: 15)),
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
          statistique(
            'Commandes disponibles',
            '${commandesDisponibles.length}',
            Icons.shopping_bag,
            Colors.orange,
          ),
          statistique(
            'Livraisons actives',
            '${commandesActives.length}',
            Icons.delivery_dining,
            Colors.blue,
          ),
          statistique(
            'Livraisons terminées',
            '${historique.length}',
            Icons.check_circle,
            Colors.green,
          ),
          statistique(
            'Gains aujourd’hui',
            montant(gainsAujourdHui),
            Icons.today,
            Colors.teal,
          ),
          statistique(
            'Gains totaux simulés',
            montant(gains),
            Icons.account_balance_wallet,
            vert,
          ),
          statistique(
            'Gain par livraison',
            montant(gainLivraison),
            Icons.euro,
            Colors.purple,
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

  Widget information(IconData icone, String texte) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icone, color: vert, size: 21),
          const SizedBox(width: 12),
          Expanded(child: Text(texte, style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
  }

  Widget carteCommande(
    Map<String, dynamic> commande, {
    bool active = false,
    bool livree = false,
  }) {
    final valeurStatut = statut(commande);
    final couleur = couleurStatut(valeurStatut);

    final gain = livree ? commande['gainLivreur'] ?? 0.0 : gainLivraison;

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
                    'Commande #${identifiant(commande)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
              decoration: BoxDecoration(
                color: couleur.withAlpha(25),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                valeurStatut,
                style: TextStyle(color: couleur, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 15),
            const Divider(),
            const SizedBox(height: 12),
            information(
              Icons.storefront,
              'Commerce : ${commande['commerce'] ?? '-'}',
            ),
            if (active || livree) ...[
              information(
                Icons.person,
                'Client : ${commande['client'] ?? '-'}',
              ),
              information(
                Icons.phone,
                'Téléphone : ${commande['telephone'] ?? '-'}',
              ),
              information(
                Icons.location_on,
                'Adresse : ${commande['adresse'] ?? '-'}',
              ),
            ],
            information(
              Icons.payment,
              'Paiement : ${commande['paiement'] ?? '-'}',
            ),
            information(
              Icons.calendar_today,
              'Date : ${commande['date'] ?? '-'}',
            ),
            if (livree)
              information(
                Icons.check_circle,
                'Livrée le : ${commande['dateLivraison'] ?? '-'}',
              ),
            const Divider(),
            const SizedBox(height: 12),
            Text(
              'Total commande : ${montant(commande['total'])}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: vert,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Gain livreur simulé : ${montant(gain)}',
              style: const TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 20),
            if (!livree)
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton.icon(
                  onPressed: operationEnCours
                      ? null
                      : active
                      ? () => terminerLivraison(commande)
                      : disponible
                      ? () => accepterCommande(commande)
                      : null,
                  icon: Icon(
                    active ? Icons.check_circle : Icons.delivery_dining,
                  ),
                  label: Text(
                    operationEnCours
                        ? 'Veuillez patienter...'
                        : active
                        ? 'Confirmer la livraison'
                        : 'Accepter la commande',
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
            if (!active && !livree && !disponible)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'Passez en ligne pour accepter cette commande.',
                  style: TextStyle(color: Colors.orange),
                ),
              ),
            if (livree)
              const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Livraison terminée avec succès',
                      style: TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget sectionVide(String message, IconData icone) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(35),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(icone, size: 60, color: Colors.grey),
          const SizedBox(height: 15),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget titreSection(String titre) {
    return Padding(
      padding: const EdgeInsets.only(top: 30, bottom: 18),
      child: Text(
        titre,
        style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget banniere() {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF087C4B), Color(0xFF10A66A)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          const Icon(Icons.delivery_dining, color: Colors.white, size: 65),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bienvenue, $nomLivreur',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Gérez vos livraisons avec DZDS',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget statutLivreur() {
    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: SwitchListTile(
        contentPadding: const EdgeInsets.all(18),
        secondary: Icon(
          disponible ? Icons.wifi : Icons.wifi_off,
          color: disponible ? Colors.green : Colors.grey,
          size: 32,
        ),
        title: Text(
          disponible ? 'Vous êtes en ligne' : 'Vous êtes hors ligne',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
        ),
        subtitle: Text(
          disponible
              ? 'Vous pouvez accepter des commandes'
              : 'Activez votre disponibilité',
        ),
        value: disponible,
        onChanged: operationEnCours
            ? null
            : (value) {
                if (livreurId.isEmpty) {
                  notification('Veuillez vous connecter.', couleur: Colors.red);
                  return;
                }

                setState(() {
                  disponible = value;
                });

                notification(
                  value
                      ? 'Vous êtes maintenant en ligne'
                      : 'Vous êtes maintenant hors ligne',
                );
              },
      ),
    );
  }

  Widget tableauDeBord() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        banniere(),
        const SizedBox(height: 25),
        statutLivreur(),
        titreSection('Tableau de bord'),
        statistiques(),
        titreSection('Commandes disponibles'),
        if (commandesDisponibles.isEmpty)
          sectionVide(
            'Aucune commande disponible actuellement',
            Icons.inventory_2_outlined,
          )
        else
          ...commandesDisponibles.map((commande) => carteCommande(commande)),
        titreSection('Mes livraisons actives'),
        if (commandesActives.isEmpty)
          sectionVide(
            'Vous n’avez aucune livraison active',
            Icons.delivery_dining,
          )
        else
          ...commandesActives.map(
            (commande) => carteCommande(commande, active: true),
          ),
      ],
    );
  }

  Widget espaceLivraisons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        statutLivreur(),
        titreSection('Mes livraisons actives'),
        if (commandesActives.isEmpty)
          sectionVide('Aucune livraison active', Icons.delivery_dining)
        else
          ...commandesActives.map(
            (commande) => carteCommande(commande, active: true),
          ),
        titreSection('Nouvelles commandes'),
        if (commandesDisponibles.isEmpty)
          sectionVide(
            'En attente de nouvelles commandes',
            Icons.shopping_bag_outlined,
          )
        else
          ...commandesDisponibles.map((commande) => carteCommande(commande)),
      ],
    );
  }

  Widget espaceHistorique() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titreSection('Historique des livraisons'),
        statistique(
          'Livraisons terminées',
          '${historique.length}',
          Icons.check_circle,
          Colors.green,
        ),
        const SizedBox(height: 20),
        if (historique.isEmpty)
          sectionVide('Aucune livraison terminée', Icons.history)
        else
          ...historique.map(
            (commande) => carteCommande(commande, livree: true),
          ),
      ],
    );
  }

  Widget espaceGains() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titreSection('Mes gains'),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF087C4B), Color(0xFF10A66A)],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.account_balance_wallet,
                color: Colors.white,
                size: 45,
              ),
              const SizedBox(height: 20),
              const Text(
                'Solde total simulé',
                style: TextStyle(color: Colors.white70, fontSize: 17),
              ),
              const SizedBox(height: 10),
              Text(
                montant(gains),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        statistique(
          'Gains aujourd’hui',
          montant(gainsAujourdHui),
          Icons.today,
          Colors.blue,
        ),
        const SizedBox(height: 15),
        statistique(
          'Livraisons terminées',
          '${historique.length}',
          Icons.check_circle,
          Colors.green,
        ),
        const SizedBox(height: 15),
        statistique(
          'Rémunération simulée par livraison',
          montant(gainLivraison),
          Icons.euro,
          Colors.orange,
        ),
        titreSection('Transactions'),
        if (historique.isEmpty)
          sectionVide(
            'Aucune transaction enregistrée',
            Icons.account_balance_wallet_outlined,
          )
        else
          ...historique.map(
            (commande) => Card(
              color: Colors.white,
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE1F1E7),
                  child: Icon(Icons.check, color: vert),
                ),
                title: Text('Livraison #${identifiant(commande)}'),
                subtitle: Text(
                  commande['dateLivraison']?.toString() ??
                      'Date non renseignée',
                ),
                trailing: Text(
                  '+${montant(commande['gainLivreur'])}',
                  style: const TextStyle(
                    color: vert,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 20),
        const Text(
          'Les gains affichés sont simulés. '
          'Aucun retrait bancaire réel n’est disponible.',
          style: TextStyle(color: Colors.grey, fontSize: 14),
        ),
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
          label: 'Accueil',
        ),
        NavigationDestination(
          icon: Icon(Icons.delivery_dining),
          selectedIcon: Icon(Icons.delivery_dining, color: vert),
          label: 'Livraisons',
        ),
        NavigationDestination(
          icon: Icon(Icons.history),
          selectedIcon: Icon(Icons.history, color: vert),
          label: 'Historique',
        ),
        NavigationDestination(
          icon: Icon(Icons.account_balance_wallet_outlined),
          selectedIcon: Icon(Icons.account_balance_wallet, color: vert),
          label: 'Gains',
        ),
      ],
    );
  }

  Future<void> deconnexion() async {
    if (operationEnCours) return;

    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous quitter votre espace livreur ?'),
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

      setState(() {
        disponible = false;
      });

      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    } catch (e) {
      notification(AuthService.messageErreur(e), couleur: Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fond,
      appBar: AppBar(
        title: const Text(
          'DZDS | Espace livreur',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: vert,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              await OrderService.actualiserFirebase();

              if (!mounted) return;

              actualiser();
            },
          ),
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

                      return Card(
                        color: const Color(0xFFFFE5E5),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Text(
                            'Erreur Firebase : $erreur',
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      );
                    },
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: OrderService.chargement,
                    builder: (context, charge, child) {
                      if (!charge) {
                        return const SizedBox.shrink();
                      }

                      return const Padding(
                        padding: EdgeInsets.all(15),
                        child: LinearProgressIndicator(color: vert),
                      );
                    },
                  ),
                  if (onglet == 0) tableauDeBord(),
                  if (onglet == 1) espaceLivraisons(),
                  if (onglet == 2) espaceHistorique(),
                  if (onglet == 3) espaceGains(),
                  const SizedBox(height: 30),
                  const Text(
                    'DZDS - Espace livreur | Version 1.0.0',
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
      bottomNavigationBar: menuNavigation(),
    );
  }
}
