import 'package:auth/di/auth_di_module.dart';
import 'package:auth/presentation/login/bloc/login_bloc.dart';
import 'package:auth/presentation/login/login_view.dart';
import 'package:auth/router/login_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';

/// Точка входа на S1.1 — единственное место экрана, где трогают DI-контейнер.
class LoginScreen extends StatelessWidget {
  const LoginScreen({
    required this.router,
    this.initialEmail,
    this.isSessionExpired = false,
    this.module = const AuthDiModule(),
    super.key,
  });

  final LoginRouter router;

  /// Почта, подставленная в поле: после 401 — аккаунт истёкшей сессии
  /// (SPEC AG-0031 §5). Пароль всегда пуст.
  final String? initialEmail;

  /// На вход увела истёкшая сессия — при открытии тост «Сеанс закончился».
  final bool isSessionExpired;

  final AuthDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<AuthDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<LoginBloc>(
      create: (_) {
        final bloc = module.get<LoginBloc>();
        final email = initialEmail;
        if (email != null) bloc.add(LoginEmailChangedEvent(email));

        return bloc;
      },
      child: LoginView(
        router: router,
        initialEmail: initialEmail,
        isSessionExpired: isSessionExpired,
      ),
    ),
  );
}
