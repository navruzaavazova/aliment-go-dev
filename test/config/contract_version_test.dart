import 'dart:io';

import 'package:alimentgo/config/contract_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('appContractVersion совпадает с contract/VERSION', () {
    // `flutter test` приложения запускается из корня репозитория.
    final version = File('contract/VERSION').readAsStringSync().trim();

    expect(appContractVersion, version);
  });
}
