import 'package:core_contracts/core_contracts.dart';

/// Дело из анкеты не создалось на «Разобрать» — сервер ответил ошибкой
/// или черновик не прочитался. Экрану это «Что-то пошло не так», текст
/// остаётся (D50, D51). Нет сети — не этот тип, а `NoConnectionFailure`.
class CaseNotCreatedFailure extends AppFailure {
  const CaseNotCreatedFailure({required super.message});
}
