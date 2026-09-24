// Импорты нужны и сгенерированной части (`VerifyEmailArgs`, `SituationArgs`,
// `Key` в аргументах роутов): part-файл своих импортов не имеет.
import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/guards/auth_guard.dart';
import 'package:navigation/routes/transitions/root_transitions.dart';
import 'package:navigation/screen_wrappers/account_created_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/case_hub_stub_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/cases_stub_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/disclaimer_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/intake_children_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/intake_enforcement_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/intake_flow_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/intake_parties_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/intake_submissions_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/intake_writ_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/login_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/password_reset_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/plan_stub_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/questions_stub_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/register_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/situation_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/start_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/turn_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/verify_email_screen_wrapper.dart';
import 'package:situation/situation.dart';

part 'app_router.gr.dart';

/// Граф маршрутов приложения — единственная композиция навигации.
///
/// Пути заданы осмысленно (`/`, `/disclaimer`, `/auth/...`, `/cases`,
/// `/intake/...`, `/situation`, `/turn`): дип-линки не проектируются, но корни для
/// них заложены. Экраны дебага в граф не входят — они живут на своём
/// `Navigator` через общий [navigatorKey] (D39).
///
/// Старт (`/`) — невидимый экран: читает согласие и сессию и уходит из стека.
/// Дальше граф публичный (гостевой режим, D51): гость заполняет анкету
/// `/intake` и описывает ситуацию `/situation` без аккаунта — всё на
/// устройстве. [AuthGuard] стоит там, где нужны серверные данные: ход
/// `/turn`, а с приходом фич — S3, S8–S11. Аккаунт на S5 спрашивает стена
/// аккаунта, а не гвард: после входа человек возвращается на S5 с текстом.
///
/// Анкета — вложенный флоу (`docs/code_rules/navigation.md`): шаги — дети
/// корня `/intake`, и мимо корня к ним не попасть. Начального ребёнка нет
/// намеренно: какой шаг открыть, решает корень анкеты по черновику. Переходы между шагами — платформенные: своих
/// в `NavigationMotion` нет (⏳ Q24).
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
    CustomRoute<void>(
      page: CasesStubRoute.page,
      path: '/cases',
      customRouteBuilder: RootTransitions.fadeIn,
    ),
    CustomRoute<void>(
      page: IntakeFlowRoute.page,
      path: '/intake',
      customRouteBuilder: RootTransitions.fadeIn,
      children: <AutoRoute>[
        AutoRoute(page: IntakePartiesRoute.page, path: 'parties'),
        AutoRoute(page: IntakeChildrenRoute.page, path: 'children'),
        AutoRoute(page: IntakeWritRoute.page, path: 'writ'),
        AutoRoute(page: IntakeEnforcementRoute.page, path: 'enforcement'),
        AutoRoute(page: IntakeSubmissionsRoute.page, path: 'submissions'),
      ],
    ),
    AutoRoute(page: SituationRoute.page, path: '/situation'),
    AutoRoute(
      page: TurnRoute.page,
      path: '/turn',
      guards: <AutoRouteGuard>[authGuard],
    ),
    // TODO(Javoh): заглушка хаба дела S3 — до фичи `cases`.
    AutoRoute(
      page: CaseHubStubRoute.page,
      path: '/case',
      guards: <AutoRouteGuard>[authGuard],
    ),
    // TODO(AG-0014): заглушка вопросов S7 — до экрана уточнений.
    AutoRoute(
      page: QuestionsStubRoute.page,
      path: '/questions',
      guards: <AutoRouteGuard>[authGuard],
    ),
    // TODO(Javoh): заглушка плана S8 — до экрана плана.
    AutoRoute(
      page: PlanStubRoute.page,
      path: '/plan',
      guards: <AutoRouteGuard>[authGuard],
    ),
  ];
}
