// Импорты нужны и сгенерированной части (`VerifyEmailArgs`, `SituationArgs`,
// `SubmissionFormArgs`, `Deadline`, `DocumentEntry`, `Key` в аргументах
// роутов): part-файл своих импортов не имеет.
import 'package:alimony_core/alimony_core.dart';
import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
// ListEquality в app_router.gr.dart — аргументы роута со списком (`ask`).
import 'package:collection/collection.dart';
import 'package:documents/documents.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/guards/auth_guard.dart';
import 'package:navigation/routes/session_expiry.dart';
import 'package:navigation/routes/transitions/root_transitions.dart';
import 'package:navigation/screen_wrappers/account_created_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/block_questions_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/case_history_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/case_hub_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/cases_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/delete_account_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/disclaimer_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/document_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/intake_flow_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/login_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/my_submissions_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/password_reset_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/plan_archive_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/plan_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/privacy_policy_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/profile_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/questions_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/region_picker_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/register_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/situation_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/start_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/submission_document_picker_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/submission_form_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/turn_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/verify_email_screen_wrapper.dart';
import 'package:situation/situation.dart';

part 'app_router.gr.dart';

/// Граф маршрутов приложения — единственная композиция навигации.
///
/// Пути заданы осмысленно (`/`, `/disclaimer`, `/auth/...`, `/cases`,
/// `/intake`, `/situation`, `/turn`): дип-линки не проектируются, но корни для
/// них заложены. Экраны дебага в граф не входят — они живут на своём
/// `Navigator` через общий [navigatorKey] (D39).
///
/// Старт (`/`) — невидимый экран: читает согласие и сессию и уходит из стека.
/// Дальше граф публичный (гостевой режим, D51): гость заполняет анкету
/// `/intake` и описывает ситуацию `/situation` без аккаунта — всё на
/// устройстве. [AuthGuard] стоит там, где нужны серверные данные: ход
/// `/turn`, хаб дела S3, S8–S10, удаление аккаунта. Профиль S11 открыт
/// гостю (D71). Аккаунт на S5 спрашивает стена аккаунта, а не гвард: после
/// входа человек возвращается на S5 с текстом.
///
/// Анкета `/intake` — один роут без детей (D55): шаги меняются внутри
/// экрана анкеты, шапка и кнопка стоят. Какой шаг открыть, решает сама
/// анкета по черновику; движение шага — её (`IntakeMotion`), а не
/// `NavigationMotion` (⏳ Q24). Выбор документа и форма подачи шага 5 —
/// отдельные роуты поверх анкеты, без гарда (AG-0019): у них своя шапка
/// без прогресса и своя липкая кнопка.
@AutoRouterConfig(replaceInRouteName: 'ScreenWrapper,Route')
class AppRouter extends RootStackRouter {
  AppRouter({required this.authGuard, super.navigatorKey});

  /// Гвард приходит снаружи, а не создаётся здесь: ему нужен `TokensService`
  /// из DI, а граф о контейнере не знает.
  final AuthGuard authGuard;

  @override
  List<AutoRoute> get routes => <AutoRoute>[
    CustomRoute<void>(
      page: StartRoute.page,
      path: '/',
      initial: true,
      customRouteBuilder: RootTransitions.holdOut,
    ),
    CustomRoute<void>(
      page: DisclaimerRoute.page,
      path: '/disclaimer',
      customRouteBuilder: RootTransitions.fadeIn,
    ),
    CustomRoute<void>(
      page: LoginRoute.page,
      path: '/auth/login',
      customRouteBuilder: RootTransitions.fadeIn,
    ),
    CustomRoute<void>(
      page: RegisterRoute.page,
      path: '/auth/register',
      customRouteBuilder: RootTransitions.slideUp,
    ),
    CustomRoute<void>(
      page: VerifyEmailRoute.page,
      path: '/auth/verify',
      customRouteBuilder: RootTransitions.slideUp,
    ),
    CustomRoute<void>(
      page: AccountCreatedRoute.page,
      path: '/auth/created',
      customRouteBuilder: RootTransitions.slideUp,
    ),
    CustomRoute<void>(
      page: PasswordResetRoute.page,
      path: '/auth/reset',
      customRouteBuilder: RootTransitions.slideUp,
    ),
    // Политика — поверх S0, S1.2 и S11, без гварда и без сети (D71).
    AutoRoute(page: PrivacyPolicyRoute.page, path: '/policy'),
    // Профиль — и гостю (S11-guest); шаг 2 удаления — только с сессией.
    AutoRoute(page: ProfileRoute.page, path: '/profile'),
    AutoRoute(
      page: DeleteAccountRoute.page,
      path: '/profile/delete',
      guards: <AutoRouteGuard>[authGuard],
    ),
    CustomRoute<void>(
      page: CasesRoute.page,
      path: '/cases',
      customRouteBuilder: RootTransitions.fadeIn,
    ),
    CustomRoute<void>(
      page: IntakeFlowRoute.page,
      path: '/intake',
      customRouteBuilder: RootTransitions.fadeIn,
    ),
    AutoRoute(page: RegionPickerRoute.page, path: '/intake/region'),
    AutoRoute(
      page: SubmissionDocumentPickerRoute.page,
      path: '/intake/submission/document',
    ),
    AutoRoute(page: SubmissionFormRoute.page, path: '/intake/submission'),
    AutoRoute(page: SituationRoute.page, path: '/situation'),
    AutoRoute(
      page: TurnRoute.page,
      path: '/turn',
      guards: <AutoRouteGuard>[authGuard],
    ),
    // Хаб дела S3 (AG-0029): S8, S5 и анкета — поверх него.
    AutoRoute(
      page: CaseHubRoute.page,
      path: '/case',
      guards: <AutoRouteGuard>[authGuard],
    ),
    AutoRoute(
      page: QuestionsRoute.page,
      path: '/questions',
      guards: <AutoRouteGuard>[authGuard],
    ),
    AutoRoute(
      page: PlanRoute.page,
      path: '/plan',
      guards: <AutoRouteGuard>[authGuard],
    ),
    // S7 вопросов спецблока поверх S8 (AG-0037, D74): «назад» — на план.
    AutoRoute(
      page: BlockQuestionsRoute.page,
      path: '/plan/block',
      guards: <AutoRouteGuard>[authGuard],
    ),
    // S10 поверх S3, S8 в архиве поверх S10 (AG-0033, D72).
    AutoRoute(
      page: CaseHistoryRoute.page,
      path: '/case/history',
      guards: <AutoRouteGuard>[authGuard],
    ),
    AutoRoute(
      page: PlanArchiveRoute.page,
      path: '/plan/archive',
      guards: <AutoRouteGuard>[authGuard],
    ),
    // S9 поверх S8: «назад» возвращает на план с его прокруткой (D61).
    AutoRoute(
      page: DocumentRoute.page,
      path: '/document',
      guards: <AutoRouteGuard>[authGuard],
    ),
    // «Мои подачи» поверх S8 или S9-submitted (AG-0023).
    AutoRoute(
      page: MySubmissionsRoute.page,
      path: '/submissions',
      guards: <AutoRouteGuard>[authGuard],
    ),
  ];
}
