import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:situation/data/repository/situation_draft_repository_impl.dart';
import 'package:situation/domain/repository_interfaces/situation_draft_repository.dart';
import 'package:situation/domain/usecases/attach_situation_draft_use_case.dart';
import 'package:situation/domain/usecases/read_situation_draft_use_case.dart';
import 'package:situation/domain/usecases/save_situation_draft_use_case.dart';
import 'package:situation/domain/usecases/submit_situation_use_case.dart';
import 'package:situation/presentation/bloc/situation_bloc.dart';
import 'package:situation/presentation/situation_args.dart';
import 'package:tokens/tokens.dart';

/// DI ситуации (S5). Скоуп — экрана: открывает `SituationScreen`.
/// Ход дела и дело из анкеты приезжают из `case_data` (D46): фича от анкеты
/// не зависит.
///
/// Из корневого скоупа берутся `SecureStorage`, `LocalStorage`,
/// `UuidGenerator`, `Logger`, `TokensService`, `TurnRepository`
/// (`CaseDiModule`) и `PendingCaseService` (D51).
class SituationDiModule extends BaseDiModule {
  const SituationDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Data
      ..registerFactory<SituationDraftRepository>(
        () => SituationDraftRepositoryImpl(
          secureStorage: getIt<SecureStorage>(),
          localStorage: getIt<LocalStorage>(),
          uuid: getIt<UuidGenerator>(),
          logger: getIt<Logger>(),
        ),
      )
      ///
      /// Domain
      ..registerFactory(
        () => ReadSituationDraftUseCase(
          repository: getIt<SituationDraftRepository>(),
        ),
      )
      ..registerFactory(
        () => SaveSituationDraftUseCase(
          repository: getIt<SituationDraftRepository>(),
        ),
      )
      ..registerFactory(
        () => AttachSituationDraftUseCase(
          repository: getIt<SituationDraftRepository>(),
        ),
      )
      ..registerFactory(
        () => SubmitSituationUseCase(
          tokensService: getIt<TokensService>(),
          turnRepository: getIt<TurnRepository>(),
          pendingCase: getIt<PendingCaseService>(),
          draftRepository: getIt<SituationDraftRepository>(),
          uuid: getIt<UuidGenerator>(),
          logger: getIt<Logger>(),
        ),
      )
      ///
      /// Presentation
      ..registerFactoryParam<SituationBloc, SituationArgs, void>(
        (args, _) => SituationBloc(
          args: args,
          readDraft: getIt<ReadSituationDraftUseCase>(),
          saveDraft: getIt<SaveSituationDraftUseCase>(),
          attachDraft: getIt<AttachSituationDraftUseCase>(),
          submit: getIt<SubmitSituationUseCase>(),
          pendingCase: getIt<PendingCaseService>(),
        ),
      );
  }
}
