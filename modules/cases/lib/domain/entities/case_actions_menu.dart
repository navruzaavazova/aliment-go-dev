import 'package:cases/domain/entities/case_action_item.dart';
import 'package:equatable/equatable.dart';

/// Шит «Действия с делом»: о чём он и какие пункты (SPEC §1).
///
/// Тексты собирает экран: [caseTitle] `null` — «Новое дело» с подписью
/// «анкета, N из 6 шагов» по [draftStep] (анкета без дела, Д-107).
class CaseActionsMenu extends Equatable {
  const CaseActionsMenu({
    required this.items,
    this.caseTitle,
    this.debtor,
    this.draftStep,
  });

  final String? caseTitle;

  /// Подпись — должник; `null` — имени нет.
  final String? debtor;

  final int? draftStep;
  final List<CaseActionItem> items;

  @override
  List<Object?> get props => [caseTitle, debtor, draftStep, items];
}
