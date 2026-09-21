import 'package:alimony_core/models/child.dart';

/// Совершеннолетие по ст. 21 ГК РФ: алименты взыскиваются на детей до 18 лет,
/// после — только долг за прошлые годы (S4.2).
const _ageOfMajority = 18;

/// Возраст и совершеннолетие ребёнка — чистые функции от даты рождения.
///
/// Значения не хранятся в фактах: возраст меняется сам по себе, и сохранённое
/// число разойдётся с реальностью на следующий день рождения.
extension ChildAge on Child {
  /// Полных лет на дату [on].
  int ageOn(DateTime on) => _fullYearsBetween(birthDate, on);

  /// Ребёнок несовершеннолетний на дату [on] — на него взыскиваются алименты.
  bool isMinorOn(DateTime on) => ageOn(on) < _ageOfMajority;
}

/// Полных лет от [birthDate] до [on]. День рождения засчитывается в тот же день.
int _fullYearsBetween(DateTime birthDate, DateTime on) {
  final years = on.year - birthDate.year;
  final hadBirthday =
      on.month > birthDate.month ||
      (on.month == birthDate.month && on.day >= birthDate.day);

  return hadBirthday ? years : years - 1;
}
