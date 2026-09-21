import 'package:common_base/utils.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/presentation/shared/intake_error.dart';

/// Разбор сырого ввода форм анкеты — одинаковый на всех шагах.
///
/// Пустая и пробельная строка — не заполнено (так же считают маппер фактов
/// и `ChildDraft`): иначе шаг с `"  "` в ФИО прошёл бы проверку и ушёл бы
/// на сервер `null`.
abstract final class IntakeInput {
  static bool isBlank(String text) => text.trim().isEmpty;

  /// Текст для черновика: без пробелов по краям, пустой — `null`.
  static String? text(String raw) {
    final value = raw.trim();

    return value.isEmpty ? null : value;
  }

  /// Дата для черновика: настоящая — дата, остальное — `null`.
  /// Недописанную дату до черновика не пускает проверка по «Дальше».
  static DateTime? date(String raw) => switch (DateInput.parse(raw)) {
    DateInputValid(:final value) => value,
    DateInputEmpty() || DateInputInvalid() => null,
  };

  /// Сумма для черновика: целые рубли или `null`.
  static int? amount(String raw) => switch (AmountInput.parse(raw)) {
    AmountValid(:final value) => value,
    AmountEmpty() || AmountInvalid() => null,
  };

  /// Поле с «Не знаю» для черновика — три состояния (D44): «не знаю»,
  /// пусто, заполнено.
  static FieldValue<String> textValue(String raw, {required bool isUnknown}) {
    if (isUnknown) return const FieldUnknown();

    final value = text(raw);

    return value == null ? const FieldEmpty() : FieldFilled(value);
  }

  /// Дата с «Не знаю» для черновика — те же три состояния.
  static FieldValue<DateTime> dateValue(String raw, {required bool isUnknown}) {
    if (isUnknown) return const FieldUnknown();

    final value = date(raw);

    return value == null ? const FieldEmpty() : FieldFilled(value);
  }

  /// Ошибка даты, которая не может быть позже [today], или `null`.
  ///
  /// Пусто — [whenEmpty] (`null` у необязательной даты); такой даты нет —
  /// «Проверьте дату: такой нет»; позже сегодняшней — [whenInFuture].
  static IntakeError? dateError(
    String raw, {
    required DateTime today,
    IntakeError? whenEmpty,
    IntakeError whenInFuture = IntakeError.dateInFuture,
  }) => switch (DateInput.parse(raw)) {
    DateInputEmpty() => whenEmpty,
    DateInputInvalid() => IntakeError.dateInvalid,
    DateInputValid(:final value) => value.isAfter(today) ? whenInFuture : null,
  };

  /// Ошибка суммы: нецифры — «Только цифры, без копеек»; пусто —
  /// [whenEmpty].
  static IntakeError? amountError(String raw, {IntakeError? whenEmpty}) =>
      switch (AmountInput.parse(raw)) {
        AmountEmpty() => whenEmpty,
        AmountInvalid() => IntakeError.amountNotNumber,
        AmountValid() => null,
      };
}
