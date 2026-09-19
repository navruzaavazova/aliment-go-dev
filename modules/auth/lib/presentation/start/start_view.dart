import 'package:auth/domain/entities/start_target.dart';
import 'package:auth/presentation/start/bloc/start_bloc.dart';
import 'package:auth/router/start_router.dart';
import 'package:common_base/bloc.dart';
import 'package:flutter/material.dart';

/// Старт без собственного вида — фон темы на те миллисекунды, пока читаются
/// согласие и сессия.
class StartView extends StatelessWidget {
  const StartView({required this.router, super.key});

  final StartRouter router;

  void _onCommand(BuildContext context, StartCommand command) {
    switch (command) {
      case StartResolvedCommand(:final target):
        switch (target) {
          case StartTarget.disclaimer:
            router.goToDisclaimer(context);
          case StartTarget.login:
            router.goToLogin(context);
          case StartTarget.home:
            router.goToHome(context);
        }
    }
  }

  @override
  Widget build(BuildContext context) =>
      UiCommandsConsumer<StartBloc, StartCommand>(
        listener: _onCommand,
        child: const Scaffold(),
      );
}
