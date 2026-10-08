import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/entities/download_bundle.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';

import '../support/download_fixture.dart';

void main() {
  const f = DownloadFixture.doc;

  group('fromPlan', () {
    test('«сейчас» и «потом» в порядке плана, «если» не входит', () {
      final bundle = DownloadBundle.fromPlan(
        DownloadFixture.data([
          DownloadFixture.group(PlanGroupKind.now, [
            [f('a'), f('b')],
            [f('c')],
          ]),
          DownloadFixture.group(PlanGroupKind.later, [
            [f('d')],
          ]),
          DownloadFixture.group(PlanGroupKind.conditional, [
            [f('e')],
          ]),
        ]),
      );

      expect(bundle.ready.map((d) => d.templateId), ['a', 'b', 'c', 'd']);
      expect(bundle.total, 4);
      expect(bundle.isComplete, isTrue);
    });

    test('повтор документа в другом шаге — один раз, на первом месте', () {
      final bundle = DownloadBundle.fromPlan(
        DownloadFixture.data([
          DownloadFixture.group(PlanGroupKind.now, [
            [f('a'), f('b')],
          ]),
          DownloadFixture.group(PlanGroupKind.later, [
            [f('b'), f('c'), f('a')],
          ]),
        ]),
      );

      expect(bundle.ready.map((d) => d.templateId), ['a', 'b', 'c']);
      expect(bundle.total, 3);
    });

    test('«нужны данные» — в M, не в N; без шаблона — нигде', () {
      final bundle = DownloadBundle.fromPlan(
        DownloadFixture.data([
          DownloadFixture.group(PlanGroupKind.now, [
            [
              f('a'),
              f('b', status: PlanDocumentStatus.missing),
              f('c', status: PlanDocumentStatus.noTemplate),
            ],
          ]),
        ]),
      );

      expect(bundle.ready.map((d) => d.templateId), ['a']);
      expect(bundle.missing.map((d) => d.templateId), ['b']);
      expect(bundle.total, 2);
      expect(bundle.isComplete, isFalse);
      expect(bundle.hasReady, isTrue);
    });

    test('готовых нет — hasReady false', () {
      final bundle = DownloadBundle.fromPlan(
        DownloadFixture.data([
          DownloadFixture.group(PlanGroupKind.now, [
            [f('a', status: PlanDocumentStatus.missing)],
          ]),
          DownloadFixture.group(PlanGroupKind.conditional, [
            [f('b')],
          ]),
        ]),
      );

      expect(bundle.hasReady, isFalse);
      expect(bundle.total, 1);
    });
  });

  group('entryName', () {
    test('номер с ведущим нулём и расширение', () {
      expect(
        DownloadBundle.entryName(0, 'Жалоба начальнику ОСП'),
        '01 Жалоба начальнику ОСП.docx',
      );
      expect(DownloadBundle.entryName(11, 'Иск'), '12 Иск.docx');
    });

    test('запрещённые символы — в пробел, пробелы схлопнуты', () {
      expect(
        DownloadBundle.entryName(1, 'Жалоба / ОСП: "срочно"?  <копия>|\t'),
        '02 Жалоба ОСП срочно копия.docx',
      );
    });

    test('название с путём — одна запись в корне архива', () {
      expect(
        DownloadBundle.entryName(0, '../../Жалоба/ОСП'),
        '01 Жалоба ОСП.docx',
      );
    });
  });
  test('поданный — в архиве, как готовый (AG-0022)', () {
    final bundle = DownloadBundle.fromPlan(
      DownloadFixture.data([
        DownloadFixture.group(PlanGroupKind.now, [
          [f('a', status: PlanDocumentStatus.submitted), f('b')],
        ]),
      ]),
    );

    expect(bundle.ready.map((d) => d.templateId), ['a', 'b']);
    expect(bundle.isComplete, isTrue);
  });
}
