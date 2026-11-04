import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:reference/reference.dart';
import 'package:turn/data/repository/answers_draft_repository_impl.dart';
import 'package:turn/domain/entities/questions_target.dart';
import 'package:turn/domain/repository_interfaces/answers_draft_repository.dart';
import 'package:turn/domain/usecases/load_question_round_use_case.dart';
import 'package:turn/domain/usecases/save_answers_draft_use_case.dart';
import 'package:turn/domain/usecases/submit_answers_use_case.dart';
import 'package:turn/presentation/questions/bloc/questions_bloc.dart';

/// DI уточняющих вопросов (S7). Скоуп — экрана: открывает `QuestionsScreen`.
///
/// Отдельный от `TurnDiModule`: скоуп заводится по типу модуля, и S6 с S7
/// в одном типе делили бы его. Из корневого скоупа берутся
/// `TurnRepository` и `CaseRepository` (`CaseDiModule`), `QuestionBankRepository`
/// (`ReferenceDiModule`), `LocalStorage`, `SecureStorage`, `UuidGenerator`
/// и `Logger`.
class QuestionsDiModule extends BaseDiModule {
  const QuestionsDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Data
      ..registerFactory<AnswersDraftRepository>(
        () => AnswersDraftRepositoryImpl(
          localStorage: getIt<LocalStorage>(),
          secureStorage: getIt<SecureStorage>(),
          logger: getIt<Logger>(),
        ),
      )
      ///
      /// Domain
      ..registerFactory(
        () => LoadQuestionRoundUseCase(
          turnRepository: getIt<TurnRepository>(),
          caseRepository: getIt<CaseRepository>(),
          bankRepository: getIt<QuestionBankRepository>(),
          draftRepository: getIt<AnswersDraftRepository>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerFactory(
        () => SaveAnswersDraftUseCase(
          repository: getIt<AnswersDraftRepository>(),
        ),
      )
      ..registerFactory(
        () => SubmitAnswersUseCase(
          turnRepository: getIt<TurnRepository>(),
          draftRepository: getIt<AnswersDraftRepository>(),
          uuid: getIt<UuidGenerator>(),
          clock: const SystemAppClock(),
        ),
      )
      ///
      /// Presentation
      ..registerFactoryParam<QuestionsBloc, QuestionsTarget, void>(
        (target, _) => QuestionsBloc(
          target: target,
          loadRound: getIt<LoadQuestionRoundUseCase>(),
          saveDraft: getIt<SaveAnswersDraftUseCase>(),
          submitAnswers: getIt<SubmitAnswersUseCase>(),
          clock: const SystemAppClock(),
        ),
      );
  }
}
