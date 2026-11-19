import 'package:common_base/services.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_filex/open_filex.dart';

/// «Открыть» файла системным просмотром (AG-0047): итог платформы —
/// [FileOpenResult], исключения не выходят наружу.
void main() {
  OpenFilexFileOpenService serviceOf(
    Future<OpenResult> Function(String path, {String? type}) open,
  ) => OpenFilexFileOpenService(open: open);

  test('открылся — opened, путь и тип уходят в платформу', () async {
    final calls = <(String, String?)>[];
    final service = serviceOf((path, {type}) async {
      calls.add((path, type));

      return OpenResult();
    });

    final result = await service.open(
      '/s/guides/a.pdf',
      mimeType: 'application/pdf',
    );

    expect(result, FileOpenResult.opened);
    expect(calls, [('/s/guides/a.pdf', 'application/pdf')]);
  });

  test('итоги платформы — по видам', () async {
    final expected = {
      ResultType.fileNotFound: FileOpenResult.notFound,
      ResultType.noAppToOpen: FileOpenResult.noApp,
      ResultType.permissionDenied: FileOpenResult.failed,
      ResultType.error: FileOpenResult.failed,
    };

    for (final MapEntry(key: platform, value: outcome) in expected.entries) {
      final service = serviceOf(
        (_, {type}) async => OpenResult(type: platform, message: ''),
      );

      expect(await service.open('/x.pdf'), outcome, reason: '$platform');
    }
  });

  test('исключение платформы — failed, не падает', () async {
    final service = serviceOf(
      (_, {type}) async => throw PlatformException(code: 'boom'),
    );

    expect(await service.open('/x.pdf'), FileOpenResult.failed);
  });

  test('плагина нет — failed', () async {
    final service = serviceOf(
      (_, {type}) async => throw MissingPluginException(),
    );

    expect(await service.open('/x.pdf'), FileOpenResult.failed);
  });
}
