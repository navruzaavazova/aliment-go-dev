import 'package:common_base/utils.dart';
import 'package:debug_service/domain/debug_availability.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DebugAvailability.resolve', () {
    test('debug-сборка — доступен при любом флейворе', () {
      expect(
        DebugAvailability.resolve(isDebugMode: true, flavor: Flavor.prod),
        isTrue,
      );
    });

    test('release с флейвором dev — доступен (сборка для QA)', () {
      expect(
        DebugAvailability.resolve(isDebugMode: false, flavor: Flavor.dev),
        isTrue,
      );
    });

    test('release с флейвором prod — недоступен', () {
      expect(
        DebugAvailability.resolve(isDebugMode: false, flavor: Flavor.prod),
        isFalse,
      );
    });
  });
}
