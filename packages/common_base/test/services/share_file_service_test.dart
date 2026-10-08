import 'dart:io';

import 'package:common_base/services.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockShareService extends Mock implements ShareService {}

void main() {
  final bytes = Uint8List.fromList([1, 2, 3]);
  const origin = Rect.fromLTWH(10, 20, 100, 48);

  late Directory tempDir;
  late _MockShareService shareService;
  late TempShareFileService service;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('share_test');
    shareService = _MockShareService();
    service = TempShareFileService(
      shareService: shareService,
      temporaryDirectory: () async => tempDir,
    );
    when(
      () => shareService.shareFiles(
        any(),
        sharePositionOrigin: any(named: 'sharePositionOrigin'),
      ),
    ).thenAnswer((_) async {});
  });
  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Directory shareDir() => Directory('${tempDir.path}/share');

  List<String> sharedPaths() =>
      verify(
            () => shareService.shareFiles(
              captureAny(),
              sharePositionOrigin: origin,
            ),
          ).captured.single
          as List<String>;

  test('файл в tmp/share с санированным именем, share с якорем', () async {
    await service.share(
      bytes: bytes,
      fileName: '../Жалоба.docx',
      origin: origin,
    );

    final path = sharedPaths().single;
    expect(File(path).parent.path, shareDir().path);
    expect(File(path).readAsBytesSync(), bytes);
    expect(path, isNot(contains('..')));
  });

  test('delete — файл последнего share удалён, повтор не падает', () async {
    await service.share(bytes: bytes, fileName: 'a.docx', origin: origin);
    final path = sharedPaths().single;

    await service.delete();
    await service.delete();

    expect(File(path).existsSync(), isFalse);
  });

  test('новый share удаляет прошлый файл', () async {
    await service.share(bytes: bytes, fileName: 'a.docx');
    await service.share(bytes: bytes, fileName: 'b.docx');

    expect(shareDir().listSync().map((e) => e.uri.pathSegments.last), [
      'b.docx',
    ]);
  });

  test('purge — папка share очищена, остальное в tmp не тронуто', () async {
    shareDir().createSync();
    File('${shareDir().path}/old.docx').writeAsBytesSync(bytes);
    final foreign = File('${tempDir.path}/foreign.txt')..writeAsStringSync('x');

    await service.purge();

    expect(shareDir().existsSync(), isFalse);
    expect(foreign.existsSync(), isTrue);
  });

  test('purge без папки — не падает', () async {
    await service.purge();

    expect(shareDir().existsSync(), isFalse);
  });

  test('ошибка платформы — ShareFailure, файл удаляет delete', () async {
    when(
      () => shareService.shareFiles(
        any(),
        sharePositionOrigin: any(named: 'sharePositionOrigin'),
      ),
    ).thenThrow(PlatformException(code: 'share_error'));

    await expectLater(
      service.share(bytes: bytes, fileName: 'a.docx'),
      throwsA(isA<ShareFailure>()),
    );

    await service.delete();
    expect(shareDir().listSync(), isEmpty);
  });

  test('файл не записался — ShareFailure, share не вызывается', () async {
    final broken = TempShareFileService(
      shareService: shareService,
      // Файл вместо каталога — создать папку share в нём нельзя.
      temporaryDirectory: () async =>
          Directory((File('${tempDir.path}/file')..createSync()).path),
    );

    await expectLater(
      broken.share(bytes: bytes, fileName: 'a.docx'),
      throwsA(isA<ShareFailure>()),
    );
    verifyNever(
      () => shareService.shareFiles(
        any(),
        sharePositionOrigin: any(named: 'sharePositionOrigin'),
      ),
    );
  });
}
