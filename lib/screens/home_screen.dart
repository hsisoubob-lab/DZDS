import 'package:material_ui/material_ui.dart';

import 'detail_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const vert = Color(0xFF087C4B);

  String recherche = '';
  String categorie = 'Tout';

  final List<Map<String, String>> commerces = [
    {
      'nom': 'Pizza Délices',
      'categorie': 'Pizza',
      'image':
          'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?w=600',
      'duree': '20-30 min',
      'note': '4.8',
    },
    {
      'nom': 'Burger DZ',
      'categorie': 'Burger',
      'image':
          'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=600',
      'duree': '15-25 min',
      'note': '4.7',
    },
    {
      'nom': 'Épicerie du Marché',
      'categorie': 'Épicerie',
      'image':
          'https://images.unsplash.com/photo-1542838132-92c53300491e?w=600',
      'duree': '30-40 min',
      'note': '4.6',
    },
    {
      'nom': 'DZ Market',
      'categorie': 'Épicerie',
      'image':
          'https://images.unsplash.com/photo-1543168256-418811576931?w=600',
      'duree': '25-35 min',
      'note': '4.9',
    },
  ];

  void ouvrirHistorique() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const HistoryScreen()),
    );
  }

  void ouvrirProfil() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ProfileScreen()),
    );
  }

  Widget boutonCategorie(String nom, String emoji) {
    final selectionne = categorie == nom;

    return GestureDetector(
      onTap: () {
        setState(() {
          categorie = nom;
        });
      },
      child: Container(
        width: 90,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selectionne ? vert : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selectionne ? vert : Colors.grey.shade300),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 30)),
            const SizedBox(height: 5),
            Text(
              nom,
              style: TextStyle(
                color: selectionne ? Colors.white : Colors.black87,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget carteCommerce(Map<String, String> commerce) {
    return Card(
      elevation: 2,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DetailScreen(nomCommerce: commerce['nom']!),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: Image.network(
                  commerce['image']!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: const Color(0xFFE0EFE5),
                      child: const Center(
                        child: Icon(Icons.store, size: 65, color: vert),
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    commerce['nom']!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    commerce['categorie']!,
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.orange, size: 18),
                      const SizedBox(width: 4),
                      Text(commerce['note']!),
                      const Spacer(),
                      const Icon(
                        Icons.access_time,
                        size: 16,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        commerce['duree']!,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resultats = commerces.where((commerce) {
      final correspondRecherche = commerce['nom']!.toLowerCase().contains(
        recherche.toLowerCase(),
      );

      final correspondCategorie =
          categorie == 'Tout' || commerce['categorie'] == categorie;

      return correspondRecherche && correspondCategorie;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F5),

      appBar: AppBar(
        backgroundColor: vert,
        foregroundColor: Colors.white,
        title: const Text(
          'DZDS',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Mes commandes',
            onPressed: ouvrirHistorique,
            icon: const Icon(Icons.history),
          ),
          IconButton(
            tooltip: 'Mon profil',
            onPressed: ouvrirProfil,
            icon: const Icon(Icons.account_circle),
          ),
        ],
      ),

      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              color: vert,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.location_on, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        'Votre livraison au quotidien',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    onChanged: (value) {
                      setState(() {
                        recherche = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Rechercher un commerce...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(25),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCEEDF),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'BIENVENUE SUR DZDS',
                                    style: TextStyle(
                                      color: vert,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Vos envies, livrées chez vous !',
                                    style: TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.bold,
                                      color: vert,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'Restaurants et épiceries à portée de main.',
                                  ),
                                  const SizedBox(height: 15),
                                  ElevatedButton(
                                    onPressed: () {
                                      setState(() {
                                        categorie = 'Tout';
                                      });
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: vert,
                                      foregroundColor: Colors.white,
                                    ),
                                    child: const Text('Découvrir'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 15),
                            const Icon(
                              Icons.delivery_dining,
                              size: 80,
                              color: vert,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 25),

                      const Text(
                        'Catégories',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 15),

                      SizedBox(
                        height: 105,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            boutonCategorie('Tout', '🍽️'),
                            boutonCategorie('Pizza', '🍕'),
                            boutonCategorie('Burger', '🍔'),
                            boutonCategorie('Épicerie', '🛒'),
                          ],
                        ),
                      ),

                      const SizedBox(height: 25),

                      const Text(
                        'Restaurants et commerces',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        '${resultats.length} commerces disponibles',
                        style: const TextStyle(color: Colors.grey),
                      ),

                      const SizedBox(height: 15),

                      if (resultats.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(child: Text('Aucun commerce trouvé')),
                        )
                      else
                        LayoutBuilder(
                          builder: (context, contraintes) {
                            final largeur = contraintes.maxWidth;

                            final colonnes = largeur >= 1000
                                ? 4
                                : largeur >= 650
                                ? 3
                                : largeur >= 360
                                ? 2
                                : 1;

                            return GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: resultats.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: colonnes,
                                    crossAxisSpacing: 15,
                                    mainAxisSpacing: 15,
                                    mainAxisExtent: 260,
                                  ),
                              itemBuilder: (context, index) {
                                return carteCommerce(resultats[index]);
                              },
                            );
                          },
                        ),

                      const SizedBox(height: 25),

                      const Center(
                        child: Text(
                          'DZDS - Votre partenaire de livraison',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        selectedItemColor: vert,
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        onTap: (index) {
          if (index == 1) {
            ouvrirHistorique();
          } else if (index == 2) {
            ouvrirProfil();
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Accueil'),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'Commandes',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}
