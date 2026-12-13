import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'services/order_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await OrderService.chargerCommandes();

  runApp(const DZDSApp());
}

class DZDSApp extends StatelessWidget {
  const DZDSApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DZDS',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF087C4B)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7F5),
      ),

      home: const LoginScreen(),
    );
  }
}
