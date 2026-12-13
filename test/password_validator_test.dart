import 'package:flutter_test/flutter_test.dart';
import 'package:dzds/utils/password_validator.dart';

void main() {
  test('Mot de passe valide', () {
    expect(PasswordValidator.isValid('Dzds2026'), isTrue);
  });

  test('Mot de passe trop court', () {
    expect(PasswordValidator.isValid('Ab12'), isFalse);
  });

  test('Mot de passe sans chiffre', () {
    expect(PasswordValidator.isValid('BonjourDzds'), isFalse);
  });

  test('Mot de passe vide', () {
    expect(PasswordValidator.isValid(''), isFalse);
  });
}
