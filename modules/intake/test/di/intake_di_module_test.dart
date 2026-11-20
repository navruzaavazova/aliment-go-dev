import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/repository/in_memory_intake_draft_repository.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';
import 'package:intake/data/service/noop_intake_sync_service.dart';
import 'package:intake/di/intake_di_module.dart';
import 'package:intake/domain/entities/intake_target.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:intake/presentation/status/bloc/status_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';

import '../support/intake_mocks.dart';
import '../support/memory_storage.dart';

class _MockCaseRepository extends Mock implements CaseRepository {}

class _MockCatalogRepository extends Mock implements CatalogRepository {}

class _MockUrlLauncher extends Mock implements AppUrlLauncher {}

/// Скоуп анкеты готового дела (D84): своя отправка и свой черновик —
/// корневая отправка нового дела в правку не попадает.
void main() {
  late FakeIntakeSyncService rootSync;

  setUp(() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
    rootSync = FakeIntakeSyncService();
    GetIt.instance
      ..registerSingleton<IntakeSyncService>(rootSync)
      ..registerSingleton<CaseRepository>(_MockCaseRepository())
      ..registerSingleton<CatalogRepository>(_MockCatalogRepository())
      ..registerSingleton<AppUrlLauncher>(_MockUrlLauncher())
      ..registerSingleton<SecureStorage>(MemorySecureStorage())
      ..registerSingleton<LocalStorage>(MemoryLocalStorage())
      ..registerSingleton<UuidGenerator>(SequentialUuid())
      ..registerSingleton<Logger>(MockLogger());
  });

  tearDown(() async {
    rootSync.dispose();
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
  });

  test(
    'правка готового дела: Noop-отправка и черновик в памяти одиночкой',
    () async {
      const module = IntakeDiModule(
        target: IntakeCaseEdit(caseId: 'case-1', caseTitle: 'Дело'),
      );
      module.pushScope();

      expect(module.get<IntakeSyncService>(), isA<NoopIntakeSyncService>());
      final repository = module.get<IntakeDraftRepository>();
      expect(repository, isA<InMemoryIntakeDraftRepository>());
      expect(module.get<IntakeDraftRepository>(), same(repository));
      expect(module.scopeName, 'IntakeDiModule.caseEdit');
      // Шаг 1 правки — только целевой статус: другой не выбирается.
      final status = module.get<StatusBloc>()
        ..add(const StatusSelectedEvent(EnforcementStatus.active));
      await pumpEventQueue();
      expect(status.state.form.status, isNull);
      await status.close();

      await module.popScope();
      // Корневая отправка нового дела на месте.
      expect(GetIt.instance<IntakeSyncService>(), same(rootSync));
    },
  );

  test('новое дело: корневая отправка и черновик в SecureStorage', () async {
    const module = IntakeDiModule();
    module.pushScope();

    expect(module.get<IntakeSyncService>(), same(rootSync));
    expect(
      module.get<IntakeDraftRepository>(),
      isA<IntakeDraftRepositoryImpl>(),
    );
    expect(module.scopeName, 'IntakeDiModule');
    final status = module.get<StatusBloc>()
      ..add(const StatusSelectedEvent(EnforcementStatus.active));
    await pumpEventQueue();
    expect(status.state.form.status, EnforcementStatus.active);
    await status.close();

    await module.popScope();
  });
}
