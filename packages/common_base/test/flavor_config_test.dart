import 'package:common_base/utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FlavorConfig.resolve', () {
    test('define важнее режима сборки', () {
      expect(
        FlavorConfig.resolve(define: 'dev', isReleaseMode: true),
        Flavor.dev,
      );
      expect(
        FlavorConfig.resolve(define: 'prod', isReleaseMode: false),
        Flavor.prod,
      );
    });

    test('без define — по режиму сборки', () {
      expect(
        FlavorConfig.resolve(define: '', isReleaseMode: true),
        Flavor.prod,
      );
      expect(
        FlavorConfig.resolve(define: '', isReleaseMode: false),
        Flavor.dev,
      );
    });

    test('мусор в define не включает дебаг в release-сборке', () {
      expect(
        FlavorConfig.resolve(define: 'DEV', isReleaseMode: true),
        Flavor.prod,
      );
      expect(
        FlavorConfig.resolve(define: 'staging', isReleaseMode: true),
        Flavor.prod,
      );
    });
  });
}
