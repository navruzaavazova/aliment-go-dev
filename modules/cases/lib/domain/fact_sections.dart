import 'package:alimony_core/alimony_core.dart';

/// Секция фактов дела на S3 (D68, «02 Дела») — порядок экрана.
enum FactSectionKind { parties, children, writ, enforcement, submissions }

/// Заполнена ли секция: пустую S3 показывает «Не заполнено», а у дела из
/// незаконченной анкеты на устройстве — «Заполнить».
///
/// Пустые «Прошлые подачи» неотличимы от «ничего не подавали» — тоже
/// «не заполнено»: дело с подачами всё равно покажет их.
abstract final class FactSections {
  /// Секции на S3 по порядку: без производства (не возбуждено, окончено)
  /// «Прошлых подач» нет — анкета их не спрашивает (D73).
  static List<FactSectionKind> visible(Facts facts) =>
      facts.enforcement?.status?.isInactive ?? false
      ? FactSectionKind.values
            .where((kind) => kind != FactSectionKind.submissions)
            .toList(growable: false)
      : FactSectionKind.values;

  static bool isFilled(FactSectionKind kind, Facts facts) => switch (kind) {
    FactSectionKind.parties =>
      facts.creditor?.fullName != null || facts.debtor?.fullName != null,
    FactSectionKind.children => facts.children.isNotEmpty,
    FactSectionKind.writ =>
      facts.writ?.type != null || facts.writ?.issuedAt != null,
    FactSectionKind.enforcement => facts.enforcement?.status != null,
    FactSectionKind.submissions => facts.submissions.isNotEmpty,
  };
}
