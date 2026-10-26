import 'package:core_contracts/core_contracts.dart';

/// Ошибки анкеты, которые видит человек.
sealed class IntakeFailure extends AppFailure {
  const IntakeFailure({required super.message});
}

/// Черновик не записался в локальное хранилище — хранилище не открылось
/// на чтение или не приняло запись. Единственная ошибка сохранения шага,
/// которую показывает экран: «Не удалось сохранить черновик. Проверьте
/// подключение» (SPEC §5).
///
/// Шаг при этом не засчитывается: писать поверх непрочитанного хранилища
/// нельзя — там может лежать `case_id`, и следующая отправка создала бы
/// второе дело.
final class IntakeDraftNotSavedFailure extends IntakeFailure {
  const IntakeDraftNotSavedFailure({
    required this.cause,
    super.message = 'Intake draft not saved',
  });

  final Object cause;

  @override
  List<Object?> get props => [message, cause];
}

/// Хранилище черновика не открылось на чтение — черновик, может быть, цел.
/// Только для строгого чтения (`readForSync(strict: true)`): «Новое дело»
/// не начинает анкету поверх непрочитанного черновика (D68).
final class IntakeDraftNotReadFailure extends IntakeFailure {
  const IntakeDraftNotReadFailure({
    required this.cause,
    super.message = 'Intake draft not read',
  });

  final Object cause;

  @override
  List<Object?> get props => [message, cause];
}
