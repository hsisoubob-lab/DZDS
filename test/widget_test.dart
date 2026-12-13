import 'package:flutter_test/flutter_test.dart';
import 'package:dzds/main.dart';

void main() {
  testWidgets('Test accueil DZDS', (WidgetTester tester) async {
    await tester.pumpWidget(const DZDSApp());
    await tester.pumpAndSettle();

    expect(find.text('Bienvenue !'), findsOneWidget);
    expect(find.text('Choisissez votre espace de connexion'), findsOneWidget);
  });
}
