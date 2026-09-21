import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/presentation/shared/intake_error.dart';

/// Форма шага — то, что человек ввёл, как есть: даты и суммы строками.
/// Иначе недописанное `12.0` и вставленные нецифры не отличить от пустого
/// поля, и ошибка «такой даты нет» пропала бы.
///
/// Чистый Dart: форму держат блок и сессия анкеты, виджеты — только
/// показывают. [K] — поле экрана: по нему встаёт ошибка и идёт прокрутка.
abstract interface class IntakeStepForm<K extends Object> {
  /// Ошибки по «Дальше» в порядке полей на экране: первая — та, к которой
  /// прокручивается экран. Пустая и пробельная строка — не заполнено.
  Map<K, IntakeError> validate({required DateTime today});

  /// Черновик, в котором секция этого шага заменена формой. Зовётся только
  /// после [validate] без ошибок.
  IntakeDraft applyTo(IntakeDraft draft);
}
