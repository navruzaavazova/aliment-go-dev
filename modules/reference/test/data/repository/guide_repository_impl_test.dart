import 'dart:io';
import 'dart:typed_data';

import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:reference/data/data_source/guide_local_data_source.dart';
import 'package:reference/data/data_source/guide_remote_data_source.dart';
import 'package:reference/data/repository/guide_repository_impl.dart';
import 'package:reference/domain/entities/guide_file.dart';

class _MockRemoteDataSource extends Mock implements GuideRemoteDataSource {}

class _MockFileDownloader extends Mock implements FileDownloader {}

/// Справочный PDF клиента (AG-0047, D83): скачивание, сбой сети, повтор,
/// файл уже на устройстве, повторный вход.
void main() {
  late Directory support;
  late _MockRemoteDataSource remote;
  late GuideLocalDataSourceImpl local;
  late GuideRepositoryImpl repository;

  final pdf = Uint8List.fromList(List<int>.generate(2048, (i) => i % 256));

  setUp(() async {
    support = await Directory.systemTemp.createTemp('guides_test');
    remote = _MockRemoteDataSource();
    local = GuideLocalDataSourceImpl(supportDirectory: () async => support);
    repository = GuideRepositoryImpl(
      remoteDataSource: remote,
      localDataSource: local,
    );
  });

  tearDown(() async {
    if (support.existsSync()) await support.delete(recursive: true);
  });

  group('GuideRepositoryImpl', () {
    test('файла нет — local null', () async {
      expect(await repository.local('admin_claim'), isNull);
    });

    test('скачал — файл под стабильным именем, размер в байтах', () async {
      when(() => remote.download('admin_claim')).thenAnswer((_) async => pdf);

      final file = await repository.download('admin_claim');

      expect(file.sizeBytes, 2048);
      expect(file.path, '${support.path}/guides/admin_claim.pdf');
      expect(File(file.path).readAsBytesSync(), pdf);
      expect(
        Directory('${support.path}/guides').listSync().map((e) => e.path),
        [file.path],
      );
    });

    test('пустой ответ — GuideStorageFailure, прежний файл цел', () async {
      when(() => remote.download('admin_claim')).thenAnswer((_) async => pdf);
      await repository.download('admin_claim');
      when(() => remote.download('admin_claim'))
          .thenAnswer((_) async => Uint8List(0));

      await expectLater(
        repository.download('admin_claim'),
        throwsA(isA<GuideStorageFailure>()),
      );
      expect((await repository.local('admin_claim'))?.sizeBytes, 2048);
    });

    test('пустой ответ без прежнего файла — файла нет', () async {
      when(() => remote.download('admin_claim'))
          .thenAnswer((_) async => Uint8List(0));

      await expectLater(
        repository.download('admin_claim'),
        throwsA(isA<GuideStorageFailure>()),
      );
      expect(await repository.local('admin_claim'), isNull);
    });

    test('две записи разом — обе «Скачано», без остатков .part', () async {
      when(() => remote.download('admin_claim')).thenAnswer((_) async => pdf);

      final files = await Future.wait([
        repository.download('admin_claim'),
        repository.download('admin_claim'),
      ]);

      expect(files.map((file) => file.sizeBytes), [2048, 2048]);
      expect(
        Directory('${support.path}/guides').listSync().map((e) => e.path),
        ['${support.path}/guides/admin_claim.pdf'],
      );
    });

    test('повторный вход — тот же файл виден без сети («Скачано»)', () async {
      when(() => remote.download('admin_claim')).thenAnswer((_) async => pdf);
      final downloaded = await repository.download('admin_claim');

      final again = GuideRepositoryImpl(
        remoteDataSource: _MockRemoteDataSource(),
        localDataSource: GuideLocalDataSourceImpl(
          supportDirectory: () async => support,
        ),
      );

      expect(await again.local('admin_claim'), downloaded);
    });

    test('нет сети — AppFailure из сети, файла нет', () async {
      when(() => remote.download('admin_claim'))
          .thenThrow(const NoConnectionFailure());

      await expectLater(
        repository.download('admin_claim'),
        throwsA(isA<NoConnectionFailure>()),
      );
      expect(await repository.local('admin_claim'), isNull);
    });

    test('повтор после сбоя — скачивается', () async {
      var calls = 0;
      when(() => remote.download('admin_claim')).thenAnswer((_) async {
        calls++;
        if (calls == 1) throw const NoConnectionFailure();

        return pdf;
      });

      await expectLater(
        repository.download('admin_claim'),
        throwsA(isA<AppFailure>()),
      );
      final file = await repository.download('admin_claim');

      expect(calls, 2);
      expect(file.sizeBytes, 2048);
    });

    test('файл уже есть — скачивание перезаписывает его', () async {
      when(() => remote.download('admin_claim'))
          .thenAnswer((_) async => Uint8List.fromList([1, 2, 3]));
      await repository.download('admin_claim');
      when(() => remote.download('admin_claim')).thenAnswer((_) async => pdf);

      final file = await repository.download('admin_claim');

      expect(file.sizeBytes, 2048);
      expect((await repository.local('admin_claim'))?.sizeBytes, 2048);
    });

    test('пустой файл на устройстве — не «Скачано»', () async {
      final empty = File('${support.path}/guides/admin_claim.pdf');
      await empty.parent.create(recursive: true);
      await empty.writeAsBytes(const <int>[]);

      expect(await repository.local('admin_claim'), isNull);
    });

    test('не записалось — GuideStorageFailure', () async {
      final blocked = File('${support.path}/blocked');
      await blocked.writeAsString('файл вместо папки');
      final failing = GuideRepositoryImpl(
        remoteDataSource: remote,
        localDataSource: GuideLocalDataSourceImpl(
          supportDirectory: () async => Directory(blocked.path),
        ),
      );
      when(() => remote.download('admin_claim')).thenAnswer((_) async => pdf);

      await expectLater(
        failing.download('admin_claim'),
        throwsA(isA<GuideStorageFailure>()),
      );
    });

    test('id с посторонними символами не выходит за папку', () async {
      when(() => remote.download(any())).thenAnswer((_) async => pdf);

      final file = await repository.download('../Admin_Claim');

      expect(file.path, '${support.path}/guides/admin_claim.pdf');
    });
  });

  group('GuideRemoteDataSourceImpl', () {
    test('абсолютный адрес API — base URL + /api/v1/guides/{id}', () async {
      final downloader = _MockFileDownloader();
      when(() => downloader.download(any())).thenAnswer((_) async => pdf);

      final bytes = await GuideRemoteDataSourceImpl(
        downloader: downloader,
        baseUrl: 'https://mock.example',
      ).download('admin_claim');

      expect(bytes, pdf);
      verify(
        () => downloader.download(
          'https://mock.example/api/v1/guides/admin_claim',
        ),
      ).called(1);
    });
  });
}
