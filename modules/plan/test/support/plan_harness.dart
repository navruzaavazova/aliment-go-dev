import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plan/di/plan_di_module.dart';
import 'package:plan/domain/entities/plan_outcome.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/entities/plan_target.dart';
import 'package:plan/domain/entities/submissions_entry.dart';
import 'package:plan/domain/plan_grouping.dart';
import 'package:plan/domain/services/plan_lawyer_contacts.dart';
import 'package:plan/domain/services/plan_links.dart';
import 'package:plan/domain/usecases/check_guide_use_case.dart';
import 'package:plan/domain/usecases/download_document_use_case.dart';
import 'package:plan/domain/usecases/download_guide_use_case.dart';
import 'package:plan/domain/usecases/download_plan_documents_use_case.dart';
import 'package:plan/domain/usecases/load_plan_use_case.dart';
import 'package:plan/domain/usecases/open_guide_use_case.dart';
import 'package:plan/presentation/bloc/plan_bloc.dart';
import 'package:plan/presentation/plan_screen.dart';
import 'package:plan/router/plan_router.dart';
import 'package:reference/reference.dart';
import 'package:ui_kit/ui_kit.dart';

import 'plan_fixture.dart';

class MockLoadPlanUseCase extends Mock implements LoadPlanUseCase {}

class MockDownloadPlanDocumentsUseCase extends Mock
    implements DownloadPlanDocumentsUseCase {}

class MockDownloadDocumentUseCase extends Mock
    implements DownloadDocumentUseCase {}

class MockLogger extends Mock implements Logger {}

/// Справочные PDF на «устройстве» (D83): [stored] — что лежит; скачивание —
/// [failure] или [pending]; [downloads] — сколько раз качали.
class FakeGuideRepository implements GuideRepository {
  final Map<String, GuideFile> stored = {};
  int downloads = 0;

  /// Задан — скачивание ждёт его.
  Completer<GuideFile>? pending;

  /// Ошибка скачивания; `null` — скачивается [file].
  AppFailure? failure;

  static const GuideFile file = GuideFile(
    path: '/support/guides/admin_claim.pdf',
    sizeBytes: 1260905,
  );

  @override
  Future<GuideFile?> local(String guideId) async => stored[guideId];

  @override
  Future<GuideFile> download(String guideId) async {
    downloads++;
    final wait = pending;
    final result = wait == null ? file : await wait.future;
    final error = failure;
    if (error != null) throw error;
    stored[guideId] = result;

    return result;
  }
}

/// «Открыть» файл: запоминает пути, отвечает [result].
class FakeFileOpenService implements FileOpenService {
  final List<String> opened = [];
  FileOpenResult result = FileOpenResult.opened;

  @override
  Future<FileOpenResult> open(String path, {String? mimeType}) async {
    opened.add(path);

    return result;
  }
}

/// «Открыть сайт» шага: запоминает, какой сайт просили.
class FakePlanLinks implements PlanLinks {
  final List<StepLink> opened = [];

  @override
  Future<void> open(StepLink link) async => opened.add(link);
}

/// Контакты юриста: запоминает, какой чат открывали; [opens] — открылось ли.
class FakePlanLawyerContacts implements PlanLawyerContacts {
  final List<PlanLawyerChannel> opened = [];
  bool opens = true;

  /// Задан — открытие ждёт его: мессенджер ещё открывается.
  Completer<bool>? pending;

  @override
  String contactOf(PlanLawyerChannel channel) => switch (channel) {
    PlanLawyerChannel.telegram => '@pravogolik',
    PlanLawyerChannel.max => '+7 913 733 23 63',
  };

  @override
  Future<bool> open(PlanLawyerChannel channel) async {
    opened.add(channel);

    return pending?.future ?? opens;
  }
}

class FakeDownloadPlanDocumentsParams extends Fake
    implements DownloadPlanDocumentsParams {}

class FakeDownloadDocumentParams extends Fake
    implements DownloadDocumentParams {}

/// Роутер-регистратор: запоминает выходы, никуда не ведёт.
class FakePlanRouter implements PlanRouter {
  int caseCalls = 0;
  final List<String> documents = <String>[];

  /// Шаг из `openDocument`: номер и название.
  final List<(int?, String?)> documentSteps = <(int?, String?)>[];

  /// Что вернёт S9: `true` — на ней что-то сохранили или собрали.
  bool documentChanged = false;

  /// `editSituation`: название дела и допущение.
  final List<(String, String?)> situations = <(String, String?)>[];

  @override
  void openCase(BuildContext context) => caseCalls++;

  /// `openBlock`: блок и «Пройти заново» (D74).
  final List<(String, bool)> blocks = <(String, bool)>[];

  /// `openBlock` с кнопки шага-отметки: блок и вопросы `ask` (D89).
  final List<(String, List<String>)> asks = <(String, List<String>)>[];

  @override
  void openBlock(
    BuildContext context, {
    required String blockId,
    bool isRestart = false,
    List<String> ask = const [],
  }) =>
      ask.isEmpty ? blocks.add((blockId, isRestart)) : asks.add((blockId, ask));

  /// `updateBlock`: блоки хода после ответа (AG-0039).
  final List<String> updatedBlocks = <String>[];

  /// `updateBlock`: отпечатки ответов — ключ идемпотентности.
  final List<String> replyKeys = <String>[];

  @override
  void updateBlock(
    BuildContext context, {
    required String blockId,
    required String replyKey,
  }) {
    updatedBlocks.add(blockId);
    replyKeys.add(replyKey);
  }

  /// S8 в архиве: «Назад» и текущая S8 по ходу (D72).
  int backCalls = 0;
  final List<String> currentPlans = <String>[];

  @override
  void back(BuildContext context) => backCalls++;

  @override
  void openCurrentPlan(BuildContext context, {required String turnId}) =>
      currentPlans.add(turnId);

  @override
  void editSituation(
    BuildContext context, {
    required String caseTitle,
    String? disputedAssumption,
    EnforcementStatus? enforcementStatus,
  }) {
    situations.add((caseTitle, disputedAssumption));
    situationStatuses.add(enforcementStatus);
  }

  /// Статус производства каждого открытия S5 (D73).
  final List<EnforcementStatus?> situationStatuses = <EnforcementStatus?>[];

  /// Срок шага и день плана каждого открытия S9 (AG-0022).
  final List<(Deadline?, DateTime?)> documentPlans = <(Deadline?, DateTime?)>[];

  @override
  Future<bool> openDocument(
    BuildContext context, {
    required String templateId,
    int? stepNumber,
    String? stepTitle,
    Deadline? deadline,
    DateTime? planCreatedAt,
  }) async {
    documents.add(templateId);
    documentSteps.add((stepNumber, stepTitle));
    documentPlans.add((deadline, planCreatedAt));

    return documentChanged;
  }

  /// Подачи каждой правки по «Пришёл ответ» (D73).
  final List<Submission> editedSubmissions = <Submission>[];

  /// Что вернёт правка подачи: `true` — сохранили.
  bool submissionEdited = false;

  @override
  Future<bool> editSubmission(
    BuildContext context, {
    required Submission submission,
    required CatalogItem item,
  }) async {
    editedSubmissions.add(submission);

    return submissionEdited;
  }

  /// Ответ на диалог смены статуса (D84): `true` — «Сменить».
  bool statusChangeAnswer = true;
  int statusChangeAsked = 0;

  /// Анкеты готового дела: название дела и новый статус (D84).
  final List<(String, EnforcementStatus)> caseIntakes =
      <(String, EnforcementStatus)>[];

  @override
  Future<bool> confirmStatusChange(BuildContext context) async {
    statusChangeAsked++;

    return statusChangeAnswer;
  }

  @override
  Future<void> openCaseIntake(
    BuildContext context, {
    required String caseTitle,
    required EnforcementStatus status,
  }) async => caseIntakes.add((caseTitle, status));

  /// Название дела каждого открытия «Мои подачи» (AG-0023).
  final List<String> submissions = <String>[];

  /// Что вернут «Мои подачи»: `true` — подачи меняли.
  bool submissionsChanged = false;

  @override
  Future<bool> openSubmissions(
    BuildContext context, {
    required String caseTitle,
  }) async {
    submissions.add(caseTitle);

    return submissionsChanged;
  }
}

/// DI плана для тестов: use case'ы — моки, блок настоящий.
class PlanTestDiModule extends PlanDiModule {
  const PlanTestDiModule({
    required this.loadPlan,
    required this.downloadPlanDocuments,
    required this.downloadDocument,
    required this.logger,
    required this.links,
    required this.lawyer,
    required this.guides,
    required this.fileOpen,
  });

  final FakeGuideRepository guides;
  final FakeFileOpenService fileOpen;
  final MockLoadPlanUseCase loadPlan;
  final MockDownloadPlanDocumentsUseCase downloadPlanDocuments;
  final MockDownloadDocumentUseCase downloadDocument;
  final MockLogger logger;
  final FakePlanLinks links;
  final FakePlanLawyerContacts lawyer;

  @override
  void initModule(GetIt getIt) => getIt
    ..registerFactory<PlanLinks>(() => links)
    ..registerFactory<PlanLawyerContacts>(() => lawyer)
    ..registerFactoryParam<PlanBloc, PlanTarget, void>(
      (target, _) => PlanBloc(
        target: target,
        loadPlan: loadPlan,
        downloadPlanDocuments: downloadPlanDocuments,
        downloadDocument: downloadDocument,
        checkGuide: CheckGuideUseCase(repository: guides),
        downloadGuide: DownloadGuideUseCase(repository: guides),
        openGuide: OpenGuideUseCase(fileOpenService: fileOpen),
        logger: logger,
      ),
    );
}

/// Корпус макета 402 × 874.
const Size planSurfaceSize = Size(402, 874);

/// Всё, что нужно виджет-тесту S8. Один экземпляр на тест.
class PlanHarness {
  PlanHarness._();

  static Future<PlanHarness> setUp() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
    registerFallbackValue(target);
    registerFallbackValue(FakeDownloadPlanDocumentsParams());
    registerFallbackValue(FakeDownloadDocumentParams());
    await AppDateFormat.ensureInitialized();

    return PlanHarness._();
  }

  static const target = PlanTarget(
    caseId: PlanFixture.caseId,
    turnId: PlanFixture.turnId,
  );

  final MockLoadPlanUseCase loadPlan = MockLoadPlanUseCase();
  final MockDownloadPlanDocumentsUseCase downloadPlanDocuments =
      MockDownloadPlanDocumentsUseCase();
  final MockDownloadDocumentUseCase downloadDocument =
      MockDownloadDocumentUseCase();
  final MockLogger logger = MockLogger();
  final FakePlanRouter router = FakePlanRouter();
  final FakePlanLinks links = FakePlanLinks();
  final FakePlanLawyerContacts lawyer = FakePlanLawyerContacts();
  final FakeGuideRepository guides = FakeGuideRepository();
  final FakeFileOpenService fileOpen = FakeFileOpenService();
  late final PlanTestDiModule module = PlanTestDiModule(
    guides: guides,
    fileOpen: fileOpen,
    loadPlan: loadPlan,
    downloadPlanDocuments: downloadPlanDocuments,
    downloadDocument: downloadDocument,
    logger: logger,
    links: links,
    lawyer: lawyer,
  );

  /// План из фикстуры через настоящую группировку.
  static PlanReady ready(
    Plan plan, {
    DateTime? today,
    Facts? facts,
    DateTime? archivedAt,
    PlanVersionArchive? archive,
    DateTime? staleSince,
    QuestionBank? bank,
    SubmissionsEntry? submissionsEntry,
    Catalog? catalog,
    DeadlineAnchors anchors = const DeadlineAnchors(),
    RawFacts rawFacts = RawFacts.empty,
  }) => PlanReady(
    PlanGrouping.build(
      plan: plan,
      caseTitle: PlanFixture.caseTitle,
      facts: facts ?? PlanFixture.caseEntity().facts,
      catalog: catalog ?? PlanFixture.catalog,
      anchors: anchors,
      resolver: DeadlineResolver(WorkingDayCalendar.ru()),
      today: today ?? PlanFixture.today,
      archivedAt: archivedAt,
      archive: archive,
      staleSince: staleSince,
      bank: bank,
      submissionsEntry: submissionsEntry,
      rawFacts: rawFacts,
    ),
  );

  /// «Действий не требуется» (D74) из фикстуры через настоящую группировку;
  /// [facts] и [bank] — шит спецблоков на П9 (AG-0051).
  static PlanNoAction noAction(
    Plan plan, {
    DateTime? archivedAt,
    PlanVersionArchive? archive,
    Facts? facts,
    QuestionBank? bank,
  }) => PlanNoAction(
    ready(
      plan,
      archivedAt: archivedAt,
      archive: archive,
      facts: facts,
      bank: bank,
    ).data,
  );

  /// S8 в архиве: версия 1, текущая — по ходу `turn-v2` (D72, D79).
  static const archiveTarget = PlanTarget.version(
    caseId: PlanFixture.caseId,
    version: 1,
    currentTurnId: 'turn-v2',
  );

  static const archive = PlanVersionArchive(
    version: 1,
    currentTurnId: 'turn-v2',
  );

  static PlanStopped stop(StopReason reason, {DateTime? archivedAt}) =>
      PlanStopped(
        reason: reason,
        caseTitle: PlanFixture.caseTitle,
        completedAt: DateTime(2026, 9, 19, 10),
        archivedAt: archivedAt,
      );

  /// Загрузка отвечает [outcome]. Ответ создаётся на вызове: `Future`
  /// из `setUp` живёт вне fake-async зоны теста.
  void whenOutcome(PlanOutcome outcome) =>
      when(() => loadPlan(any()))
          .thenAnswer((_) async => Result.success(outcome));

  void whenFailure(AppFailure failure) =>
      when(() => loadPlan(any()))
          .thenAnswer((_) async => Result.failure(failure));

  Future<void> pump(
    WidgetTester tester, {
    double textScale = 1,
    Size surfaceSize = planSurfaceSize,
    bool settle = true,
    PlanTarget target = target,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = surfaceSize;
    addTearDown(tester.view.reset);
    const padding = EdgeInsets.only(top: 58, bottom: 34);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AlgTheme.light(),
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, navigator) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: padding,
            viewPadding: padding,
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: navigator ?? const SizedBox.shrink(),
        ),
        home: PlanScreen(target: target, router: router, module: module),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }
}
