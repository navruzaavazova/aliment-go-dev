import 'package:alimony_core/alimony_core.dart';
import 'package:intake/domain/entities/child_draft.dart';

/// Доля по закону от числа несовершеннолетних детей: один — 1/4, двое — 1/3,
/// трое и больше — 1/2 (S4.2).
///
/// Это подсказка экрана, а не факт дела: в `facts` пишется только доля,
/// назначенная судом (S4.3). Формулировки — клиента, не наши; менять их
/// нельзя (CLAUDE.md, запрет 9).
String? legalShareFor(int minorChildren) => switch (minorChildren) {
  <= 0 => null,
  1 => '1/4',
  2 => '1/3',
  _ => '1/2',
};

/// Доля по закону для детей черновика на дату [on].
///
/// Считаются только несовершеннолетние: на совершеннолетних алименты
/// не взыскиваются, с них берут только долг за прошлые годы.
String? legalShareForChildren(
  List<ChildDraft> children, {
  required DateTime on,
}) => legalShareFor(minorChildrenCount(children, on: on));

/// Сколько детей черновика несовершеннолетние на дату [on].
/// Недозаполненные карточки не считаются: возраст по ним неизвестен.
int minorChildrenCount(List<ChildDraft> children, {required DateTime on}) =>
    children
        .map((child) => child.toChild())
        .nonNulls
        .where((child) => child.isMinorOn(on))
        .length;
