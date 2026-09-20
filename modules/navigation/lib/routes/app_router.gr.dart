// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

part of 'app_router.dart';

/// generated route for
/// [AccountCreatedScreenWrapper]
class AccountCreatedRoute extends PageRouteInfo<void> {
  const AccountCreatedRoute({List<PageRouteInfo>? children})
    : super(AccountCreatedRoute.name, initialChildren: children);

  static const String name = 'AccountCreatedRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const AccountCreatedScreenWrapper();
    },
  );
}

/// generated route for
/// [CasesStubScreenWrapper]
class CasesStubRoute extends PageRouteInfo<void> {
  const CasesStubRoute({List<PageRouteInfo>? children})
    : super(CasesStubRoute.name, initialChildren: children);

  static const String name = 'CasesStubRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const CasesStubScreenWrapper();
    },
  );
}

/// generated route for
/// [DisclaimerScreenWrapper]
class DisclaimerRoute extends PageRouteInfo<void> {
  const DisclaimerRoute({List<PageRouteInfo>? children})
    : super(DisclaimerRoute.name, initialChildren: children);

  static const String name = 'DisclaimerRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const DisclaimerScreenWrapper();
    },
  );
}

/// generated route for
/// [IntakeStubScreenWrapper]
class IntakeStubRoute extends PageRouteInfo<void> {
  const IntakeStubRoute({List<PageRouteInfo>? children})
    : super(IntakeStubRoute.name, initialChildren: children);

  static const String name = 'IntakeStubRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const IntakeStubScreenWrapper();
    },
  );
}

/// generated route for
/// [LoginScreenWrapper]
class LoginRoute extends PageRouteInfo<void> {
  const LoginRoute({List<PageRouteInfo>? children})
    : super(LoginRoute.name, initialChildren: children);

  static const String name = 'LoginRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const LoginScreenWrapper();
    },
  );
}

/// generated route for
/// [PasswordResetScreenWrapper]
class PasswordResetRoute extends PageRouteInfo<PasswordResetRouteArgs> {
  PasswordResetRoute({
    required String email,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         PasswordResetRoute.name,
         args: PasswordResetRouteArgs(email: email, key: key),
         initialChildren: children,
       );

  static const String name = 'PasswordResetRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<PasswordResetRouteArgs>();
      return PasswordResetScreenWrapper(email: args.email, key: args.key);
    },
  );
}

class PasswordResetRouteArgs {
  const PasswordResetRouteArgs({required this.email, this.key});

  final String email;

  final Key? key;

  @override
  String toString() {
    return 'PasswordResetRouteArgs{email: $email, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! PasswordResetRouteArgs) return false;
    return email == other.email && key == other.key;
  }

  @override
  int get hashCode => email.hashCode ^ key.hashCode;
}

/// generated route for
/// [RegisterScreenWrapper]
class RegisterRoute extends PageRouteInfo<void> {
  const RegisterRoute({List<PageRouteInfo>? children})
    : super(RegisterRoute.name, initialChildren: children);

  static const String name = 'RegisterRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const RegisterScreenWrapper();
    },
  );
}

/// generated route for
/// [StartScreenWrapper]
class StartRoute extends PageRouteInfo<void> {
  const StartRoute({List<PageRouteInfo>? children})
    : super(StartRoute.name, initialChildren: children);

  static const String name = 'StartRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const StartScreenWrapper();
    },
  );
}

/// generated route for
/// [VerifyEmailScreenWrapper]
class VerifyEmailRoute extends PageRouteInfo<VerifyEmailRouteArgs> {
  VerifyEmailRoute({
    required VerifyEmailArgs args,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         VerifyEmailRoute.name,
         args: VerifyEmailRouteArgs(args: args, key: key),
         initialChildren: children,
       );

  static const String name = 'VerifyEmailRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<VerifyEmailRouteArgs>();
      return VerifyEmailScreenWrapper(args: args.args, key: args.key);
    },
  );
}

class VerifyEmailRouteArgs {
  const VerifyEmailRouteArgs({required this.args, this.key});

  final VerifyEmailArgs args;

  final Key? key;

  @override
  String toString() {
    return 'VerifyEmailRouteArgs{args: $args, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! VerifyEmailRouteArgs) return false;
    return args == other.args && key == other.key;
  }

  @override
  int get hashCode => args.hashCode ^ key.hashCode;
}
