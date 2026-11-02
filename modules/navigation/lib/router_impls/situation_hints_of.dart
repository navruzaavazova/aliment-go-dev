import 'package:alimony_core/alimony_core.dart';
import 'package:situation/situation.dart';

/// Набор чипс S5 по статусу производства дела (D73, ревью AG-0034).
/// Перевод — здесь, в навигации: экраны дела знают статус, S5 — только
/// набор, друг о друге фичи не знают.
///
/// - не возбуждено, окончено — без чипс: они про действующее дело;
/// - возбуждено — без «Не возбуждено» и «Производство окончено»: статус
///   спросила анкета;
/// - неизвестен (`null`, `unknown`: дело до AG-0034, вход с S2) — все.
SituationHintSet situationHintsOf(EnforcementStatus? status) =>
    switch (status) {
      EnforcementStatus.notOpened ||
      EnforcementStatus.closed => SituationHintSet.none,
      EnforcementStatus.active => SituationHintSet.withoutStatus,
      EnforcementStatus.unknown || null => SituationHintSet.all,
    };
