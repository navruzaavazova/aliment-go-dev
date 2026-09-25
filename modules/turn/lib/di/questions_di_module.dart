import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';
import 'package:turn/data/data_source/question_bank_local_data_source.dart';
import 'package:turn/data/data_source/question_bank_remote_data_source.dart';
import 'package:turn/data/repository/answers_draft_repository_impl.dart';
import 'package:turn/data/repository/question_bank_repository_impl.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/repository_interfaces/answers_draft_repository.dart';
import 'package:turn/domain/repository_interfaces/question_bank_repository.dart';
import 'package:turn/domain/usecases/load_question_round_use_case.dart';
import 'package:turn/domain/usecases/save_answers_draft_use_case.dart';
import 'package:turn/domain/usecases/submit_answers_use_case.dart';
import 'package:turn/presentation/questions/bloc/questions_bloc.dart';

/// DI уточняющих вопросов (S7). Скоуп — экрана: открывает `QuestionsScreen`.
///
/// Отдельный от `TurnDiModule`: скоуп заводится по типу модуля, и S6 с S7
/// в одном типе делили бы его. Из корневого скоупа берутся
/// `TurnRepository` (`CaseDiModule`), `RestClientService`, `LocalStorage`,
/// `UuidGenerator` и `Logger`.
class QuestionsDiModule extends BaseDiModule {
  const QuestionsDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Data
      ..registerFactory<QuestionBankRemoteDataSource>(
        () => QuestionBankRemoteDataSourceImpl(
          restClient: getIt<RestClientService>(),
        ),
      )
      ..registerFactory<QuestionBankLocalDataSource>(
        () => QuestionBankLocalDataSourceImpl(
          localStorage: getIt<LocalStorage>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerFactory<QuestionBankRepository>(
        () => QuestionBankRepositoryImpl(
          remoteDataSource: getIt<QuestionBankRemoteDataSource>(),
          localDataSource: getIt<QuestionBankLocalDataSource>(),
        ),
      )
      ..registerFactory<AnswersDraftRepository>(
        () => AnswersDraftRepositoryImpl(
          localStorage: getIt<LocalStorage>(),
          logger: getIt<Logger>(),
        ),
      )
      ///
      /// Domain
      ..registerFactory(
        () => LoadQuestionRoundUseCase(
          turnRepository: getIt<TurnRepository>(),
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
        ),
      )
      ///
      /// Presentation
      ..registerFactoryParam<QuestionsBloc, TurnTarget, void>(
        (target, _) => QuestionsBloc(
          target: target,
          loadRound: getIt<LoadQuestionRoundUseCase>(),
          saveDraft: getIt<SaveAnswersDraftUseCase>(),
          submitAnswers: getIt<SubmitAnswersUseCase>(),
        ),
      );
  }
}
