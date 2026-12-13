import 'package:material_ui/material_ui.dart';

import 'cart_screen.dart';

class DetailScreen extends StatefulWidget {
  final String nomCommerce;

  const DetailScreen({super.key, required this.nomCommerce});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  static const vert = Color(0xFF087C4B);

  final List<Map<String, dynamic>> panier = [];

  final List<Map<String, dynamic>> pizzas = [
    {
      'nom': 'Pizza Margherita',
      'prix': 8.0,
      'description': 'Tomate, mozzarella et basilic frais',
      'image':
          'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?w=600',
    },
    {
      'nom': 'Pizza Quatre Fromages',
      'prix': 10.0,
      'description': 'Mozzarella et sélection de fromages',
      'image':
          'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=600',
    },
    {
      'nom': 'Pizza Poulet',
      'prix': 12.0,
      'description': 'Poulet grillé, fromage et sauce maison',
      'image':
          'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?w=600',
    },
    {
      'nom': 'Pizza Végétarienne',
      'prix': 9.0,
      'description': 'Légumes frais et mozzarella',
      'image':
          'https://images.unsplash.com/photo-1579751626657-72bc17010498?w=600',
    },
  ];

  final List<Map<String, dynamic>> burgers = [
    {
      'nom': 'Classic Burger',
      'prix': 7.0,
      'description': 'Steak, salade, tomate et sauce maison',
      'image':
          'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=600',
    },
    {
      'nom': 'Double Cheese Burger',
      'prix': 11.0,
      'description': 'Double steak et cheddar fondant',
      'image':
          'https://images.unsplash.com/photo-1550547660-d9450f859349?w=600',
    },
    {
      'nom': 'Chicken Burger',
      'prix': 9.0,
      'description': 'Poulet croustillant et salade',
      'image':
          'https://images.unsplash.com/photo-1561758033-d89a9ad46330?w=600',
    },
    {
      'nom': 'Frites',
      'prix': 4.0,
      'description': 'Portion de frites croustillantes',
      'image':
          'https://images.unsplash.com/photo-1573080496219-bb080dd4f877?w=600',
    },
  ];

  final List<Map<String, dynamic>> epicerie = [
    {
      'nom': 'Fruits frais',
      'prix': 5.0,
      'description': 'Sélection de fruits de saison',
      'image':
          'https://images.unsplash.com/photo-1610832958506-aa56368176cf?w=600',
    },
    {
      'nom': 'Légumes frais',
      'prix': 6.0,
      'description': 'Assortiment de légumes',
      'image':
          'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=600',
    },
    {
      'nom': 'Pain frais',
      'prix': 2.0,
      'description': 'Pain frais du jour',
      'image':
          'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=600',
    },
    {
      'nom': 'Lait',
      'prix': 3.0,
      'description': 'Bouteille de lait 1 litre',
      'image':
          'https://images.unsplash.com/photo-1563636619-e9143da7973b?w=600',
    },
  ];

  List<Map<String, dynamic>> get produits {
    final nom = widget.nomCommerce.toLowerCase();

    if (nom.contains('burger')) {
      return burgers;
    }

    if (nom.contains('pizza')) {
      return pizzas;
    }

    return epicerie;
  }

  double get total {
    return panier.fold<double>(
      0.0,
      (somme, produit) => somme + (produit['prix'] as num).toDouble(),
    );
  }

  int quantiteProduit(String nom) {
    return panier.where((p) => p['nom'] == nom).length;
  }

  void ajouterProduit(Map<String, dynamic> produit) {
    setState(() {
      panier.add(Map<String, dynamic>.from(produit));
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${produit['nom']} ajouté au panier'),
        backgroundColor: vert,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void retirerProduit(String nom) {
    final index = panier.lastIndexWhere((p) => p['nom'] == nom);

    if (index != -1) {
      setState(() {
        panier.removeAt(index);
      });
    }
  }

  Future<void> ouvrirPanier() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CartScreen(panier: panier)),
    );

    if (mounted) {
      setState(() {});
    }
  }

  Widget imageProduit(String url, {double? width, required double height}) {
    return Image.network(
      url,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          width: width,
          height: height,
          color: const Color(0xFFE0EFE5),
          child: const Center(
            child: Icon(Icons.restaurant, size: 45, color: vert),
          ),
        );
      },
    );
  }

  Widget carteProduit(Map<String, dynamic> produit) {
    final quantite = quantiteProduit(produit['nom']);

    return Card(
      color: Colors.white,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          imageProduit(produit['image'], width: double.infinity, height: 180),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  produit['nom'],
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  produit['description'],
                  style: const TextStyle(color: Colors.grey, fontSize: 15),
                ),
                const SizedBox(height: 15),
                Wrap(
                  spacing: 15,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                      '${produit['prix'].toStringAsFixed(2)} EUR',
                      style: const TextStyle(
                        fontSize: 22,
                        color: vert,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: quantite == 0
                                ? null
                                : () => retirerProduit(produit['nom']),
                            icon: const Icon(Icons.remove),
                            color: vert,
                          ),
                          Text(
                            '$quantite',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              ajouterProduit(produit);
                            },
                            icon: const Icon(Icons.add),
                            color: vert,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F5),
      appBar: AppBar(
        title: Text(widget.nomCommerce),
        backgroundColor: vert,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Mon panier',
            onPressed: ouvrirPanier,
            icon: Badge(
              label: Text('${panier.length}'),
              child: const Icon(Icons.shopping_cart),
            ),
          ),
          const SizedBox(width: 15),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: imageProduit(
                  produits.first['image'],
                  width: double.infinity,
                  height: 240,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                widget.nomCommerce,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Wrap(
                spacing: 20,
                runSpacing: 10,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star, color: Colors.orange),
                      SizedBox(width: 5),
                      Text('4.8'),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.access_time, color: vert),
                      SizedBox(width: 5),
                      Text('20-30 min'),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.delivery_dining, color: vert),
                      SizedBox(width: 5),
                      Text('Livraison'),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 25),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0EFE5),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.restaurant_menu, color: vert),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Découvrez nos produits et commandez facilement.',
                        style: TextStyle(
                          color: vert,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              const Text(
                'Notre menu',
                style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                '${produits.length} produits disponibles',
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  final colonnes = constraints.maxWidth >= 800
                      ? 3
                      : constraints.maxWidth >= 500
                      ? 2
                      : 1;

                  final largeur =
                      (constraints.maxWidth - (colonnes - 1) * 16) / colonnes;

                  return Wrap(
                    spacing: 16,
                    runSpacing: 5,
                    children: produits.map((produit) {
                      return SizedBox(
                        width: largeur,
                        child: carteProduit(produit),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 20),
              const Center(
                child: Text(
                  'DZDS - Votre partenaire de livraison',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(15),
          color: Colors.white,
          child: SizedBox(
            height: 58,
            child: ElevatedButton(
              onPressed: panier.isEmpty ? null : ouvrirPanier,
              style: ElevatedButton.styleFrom(
                backgroundColor: vert,
                foregroundColor: Colors.white,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.shopping_bag),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Panier (${panier.length}) - '
                      '${total.toStringAsFixed(2)} EUR',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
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
