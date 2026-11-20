import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plan/domain/entities/plan_outcome.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/entities/plan_target.dart';
import 'package:plan/domain/plan_grouping.dart';
import 'package:plan/domain/plan_guides.dart';
import 'package:plan/domain/usecases/check_guide_use_case.dart';
import 'package:plan/domain/usecases/download_document_use_case.dart';
import 'package:plan/domain/usecases/download_guide_use_case.dart';
import 'package:plan/domain/usecases/download_plan_documents_use_case.dart';
import 'package:plan/domain/usecases/load_plan_use_case.dart';
import 'package:plan/domain/usecases/open_guide_use_case.dart';
import 'package:plan/presentation/bloc/plan_bloc.dart';
import 'package:reference/reference.dart';

import '../support/plan_fixture.dart';
import '../support/plan_harness.dart'
    show FakeFileOpenService, FakeGuideRepository;

class _MockLoadPlan extends Mock implements LoadPlanUseCase {}

class _MockDownloadAll extends Mock implements DownloadPlanDocumentsUseCase {}

class _MockDownloadOne extends Mock implements DownloadDocumentUseCase {}

class _MockLogger extends Mock implements Logger {}

/// PDF-инструкция шага и «Сначала подать жалобы» в `PlanBloc` (D83,
/// SPEC AG-0047 §4, §6, §9).
void main() {
  late _MockLoadPlan loadPlan;
  late FakeGuideRepository guides;
  late FakeFileOpenService fileOpen;

  const target = PlanTarget(
    caseId: PlanFixture.caseId,
    turnId: PlanFixture.turnId,
  );
  const guideId = PlanGuides.adminClaim;

  PlanScreenData dataOf({PlanVersionArchive? archive}) => PlanGrouping.build(
    plan: PlanFixture.withAdminClaim(),
    caseTitle: PlanFixture.caseTitle,
    facts: const Facts(),
    catalog: PlanFixture.adminClaimCatalog,
    resolver: DeadlineResolver(WorkingDayCalendar.ru()),
    today: DateTime(2026, 11, 18),
    bank: PlanFixture.adminClaimBank,
    archive: archive,
  );

  setUpAll(() => registerFallbackValue(target));

  setUp(() {
    loadPlan = _MockLoadPlan();
    guides = FakeGuideRepository();
    fileOpen = FakeFileOpenService();
  });

  Future<PlanBloc> shown({PlanVersionArchive? archive}) async {
    when(() => loadPlan(any())).thenAnswer(
      (_) async => Result.success(PlanReady(dataOf(archive: archive))),
    );
    final bloc = PlanBloc(
      target: target,
      loadPlan: loadPlan,
      downloadPlanDocuments: _MockDownloadAll(),
      downloadDocument: _MockDownloadOne(),
      checkGuide: CheckGuideUseCase(repository: guides),
      downloadGuide: DownloadGuideUseCase(repository: guides),
      openGuide: OpenGuideUseCase(fileOpenService: fileOpen),
      logger: _MockLogger(),
    )..add(const PlanRequested());
    await pumpEventQueue();
    addTearDown(bloc.close);

    return bloc;
  }

  PlanGuidePhase phaseOf(PlanBloc bloc) => bloc.state.guideOf(guideId).phase;

  group('PDF-инструкция', () {
    test('файла нет — «Скачать»', () async {
      final bloc = await shown();

      expect(phaseOf(bloc), PlanGuidePhase.idle);
    });

    test('файл уже на устройстве — «Скачано» при входе', () async {
      guides.stored[guideId] = FakeGuideRepository.file;

      final bloc = await shown();

      expect(
        bloc.state.guideOf(guideId),
        const PlanGuideStatus(
          PlanGuidePhase.downloaded,
          FakeGuideRepository.file,
        ),
      );
    });

    test('тап — «Скачивается…», затем «Скачано»', () async {
      final bloc = await shown();
      guides.pending = Completer<GuideFile>();

      bloc.add(const PlanGuideTapped(guideId));
      await pumpEventQueue();
      expect(phaseOf(bloc), PlanGuidePhase.downloading);

      guides.pending!.complete(FakeGuideRepository.file);
      await pumpEventQueue();
      expect(phaseOf(bloc), PlanGuidePhase.downloaded);
      expect(guides.downloads, 1);
    });

    test('двойной тап во время скачивания — одно скачивание', () async {
      final bloc = await shown();
      guides.pending = Completer<GuideFile>();

      bloc
        ..add(const PlanGuideTapped(guideId))
        ..add(const PlanGuideTapped(guideId));
      await pumpEventQueue();
      guides.pending!.complete(FakeGuideRepository.file);
      await pumpEventQueue();

      expect(guides.downloads, 1);
    });

    test('сбой сети — ошибка, «Повторить» скачивает снова', () async {
      final bloc = await shown();
      guides.failure = const NoConnectionFailure();

      bloc.add(const PlanGuideTapped(guideId));
      await pumpEventQueue();
      expect(phaseOf(bloc), PlanGuidePhase.failed);

      guides.failure = null;
      bloc.add(const PlanGuideTapped(guideId));
      await pumpEventQueue();
      expect(phaseOf(bloc), PlanGuidePhase.downloaded);
      expect(guides.downloads, 2);
    });

    test('скачано — тап открывает файл системой', () async {
      guides.stored[guideId] = FakeGuideRepository.file;
      final bloc = await shown();

      bloc.add(const PlanGuideTapped(guideId));
      await pumpEventQueue();

      expect(fileOpen.opened, [FakeGuideRepository.file.path]);
      expect(guides.downloads, 0);
      expect(phaseOf(bloc), PlanGuidePhase.downloaded);
    });

    test('файла уже нет — снова «Скачать»', () async {
      guides.stored[guideId] = FakeGuideRepository.file;
      fileOpen.result = FileOpenResult.notFound;
      final bloc = await shown();

      bloc.add(const PlanGuideTapped(guideId));
      await pumpEventQueue();

      expect(phaseOf(bloc), PlanGuidePhase.idle);
    });

    test('нечем открыть — строка остаётся «Скачано»', () async {
      guides.stored[guideId] = FakeGuideRepository.file;
      fileOpen.result = FileOpenResult.noApp;
      final bloc = await shown();

      bloc.add(const PlanGuideTapped(guideId));
      await pumpEventQueue();

      expect(phaseOf(bloc), PlanGuidePhase.downloaded);
    });

    test('прежняя версия — PDF работает (справка)', () async {
      final bloc = await shown(archive: const PlanVersionArchive(version: 1));

      bloc.add(const PlanGuideTapped(guideId));
      await pumpEventQueue();

      expect(phaseOf(bloc), PlanGuidePhase.downloaded);
    });
  });

  group('«Сначала подать жалобы»', () {
    test('прокрутка к основному шагу с жалобой', () async {
      final bloc = await shown();
      final commands = <PlanCommand>[];
      final subscription = bloc.uiCommandsStream.listen(commands.add);
      addTearDown(subscription.cancel);

      bloc.add(const PlanFirstComplaintsTapped(2));
      await pumpEventQueue();

      expect(commands, [
        isA<PlanScrollToStepCommand>().having(
          (command) => command.planNumber,
          'planNumber',
          2,
        ),
      ]);
    });

    test('только чтение — без прокрутки', () async {
      final bloc = await shown(archive: const PlanVersionArchive(version: 1));
      final commands = <PlanCommand>[];
      final subscription = bloc.uiCommandsStream.listen(commands.add);
      addTearDown(subscription.cancel);

      bloc.add(const PlanFirstComplaintsTapped(2));
      await pumpEventQueue();

      expect(commands, isEmpty);
    });
  });
}
