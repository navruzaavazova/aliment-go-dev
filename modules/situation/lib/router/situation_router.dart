import 'package:flutter/widgets.dart';
import 'package:situation/presentation/situation_dialogs.dart';

/// Переходы с S5.
abstract interface class SituationRouter {
  /// Системная и экранная «назад» — туда, откуда пришли; черновик сохранён.
  void goBack(BuildContext context);

  /// Ход запущен или уже шёл — ожидание S6 по ходу [turnId]. Назад на S5
  /// не возвращаются: текст уже в деле.
  void openTurn(
    BuildContext context, {
    required String caseId,
    required String turnId,
  });

  /// Дело завершили на другом устройстве (Д-112) — к делу: стек
  /// `[список дел, S3]`, S3 откроется только для чтения. Черновик S5 цел.
  void openCase(BuildContext context, {required String caseId});

  /// Стена аккаунта (S5-guest): диалог и переход по выбору — на регистрацию
  /// или вход. `null` — закрыли «назад», человек на S5.
  Future<AccountWallChoice?> showAccountWall(BuildContext context);
}
