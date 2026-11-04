import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

void main() {
  group('FsspSites', () {
    test('адреса — https на домене ФССП', () {
      for (final url in [
        FsspSites.wantedRegistry,
        FsspSites.ipDatabase,
        FsspSites.ospSearch,
      ]) {
        final uri = Uri.parse(url);

        expect(uri.scheme, 'https');
        expect(uri.host, endsWith('fssp.gov.ru'));
      }
    });
  });
}
