import 'package:case_data/case_data.dart';
import 'package:cases/domain/case_actions_resolver.dart';
import 'package:cases/domain/entities/case_action.dart';
import 'package:cases/domain/entities/case_actions_menu.dart';
import 'package:cases/domain/entities/removal_details.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/cases_fixture.dart';

void main() {
  group('CaseActionsResolver — таблица SPEC AG-0031 §1', () {
    List<(CaseAction, bool)> items(CaseActionsMenu menu) => [
      for (final item in menu.items) (item.action, item.isEnabled),
    ];

    test('в работе: Переименовать · Завершить · Удалить', () {
      expect(items(CaseActionsResolver.forCase(summary('a'))), [
        (CaseAction.rename, true),
        (CaseAction.archive, true),
        (CaseAction.delete, true),
      ]);
    });

    test('идёт разбор: «Завершить» неактивен (Д-108)', () {
      expect(
        items(CaseActionsResolver.forCase(summary('a', activeTurnId: 't'))),
        [
          (CaseAction.rename, true),
          (CaseAction.archive, false),
          (CaseAction.delete, true),
        ],
      );
    });

    test('черновик: Переименовать · Удалить', () {
      expect(
        items(
          CaseActionsResolver.forCase(summary('a', status: CaseStatus.draft)),
        ),
        [(CaseAction.rename, true), (CaseAction.delete, true)],
      );
    });

    test('завершено: Вернуть в работу · Удалить', () {
      expect(
        items(
          CaseActionsResolver.forCase(
            summary('a', status: CaseStatus.archived),
          ),
        ),
        [(CaseAction.restore, true), (CaseAction.delete, true)],
      );
    });

    test('незнакомый статус — как в работе', () {
      expect(
        CaseActionsResolver.forCase(summary('a', status: CaseStatus.unknown))
            .items
            .map((item) => item.action),
        [CaseAction.rename, CaseAction.archive, CaseAction.delete],
      );
    });

    test('анкета без дела: «Новое дело», шаг, «Удалить анкету» (Д-107)', () {
      final menu = CaseActionsResolver.forLocalDraft(
        step: const IntakeProgress(step: 3, total: 7),
      );

      expect(menu.caseTitle, isNull);
      expect(menu.draftStep, const IntakeProgress(step: 3, total: 7));
      expect(items(menu), [(CaseAction.deleteDraft, true)]);
    });

    test('заголовок — своё название, подпись — должник', () {
      final menu = CaseActionsResolver.forCase(
        summary('a', customTitle: 'Мой иск', digest: digest()),
      );

      expect(menu.caseTitle, 'Мой иск');
      expect(menu.debtor, 'Иванов П. А.');
    });
  });

  group('RemovalDetails — плашка удаления (SPEC §3)', () {
    test('дело — из сводки, история всегда', () {
      final details = RemovalDetails.of(
        summary(
          'a',
          digest: digest(planVersion: 2, documents: 14, submissions: 5),
        ),
      );

      expect(
        details,
        const RemovalDetails(
          planVersion: 2,
          documents: 14,
          submissions: 5,
          hasHistory: true,
        ),
      );
    });

    test('черновик с анкетой на устройстве — одна строка анкеты', () {
      final details = RemovalDetails.of(
        summary('a', status: CaseStatus.draft),
        draftStep: const IntakeProgress(step: 4, total: 5),
      );

      expect(
        details,
        const RemovalDetails(draftStep: IntakeProgress(step: 4, total: 5)),
      );
    });

    test('анкета без дела — шаг', () {
      expect(
        RemovalDetails.ofLocalDraft(
          step: const IntakeProgress(step: 2, total: 7),
        ),
        const RemovalDetails(draftStep: IntakeProgress(step: 2, total: 7)),
      );
    });
  });
}
