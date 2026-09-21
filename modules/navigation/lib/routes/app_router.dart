// Импорты нужны и сгенерированной части (`VerifyEmailArgs`, `Key`
// в аргументах роутов): part-файл своих импортов не имеет.
import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/guards/auth_guard.dart';
import 'package:navigation/routes/transitions/root_transitions.dart';
import 'package:navigation/screen_wrappers/account_created_screen_wrapper.dart';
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
import 'package:navigation/screen_wrappers/register_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/situation_stub_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/start_screen_wrapper.dart';
import 'package:navigation/screen_wrappers/verify_email_screen_wrapper.dart';

part 'app_router.gr.dart';

/// Граф маршрутов приложения — единственная композиция навигации.
///
/// Пути заданы осмысленно (`/`, `/disclaimer`, `/auth/...`, `/cases`,
/// `/intake/...`, `/situation`): дип-линки не проектируются, но корни для
/// них заложены. Экраны дебага в граф не входят — они живут на своём
/// `Navigator` через общий [navigatorKey] (D39).
///
/// Старт (`/`) — невидимый экран: читает согласие и сессию и уходит из стека.
/// Дальше граф публичный (D43, гостевой режим): вход не требуется, пока
/// человек не упёрся в защищённый роут — анкету `/intake` или ситуацию
/// `/situation`, на них и висит [AuthGuard]. Настоящий набор защищённых
/// экранов закрепит отдельная задача.
///
/// Анкета — вложенный флоу (`docs/code_rules/navigation.md`): гвард стоит
/// на корне `/intake`, шаги — его дети, и мимо корня к ним не попасть.
/// Начального ребёнка нет намеренно: какой шаг открыть, решает корень
/// анкеты по черновику. Переходы между шагами — платформенные: своих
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
      guards: <AutoRouteGuard>[authGuard],
      customRouteBuilder: RootTransitions.fadeIn,
      children: <AutoRoute>[
        AutoRoute(page: IntakePartiesRoute.page, path: 'parties'),
        AutoRoute(page: IntakeChildrenRoute.page, path: 'children'),
        AutoRoute(page: IntakeWritRoute.page, path: 'writ'),
        AutoRoute(page: IntakeEnforcementRoute.page, path: 'enforcement'),
        AutoRoute(page: IntakeSubmissionsRoute.page, path: 'submissions'),
      ],
    ),
    // TODO(AG-0010): заглушка S5 — до модуля «Ситуация».
    AutoRoute(
      page: SituationStubRoute.page,
      path: '/situation',
      guards: <AutoRouteGuard>[authGuard],
    ),
  ];
}
