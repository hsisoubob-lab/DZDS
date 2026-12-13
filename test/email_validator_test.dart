import 'package:flutter_test/flutter_test.dart';
import 'package:dzds/utils/email_validator.dart';

void main() {
  test('Email valide', () {
    expect(EmailValidator.isValid('client@dzds.com'), isTrue);
  });

  test('Email invalide', () {
    expect(EmailValidator.isValid('client'), isFalse);
  });

  test('Email vide', () {
    expect(EmailValidator.isValid(''), isFalse);
  });
}
