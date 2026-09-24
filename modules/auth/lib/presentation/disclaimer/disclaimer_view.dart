import 'dart:async';
import 'dart:math' as math;

import 'package:auth/domain/services/auth_links.dart';
import 'package:auth/presentation/disclaimer/bloc/disclaimer_bloc.dart';
import 'package:auth/presentation/disclaimer/widgets/disclaimer_grid.dart';
import 'package:auth/presentation/disclaimer/widgets/disclaimer_hero.dart';
import 'package:auth/presentation/disclaimer/widgets/disclaimer_sheet.dart';
import 'package:auth/presentation/shared/auth_toast.dart';
import 'package:auth/router/disclaimer_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';

/// S0: полноэкранная композиция и шит снизу (SPEC §3, S0) — не каркас
/// `ScreenHeader` + скролл.
class DisclaimerView extends StatelessWidget
    with AddEvent<DisclaimerBloc, DisclaimerEvent> {
  const DisclaimerView({required this.router, required this.links, super.key});

  /// Сколько верха экрана остаётся картинке, даже когда шит не помещается:
  /// иначе от S0 остался бы один шит.
  static const double _minHeroHeight = 120;

  final DisclaimerRouter router;
  final AuthLinks links;

  void _onCommand(BuildContext context, DisclaimerCommand command) {
    switch (command) {
      case DisclaimerDoneCommand(isFirstConsent: true):
        router.goToIntake(context);
      case DisclaimerDoneCommand(isFirstConsent: false):
        router.goToStart(context);
      case DisclaimerLoginCommand():
        router.goToLogin(context);
      case DisclaimerNotSavedCommand():
        showAuthMessage(context, context.locale.authDisclaimerNotSaved);
    }
  }

  @override
  Widget build(BuildContext context) =>
      UiCommandsConsumer<DisclaimerBloc, DisclaimerCommand>(
        listener: _onCommand,
        child: Scaffold(
          body: Stack(
            children: <Widget>[
              const Positioned.fill(child: DisclaimerGrid()),
              LayoutBuilder(
                builder: (context, constraints) => Column(
                  // Верх прижат влево с полями экрана, шит — во всю ширину.
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Expanded(
                      child: SafeArea(bottom: false, child: DisclaimerHero()),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: math.max(
                          0,
                          constraints.maxHeight -
                              _minHeroHeight -
                              context.viewPadding.top,
                        ),
                      ),
                      child: DisclaimerSheet(
                        onAccept: () =>
                            add(context, const DisclaimerAcceptedEvent()),
                        onLogin: () =>
                            add(context, const DisclaimerLoginRequestedEvent()),
                        onPolicyTap: () => unawaited(links.openPrivacyPolicy()),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
