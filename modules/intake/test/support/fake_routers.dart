import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/presentation/shared/intake_dialogs.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:intake/router/document_picker_router.dart';
import 'package:intake/router/intake_flow_router.dart';
import 'package:intake/router/region_picker_router.dart';
import 'package:intake/router/submission_form_router.dart';
import 'package:reference/reference.dart';

/// Роутер-регистратор: запоминает вызовы, никуда не ведёт. Диалог
/// показывается по-настоящему — как в реализации навигации.
class FakeIntakeFlowRouter implements IntakeFlowRouter {
  int situationCalls = 0;
  int closeCalls = 0;
  int caseGoneShown = 0;
  int leaveCalls = 0;

  /// Статус производства каждого открытия S5 (D73).
  final List<EnforcementStatus?> situationStatuses = <EnforcementStatus?>[];

  @override
  void openSituation(
    BuildContext context, {
    required EnforcementStatus? status,
  }) {
    situationCalls++;
    situationStatuses.add(status);
  }

  @override
  void close(BuildContext context) => closeCalls++;

  @override
  Future<void> showCaseGone(BuildContext context) async {
    caseGoneShown++;
    await IntakeDialogs.showCaseGone(context);
  }

  @override
  void leaveToCases(BuildContext context) => leaveCalls++;

  /// Ответ на следующий диалог смены статуса.
  bool nextStatusChangeAnswer = true;

  int statusChangeAsked = 0;

  @override
  Future<bool> confirmStatusChange(BuildContext context) async {
    statusChangeAsked++;

    return nextStatusChangeAnswer;
  }

  /// Ответ на следующий диалог смены ответа о листе (D84).
  bool nextWritAnswerChangeAnswer = true;

  int writAnswerChangeAsked = 0;

  @override
  Future<bool> confirmWritAnswerChange(BuildContext context) async {
    writAnswerChangeAsked++;

    return nextWritAnswerChangeAnswer;
  }

  /// Итог следующей формы подачи; `null` — «назад».
  SubmissionFormResult? nextFormResult;

  int addCalls = 0;
  final List<SubmissionFormArgs> editRequests = <SubmissionFormArgs>[];

  @override
  Future<SubmissionFormResult?> addSubmission(BuildContext context) async {
    addCalls++;

    return nextFormResult;
  }

  @override
  Future<SubmissionFormResult?> editSubmission(
    BuildContext context,
    SubmissionFormArgs args,
  ) async {
    editRequests.add(args);

    return nextFormResult;
  }

  /// Код следующего выбора региона; `null` — «назад».
  String? nextRegion;

  final List<String?> regionRequests = <String?>[];

  @override
  Future<String?> pickRegion(
    BuildContext context, {
    String? currentCode,
  }) async {
    regionRequests.add(currentCode);

    return nextRegion;
  }
}

/// Роутер формы подачи: запоминает итоги, «Изменить» отдаёт
/// [nextDocument]. Подтверждение удаления — настоящий диалог.
class FakeSubmissionFormRouter implements SubmissionFormRouter {
  final List<SubmissionFormResult> results = <SubmissionFormResult>[];
  final List<String> changeRequests = <String>[];
  int closeCalls = 0;

  /// Документ, который «выберут» в «Изменить»; `null` — ушли «назад».
  CatalogItem? nextDocument;

  @override
  Future<CatalogItem?> changeDocument(
    BuildContext context, {
    required String currentId,
  }) async {
    changeRequests.add(currentId);

    return nextDocument;
  }

  @override
  Future<bool> confirmDelete(BuildContext context, {required String title}) =>
      IntakeDialogs.confirmSubmissionDelete(context, title: title);

  @override
  Future<bool> confirmCaseDelete(
    BuildContext context, {
    required String title,
    required DateTime submittedAt,
    required bool hasExitInPlan,
  }) => IntakeDialogs.confirmCaseSubmissionDelete(
    context,
    title: title,
    submittedAt: submittedAt,
    hasExitInPlan: hasExitInPlan,
  );

  @override
  void finish(BuildContext context, SubmissionFormResult result) =>
      results.add(result);

  @override
  void close(BuildContext context) => closeCalls++;
}

/// Роутер выбора документа: запоминает выбранное.
class FakeDocumentPickerRouter implements DocumentPickerRouter {
  final List<CatalogItem> picked = <CatalogItem>[];
  int closeCalls = 0;

  @override
  Future<void> pick(BuildContext context, CatalogItem item) async =>
      picked.add(item);

  @override
  void close(BuildContext context) => closeCalls++;
}

/// Роутер выбора региона: запоминает выбранные коды.
class FakeRegionPickerRouter implements RegionPickerRouter {
  final List<String> picked = <String>[];
  int closeCalls = 0;

  @override
  void pick(BuildContext context, String code) => picked.add(code);

  @override
  void close(BuildContext context) => closeCalls++;
}
