import 'package:cases/domain/entities/complaint_target.dart';
import 'package:flutter/widgets.dart';

/// Выходы со списка дел S2 (D68). Реализация — в модуле навигации; всё
/// открывается поверх S2, возврат — «назад».
abstract interface class CasesRouter {
  /// Хаб дела S3.
  void openCase(BuildContext context, {required String caseId});

  /// Ожидание S6 идущего хода [turnId] — карточка «Идёт разбор» (D69).
  void openTurn(
    BuildContext context, {
    required String caseId,
    required String turnId,
  });

  /// План S8 хода [turnId]: «Дозаполнить», «Скачать», «Что делать дальше».
  void openPlan(
    BuildContext context, {
    required String caseId,
    required String turnId,
  });

  /// S9 жалобы: со шагом плана или шаблоном каталога.
  void openComplaint(BuildContext context, ComplaintTarget target);

  /// S5 дела — «Обновить план».
  void openSituation(
    BuildContext context, {
    required String caseId,
    required String caseTitle,
  });

  /// Анкета: продолжит с места остановки или начнёт чистую.
  void openIntake(BuildContext context);

  /// Вход S1.1 — гость, «У меня уже есть аккаунт».
  void openLogin(BuildContext context);

  /// Профиль S11 — аватар в шапке, у гостя и вошедшего (D71).
  void openProfile(BuildContext context);
}
