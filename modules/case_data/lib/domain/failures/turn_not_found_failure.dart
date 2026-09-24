import 'package:core_contracts/core_contracts.dart';

/// Хода или дела нет — `404 turn_not_found` / `case_not_found`. Повторять
/// нечего: S6 показывает ошибку только с «Вернуться к делу».
class TurnNotFoundFailure extends AppFailure {
  const TurnNotFoundFailure({super.message = 'Turn not found'});

  @override
  List<Object?> get props => [message];
}
