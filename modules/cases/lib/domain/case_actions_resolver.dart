import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_action.dart';
import 'package:cases/domain/entities/case_action_item.dart';
import 'package:cases/domain/entities/case_actions_menu.dart';

/// Состояние дела → пункты шита «Действия с делом» (SPEC AG-0031 §1).
/// Один на S2 и S3: шит выглядит одинаково, откуда бы его ни открыли (Д-108).
///
/// | Дело | Пункты |
/// |---|---|
/// | в работе | Переименовать · Завершить · Удалить |
/// | идёт разбор | Переименовать · Завершить (неактивен) · Удалить |
/// | черновик | Переименовать · Удалить |
/// | завершено | Вернуть в работу · Удалить |
/// | анкета без дела | Удалить анкету |
///
/// Незнакомый статус — как «в работе».
abstract final class CaseActionsResolver {
  static CaseActionsMenu forCase(CaseSummary summary) => CaseActionsMenu(
    caseTitle: summary.displayTitle,
    debtor: summary.digest.debtorShortName,
    items: switch (summary) {
      CaseSummary(isArchived: true) => const [
        CaseActionItem(CaseAction.restore),
        CaseActionItem(CaseAction.delete),
      ],
      // С идущим разбором — так же, без неактивного «Завершить» (⏳ Д-117).
      CaseSummary(status: CaseStatus.draft) => const [
        CaseActionItem(CaseAction.rename),
        CaseActionItem(CaseAction.delete),
      ],
      _ => [
        const CaseActionItem(CaseAction.rename),
        CaseActionItem(
          CaseAction.archive,
          isEnabled: summary.activeTurnId == null,
        ),
        const CaseActionItem(CaseAction.delete),
      ],
    },
  );

  /// Анкета без дела: шит «Новое дело» · «анкета, N из 6 шагов» (Д-107).
  static CaseActionsMenu forLocalDraft({required IntakeProgress step}) =>
      CaseActionsMenu(
        draftStep: step,
        items: const [CaseActionItem(CaseAction.deleteDraft)],
      );
}
