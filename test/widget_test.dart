
import 'package:flutter_test/flutter_test.dart';
import 'package:dzds/main.dart';

void main() {
  testWidgets('Test accueil DZDS', (WidgetTester tester) async {
    await tester.pumpWidget(const DZDSApp());

    expect(find.text('Bienvenue sur DZDS'), findsOneWidget);
  });
}
