import 'package:auth/domain/entities/consent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final acceptedAt = DateTime.utc(2026, 9, 20);

  group('Consent', () {
    test('текущая версия — действует', () {
      expect(
        Consent(
          version: currentDisclaimerVersion,
          acceptedAt: acceptedAt,
        ).isCurrent,
        isTrue,
      );
    });

    test('версия ниже текущей — S0 снова', () {
      expect(
        Consent(
          version: currentDisclaimerVersion - 1,
          acceptedAt: acceptedAt,
        ).isCurrent,
        isFalse,
      );
    });

    test('согласие с черновиком описания (версия 1) — S0 снова', () {
      expect(
        Consent(version: 1, acceptedAt: acceptedAt).isCurrent,
        isFalse,
      );
    });

    test('версия выше текущей (откат приложения) — тоже действует', () {
      expect(
        Consent(
          version: currentDisclaimerVersion + 1,
          acceptedAt: acceptedAt,
        ).isCurrent,
        isTrue,
      );
    });
  });
}
