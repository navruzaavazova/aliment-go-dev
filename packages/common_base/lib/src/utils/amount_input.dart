import 'package:equatable/equatable.dart';

/// Сумма в целых рублях, введённая руками: «15 000» (поле суммы кита, анкета).
///
/// Поле держит сырой текст: вставленное «15 000,50» должно дойти до проверки
/// по «Дальше» и получить «Только цифры, без копеек», а не молча обрезаться.
sealed class AmountInput extends Equatable {
  const AmountInput();

  /// Пробелы (обычные и неразрывные) — разделители разрядов; любой другой
  /// символ, в том числе копейки через запятую, — [AmountInvalid]. Число,
  /// которое не влезает в `int`, — тоже [AmountInvalid].
  factory AmountInput.parse(String text) {
    final digits = text.replaceAll(_separators, '');
    if (digits.isEmpty) return const AmountEmpty();
    if (!_digitsOnly.hasMatch(digits)) return const AmountInvalid();

    final value = int.tryParse(digits);

    return value == null ? const AmountInvalid() : AmountValid(value);
  }

  /// Пробел, неразрывный и узкий неразрывный — последние приходят
  /// со вставкой из банковских приложений и из `intl`.
  static final RegExp _separators = RegExp('[ \u00A0\u202F]');
  static final RegExp _digitsOnly = RegExp(r'^\d+$');

  /// Разряды через пробел: `15000` → «15 000».
  static String format(int value) {
    final grouped = groupDigits(value.abs().toString());

    return value.isNegative ? '-$grouped' : grouped;
  }

  /// Группирует строку цифр по три справа: `1500000` → «1 500 000».
  /// Поле суммы зовёт это на каждую правку, пока во вводе только цифры.
  static String groupDigits(String digits) {
    final buffer = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      final left = digits.length - index;
      if (index > 0 && left % 3 == 0) buffer.write(' ');
      buffer.write(digits[index]);
    }

    return buffer.toString();
  }

  @override
  List<Object?> get props => [];
}

/// Поле пустое или из одних пробелов.
final class AmountEmpty extends AmountInput {
  const AmountEmpty();
}

/// Во вводе не только цифры, или число слишком большое.
final class AmountInvalid extends AmountInput {
  const AmountInvalid();
}

/// Целые рубли.
final class AmountValid extends AmountInput {
  const AmountValid(this.value);

  final int value;

  @override
  List<Object?> get props => [value];
}
