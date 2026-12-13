import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OrderService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static final List<Map<String, dynamic>> commandes = [];

  static const String cle = 'dzds_commandes';

  static final ValueNotifier<int> notifications = ValueNotifier<int>(0);

  static final ValueNotifier<String?> erreurSauvegarde = ValueNotifier<String?>(
    null,
  );

  static final ValueNotifier<bool> chargement = ValueNotifier<bool>(false);

  static StreamSubscription<User?>? _authSubscription;

  static final List<StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _subscriptions = [];

  static final Map<String, Map<String, Map<String, dynamic>>> _sources = {};

  static int _session = 0;

  static String _role = '';

  static String _commerceId = '';

  static String _uid = '';

  static CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('orders');

  static const List<String> statuts = [
    'Confirmée',
    'En préparation',
    'Prête',
    'En livraison',
    'Livrée',
    'Annulée',
  ];

  static void notifier() {
    notifications.value++;
  }

  static void _erreur(Object erreur) {
    erreurSauvegarde.value = erreur.toString();

    debugPrint('DZDS Firestore : $erreur');

    notifier();
  }

  static String _utilisateurConnecte() {
    final utilisateur = _auth.currentUser;

    if (utilisateur == null) {
      throw StateError('Utilisateur non connecté.');
    }

    return utilisateur.uid;
  }

  static double _nombre(dynamic valeur) {
    if (valeur is num) {
      return valeur.toDouble();
    }

    return double.tryParse(valeur.toString()) ?? 0.0;
  }

  static DateTime _date(dynamic valeur) {
    if (valeur is Timestamp) {
      return valeur.toDate();
    }

    if (valeur is DateTime) {
      return valeur;
    }

    return DateTime.tryParse(valeur?.toString() ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0);
  }

  static Map<String, dynamic> _normaliser(
    String id,
    Map<String, dynamic> donnees,
  ) {
    final commande = Map<String, dynamic>.from(donnees);

    commande['id'] = id;

    commande['date'] = _date(commande['date']);

    commande['total'] = _nombre(commande['total']);

    commande['gainLivreur'] = _nombre(commande['gainLivreur']);

    if (commande['dateLivraison'] != null) {
      commande['dateLivraison'] = _date(commande['dateLivraison'])
          .toIso8601String();
    }

    if (commande['derniereModification'] != null) {
      commande['derniereModification'] = _date(commande['derniereModification'])
          .toIso8601String();
    }

    commande['statut'] ??= 'Confirmée';
    commande['produits'] ??= [];
    commande['commerce'] ??= '';
    commande['commerceId'] ??= '';
    commande['client'] ??= '';
    commande['clientId'] ??= '';
    commande['livreur'] ??= '';
    commande['livreurId'] ??= '';
    commande['telephone'] ??= '';
    commande['adresse'] ??= '';
    commande['paiement'] ??= 'Espèces à la livraison';

    return commande;
  }

  // ==========================================
  // AUTHENTIFICATION ET SYNCHRONISATION
  // ==========================================

  static Future<void> chargerCommandes() async {
    _authSubscription ??= _auth.authStateChanges().listen(
      (utilisateur) {
        unawaited(_connecter(utilisateur));
      },
      onError: (Object erreur) {
        _erreur(erreur);
      },
    );
  }

  static Future<void> _arreterEcoutes() async {
    final anciennes = List.of(_subscriptions);

    _subscriptions.clear();

    for (final abonnement in anciennes) {
      await abonnement.cancel();
    }
  }

  static Future<void> _connecter(User? utilisateur) async {
    final session = ++_session;

    _uid = '';
    _role = '';
    _commerceId = '';

    _sources.clear();
    commandes.clear();

    erreurSauvegarde.value = null;
    chargement.value = utilisateur != null;

    notifier();

    try {
      await _arreterEcoutes();

      if (session != _session) return;

      if (utilisateur == null) {
        chargement.value = false;
        return;
      }

      final profil = await _db.collection('users').doc(utilisateur.uid).get();

      if (session != _session) return;

      final donnees = profil.data();

      if (donnees == null) {
        throw StateError('Profil Firebase introuvable.');
      }

      _uid = utilisateur.uid;

      _role = (donnees['role'] ?? '').toString();

      _commerceId = (donnees['commerceId'] ?? '').toString();

      switch (_role) {
        case 'admin':
          _ecouter('administration', _collection, session);
          break;

        case 'client':
          _ecouter(
            'client',
            _collection.where('clientId', isEqualTo: _uid),
            session,
          );
          break;

        case 'commercant':
        case 'merchant':
          if (_commerceId.isEmpty) {
            throw StateError('Aucun commerce associé à ce compte.');
          }

          _ecouter(
            'commerce',
            _collection.where('commerceId', isEqualTo: _commerceId),
            session,
          );
          break;

        case 'livreur':
        case 'driver':
          _ecouter(
            'livraisons',
            _collection.where('livreurId', isEqualTo: _uid),
            session,
          );

          _ecouter(
            'disponibles',
            _collection
                .where('statut', isEqualTo: 'Prête')
                .where('livreurId', isEqualTo: ''),
            session,
          );
          break;

        default:
          throw StateError('Rôle utilisateur non autorisé.');
      }
    } catch (erreur) {
      if (session == _session) {
        chargement.value = false;
        _erreur(erreur);
      }
    }
  }

  static void _ecouter(
    String source,
    Query<Map<String, dynamic>> requete,
    int session,
  ) {
    final abonnement = requete.snapshots().listen(
      (snapshot) {
        if (session != _session) return;

        final resultat = <String, Map<String, dynamic>>{};

        for (final document in snapshot.docs) {
          resultat[document.id] = _normaliser(document.id, document.data());
        }

        _sources[source] = resultat;

        _reconstruireCommandes();

        chargement.value = false;
      },
      onError: (Object erreur) {
        if (session != _session) return;

        _sources.remove(source);

        _reconstruireCommandes();

        chargement.value = false;

        _erreur(erreur);
      },
    );

    _subscriptions.add(abonnement);
  }

  static void _reconstruireCommandes() {
    final resultat = <String, Map<String, dynamic>>{};

    for (final source in _sources.values) {
      resultat.addAll(source);
    }

    commandes
      ..clear()
      ..addAll(resultat.values);

    commandes.sort((a, b) => _date(b['date']).compareTo(_date(a['date'])));

    notifier();
  }

  static Future<void> sauvegarderCommandes() async {
    // Les écritures sont effectuées directement
    // dans Firestore par chaque opération.
  }

  static Future<void> actualiserFirebase() async {
    await _connecter(_auth.currentUser);
  }

  static Future<void> fermer() async {
    _session++;

    await _authSubscription?.cancel();

    _authSubscription = null;

    await _arreterEcoutes();

    _sources.clear();
    commandes.clear();

    _uid = '';
    _role = '';
    _commerceId = '';

    chargement.value = false;

    notifier();
  }

  // ==========================================
  // CREATION D'UNE COMMANDE
  // ==========================================

  static Future<String> ajouterCommande({
    required double total,
    required String adresse,
    required String telephone,
    required String paiement,
    String commerce = 'Pizza Délices',
    String commerceId = 'pizza_delices',
    String client = '',
    List<Map<String, dynamic>>? produits,
    List<Map<String, dynamic>>? panier,
  }) async {
    try {
      final uid = _utilisateurConnecte();

      if (!total.isFinite || total <= 0) {
        throw ArgumentError('Total invalide.');
      }

      if (adresse.trim().isEmpty || telephone.trim().isEmpty) {
        throw ArgumentError('Adresse et téléphone obligatoires.');
      }

      if (commerceId.trim().isEmpty) {
        throw ArgumentError('Identifiant du commerce obligatoire.');
      }

      final document = _collection.doc();

      final articles = produits ?? panier ?? [];

      final nomClient = client.trim().isNotEmpty
          ? client.trim()
          : _auth.currentUser?.displayName ?? 'Client DZDS';

      await document.set({
        'id': document.id,
        'date': FieldValue.serverTimestamp(),
        'client': nomClient,
        'clientId': uid,
        'commerce': commerce,
        'commerceId': commerceId,
        'total': total,
        'adresse': adresse.trim(),
        'telephone': telephone.trim(),
        'paiement': paiement,
        'statut': 'Confirmée',
        'produits': articles.map((p) => Map<String, dynamic>.from(p)).toList(),
        'livreur': '',
        'livreurId': '',
        'gainLivreur': 0.0,
        'dateLivraison': null,
        'derniereModification': FieldValue.serverTimestamp(),
      });

      erreurSauvegarde.value = null;

      return document.id;
    } catch (erreur) {
      _erreur(erreur);
      rethrow;
    }
  }

  // ==========================================
  // RECHERCHE
  // ==========================================

  static Map<String, dynamic>? trouverCommande(String id) {
    for (final commande in commandes) {
      if (commande['id'].toString() == id) {
        return commande;
      }
    }

    return null;
  }

  static Future<Map<String, dynamic>?> trouverCommandeFirebase(
    String id,
  ) async {
    _utilisateurConnecte();

    final document = await _collection.doc(id).get();

    final donnees = document.data();

    if (donnees == null) return null;

    return _normaliser(document.id, donnees);
  }

  // ==========================================
  // AUTORISATIONS ET TRANSITIONS
  // ==========================================

  static bool _estCommercant(Map<String, dynamic> commande) {
    return (_role == 'commercant' || _role == 'merchant') &&
        _commerceId.isNotEmpty &&
        commande['commerceId'] == _commerceId;
  }

  static bool _estLivreur(Map<String, dynamic> commande) {
    return (_role == 'livreur' || _role == 'driver') &&
        _uid.isNotEmpty &&
        commande['livreurId'] == _uid;
  }

  static bool _transitionAutorisee(
    Map<String, dynamic> commande,
    String nouveauStatut,
  ) {
    final actuel = commande['statut'].toString();

    final admin = _role == 'admin';

    final commercant = _estCommercant(commande);

    final livreur = _estLivreur(commande);

    final client = _role == 'client' && commande['clientId'] == _uid;

    if (actuel == 'Confirmée' && nouveauStatut == 'En préparation') {
      return admin || commercant;
    }

    if (actuel == 'En préparation' && nouveauStatut == 'Prête') {
      return admin || commercant;
    }

    if (actuel == 'En livraison' && nouveauStatut == 'Livrée') {
      return admin || livreur;
    }

    if (nouveauStatut == 'Annulée') {
      if (actuel == 'Confirmée') {
        return admin || commercant || client;
      }

      if (actuel == 'En préparation' || actuel == 'Prête') {
        return admin || commercant;
      }
    }

    return false;
  }

  // ==========================================
  // MODIFICATION DU STATUT
  // ==========================================

  static Future<bool> modifierStatut(String id, String statut) async {
    try {
      final uid = _utilisateurConnecte();

      if (uid != _uid) {
        throw StateError('Profil en cours de chargement.');
      }

      if (!statuts.contains(statut)) {
        return false;
      }

      final reference = _collection.doc(id);

      final succes = await _db.runTransaction<bool>((transaction) async {
        final document = await transaction.get(reference);

        final commande = document.data();

        if (commande == null) return false;

        if (!_transitionAutorisee(commande, statut)) {
          return false;
        }

        final modifications = <String, dynamic>{
          'statut': statut,
          'derniereModification': FieldValue.serverTimestamp(),
        };

        if (statut == 'Livrée') {
          modifications['dateLivraison'] = FieldValue.serverTimestamp();

          modifications['gainLivreur'] =
              (commande['livreurId'] ?? '').toString().isNotEmpty ? 2.50 : 0.0;
        } else {
          modifications['dateLivraison'] = null;
          modifications['gainLivreur'] = 0.0;
        }

        transaction.update(reference, modifications);

        return true;
      });

      if (succes) {
        erreurSauvegarde.value = null;
      }

      return succes;
    } catch (erreur) {
      _erreur(erreur);
      return false;
    }
  }

  // ==========================================
  // ESPACE COMMERCANT
  // ==========================================

  static Future<bool> accepterCommande(String id) {
    return modifierStatut(id, 'En préparation');
  }

  static Future<bool> commandePrete(String id) {
    return modifierStatut(id, 'Prête');
  }

  static List<Map<String, dynamic>> commandesCommerce(String commerce) {
    return commandes.where((commande) {
      return commande['commerce'].toString().trim().toLowerCase() ==
          commerce.trim().toLowerCase();
    }).toList();
  }

  // ==========================================
  // ESPACE LIVREUR
  // ==========================================

  static Future<bool> attribuerLivreur(
    String id,
    String livreur, {
    String livreurId = '',
  }) async {
    try {
      final uid = _utilisateurConnecte();

      if (uid != _uid || (_role != 'livreur' && _role != 'driver')) {
        return false;
      }

      if (livreurId.isNotEmpty && livreurId != uid) {
        return false;
      }

      if (livreur.trim().isEmpty) {
        return false;
      }

      final reference = _collection.doc(id);

      final succes = await _db.runTransaction<bool>((transaction) async {
        final document = await transaction.get(reference);

        final commande = document.data();

        if (commande == null) {
          return false;
        }

        if (commande['statut'] != 'Prête') {
          return false;
        }

        final livreurActuel = (commande['livreurId'] ?? '').toString();

        if (livreurActuel.isNotEmpty) {
          return false;
        }

        transaction.update(reference, {
          'livreur': livreur.trim(),
          'livreurId': uid,
          'statut': 'En livraison',
          'derniereModification': FieldValue.serverTimestamp(),
        });

        return true;
      });

      if (succes) {
        erreurSauvegarde.value = null;
      }

      return succes;
    } catch (erreur) {
      _erreur(erreur);
      return false;
    }
  }

  static Future<bool> terminerLivraison(String id) {
    return modifierStatut(id, 'Livrée');
  }

  static List<Map<String, dynamic>> get commandesDisponibles {
    return commandes.where((commande) {
      final livreurId = (commande['livreurId'] ?? '').toString();

      return commande['statut'] == 'Prête' && livreurId.isEmpty;
    }).toList();
  }

  static List<Map<String, dynamic>> livraisonsDuLivreur(String livreurId) {
    if (livreurId.isEmpty) return [];

    return commandes.where((commande) {
      return commande['livreurId'] == livreurId;
    }).toList();
  }

  static double gainsDuLivreur(String livreurId) {
    return livraisonsDuLivreur(livreurId)
        .where((c) => c['statut'] == 'Livrée')
        .fold<double>(0.0, (somme, c) => somme + _nombre(c['gainLivreur']));
  }

  // ==========================================
  // ANNULATION
  // ==========================================

  static Future<bool> annulerCommande(String id) {
    return modifierStatut(id, 'Annulée');
  }

  // ==========================================
  // FILTRES ET RECHERCHE
  // ==========================================

  static List<Map<String, dynamic>> filtrerCommandes(String statut) {
    if (statut == 'Toutes') {
      return List<Map<String, dynamic>>.from(commandes);
    }

    return commandes.where((commande) {
      return commande['statut'] == statut;
    }).toList();
  }

  static List<Map<String, dynamic>> rechercherCommandes(String recherche) {
    final texte = recherche.trim().toLowerCase();

    return commandes.where((commande) {
      final contenu = [
        commande['id'],
        commande['client'],
        commande['adresse'],
        commande['telephone'],
        commande['commerce'],
        commande['livreur'],
        commande['statut'],
      ].join(' ').toLowerCase();

      return contenu.contains(texte);
    }).toList();
  }

  // ==========================================
  // STATISTIQUES ADMINISTRATEUR
  // ==========================================

  static int get nombreCommandes => commandes.length;

  static int get nombreConfirmees => filtrerCommandes('Confirmée').length;

  static int get nombreEnPreparation =>
      filtrerCommandes('En préparation').length;

  static int get nombrePretes => filtrerCommandes('Prête').length;

  static int get nombreEnLivraison => filtrerCommandes('En livraison').length;

  static int get nombreLivrees => filtrerCommandes('Livrée').length;

  static int get nombreAnnulees => filtrerCommandes('Annulée').length;

  static int get nombreActives {
    return commandes.where((commande) {
      return commande['statut'] != 'Livrée' && commande['statut'] != 'Annulée';
    }).length;
  }

  static double get chiffreAffaires {
    return commandes
        .where((commande) => commande['statut'] == 'Livrée')
        .fold<double>(
          0.0,
          (somme, commande) => somme + _nombre(commande['total']),
        );
  }

  static double get gainsLivreurs {
    return commandes
        .where((commande) => commande['statut'] == 'Livrée')
        .fold<double>(
          0.0,
          (somme, commande) => somme + _nombre(commande['gainLivreur']),
        );
  }

  static double get panierMoyen {
    if (nombreLivrees == 0) return 0.0;

    return chiffreAffaires / nombreLivrees;
  }

  static double get tauxLivraison {
    if (commandes.isEmpty) return 0.0;

    return nombreLivrees / commandes.length * 100;
  }

  // ==========================================
  // SUPPRESSION
  // ==========================================

  static Future<bool> supprimerCommande(String id) async {
    try {
      final uid = _utilisateurConnecte();

      if (_role != 'admin' || uid != _uid) {
        return false;
      }

      final reference = _collection.doc(id);

      final succes = await _db.runTransaction<bool>((transaction) async {
        final document = await transaction.get(reference);

        final commande = document.data();

        if (commande == null) {
          return false;
        }

        if (commande['statut'] != 'Annulée') {
          return false;
        }

        transaction.delete(reference);

        return true;
      });

      if (succes) {
        erreurSauvegarde.value = null;
      }

      return succes;
    } catch (erreur) {
      _erreur(erreur);
      return false;
    }
  }

  static Future<void> supprimerToutesCommandes() async {
    throw UnsupportedError(
      'La suppression globale est désactivée '
      'pour protéger les commandes.',
    );
  }
}
