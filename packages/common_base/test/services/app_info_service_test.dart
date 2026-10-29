import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';

class _MockLogger extends Mock implements Logger {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('версия и сборка — из платформы', () async {
    PackageInfo.setMockInitialValues(
      appName: 'Alimentgo',
      packageName: 'app.alimentgo',
      version: '1.4.0',
      buildNumber: '128',
      buildSignature: '',
    );

    final info = await PackageInfoAppInfoService(logger: _MockLogger()).read();

    expect(info, const AppInfo(version: '1.4.0', build: '128'));
  });
}
