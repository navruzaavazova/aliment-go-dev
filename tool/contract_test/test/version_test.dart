import 'dart:io';

import 'package:test/test.dart';

import 'support/contract_files.dart';

/// `appContractVersion` приложения — копия `contract/VERSION` (D88): уходит
/// заголовком `X-Contract-Version`, по нему сервер отвечает `426` (D70).
///
/// Константу читаем текстом, а не импортом: пакет чистый Dart и идёт
/// в `melos run test` первым — проверка не зависит от Flutter-пакетов,
/// на которых цепочка тестов может оборваться (ревью AG-0055).
void main() {
  test('appContractVersion совпадает с contract/VERSION', () {
    final version = File('${contractDir.path}/VERSION')
        .readAsStringSync()
        .trim();
    final config = File('${repoRoot.path}lib/config/contract_config.dart')
        .readAsStringSync();
    final declaration = RegExp("const String appContractVersion = '([^']+)';")
        .firstMatch(config);

    expect(
      declaration,
      isNotNull,
      reason: 'объявление appContractVersion не найдено — поменялся формат',
    );
    expect(declaration!.group(1), version);
  });
}
