import 'package:case_data/case_data.dart';
import 'package:flutter/widgets.dart';

/// Выходы с S6. Все они заменяют экран ожидания в стеке: назад к ожиданию
/// закончившегося хода не возвращаются.
abstract interface class TurnRouter {
  /// Ход закончился результатом: `ready` и `stop` — план S8, `need_info` —
  /// вопросы S7. Незнакомый статус ведёт туда же, куда `ready`: там экран
  /// перечитает дело.
  void openResult(BuildContext context, {required TurnStatus status});

  /// К делу S3: отмена, «Ждать», «Вернуться к делу» и системная «назад».
  void openCase(BuildContext context);
}
