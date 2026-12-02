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
/// [BlockQuestionsScreenWrapper]
class BlockQuestionsRoute extends PageRouteInfo<BlockQuestionsRouteArgs> {
  BlockQuestionsRoute({
    required String caseId,
    required String blockId,
    bool isRestart = false,
    String? replyKey,
    List<String> ask = const [],
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         BlockQuestionsRoute.name,
         args: BlockQuestionsRouteArgs(
           caseId: caseId,
           blockId: blockId,
           isRestart: isRestart,
           replyKey: replyKey,
           ask: ask,
           key: key,
         ),
         initialChildren: children,
       );

  static const String name = 'BlockQuestionsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<BlockQuestionsRouteArgs>();
      return BlockQuestionsScreenWrapper(
        caseId: args.caseId,
        blockId: args.blockId,
        isRestart: args.isRestart,
        replyKey: args.replyKey,
        ask: args.ask,
        key: args.key,
      );
    },
  );
}

class BlockQuestionsRouteArgs {
  const BlockQuestionsRouteArgs({
    required this.caseId,
    required this.blockId,
    this.isRestart = false,
    this.replyKey,
    this.ask = const [],
    this.key,
  });

  final String caseId;

  final String blockId;

  final bool isRestart;

  final String? replyKey;

  final List<String> ask;

  final Key? key;

  @override
  String toString() {
    return 'BlockQuestionsRouteArgs{caseId: $caseId, blockId: $blockId, isRestart: $isRestart, replyKey: $replyKey, ask: $ask, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! BlockQuestionsRouteArgs) return false;
    return caseId == other.caseId &&
        blockId == other.blockId &&
        isRestart == other.isRestart &&
        replyKey == other.replyKey &&
        const ListEquality<String>().equals(ask, other.ask) &&
        key == other.key;
  }

  @override
  int get hashCode =>
      caseId.hashCode ^
      blockId.hashCode ^
      isRestart.hashCode ^
      replyKey.hashCode ^
      const ListEquality<String>().hash(ask) ^
      key.hashCode;
}

/// generated route for
/// [CaseHistoryScreenWrapper]
class CaseHistoryRoute extends PageRouteInfo<CaseHistoryRouteArgs> {
  CaseHistoryRoute({
    required String caseId,
    required String caseTitle,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         CaseHistoryRoute.name,
         args: CaseHistoryRouteArgs(
           caseId: caseId,
           caseTitle: caseTitle,
           key: key,
         ),
         initialChildren: children,
       );

  static const String name = 'CaseHistoryRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<CaseHistoryRouteArgs>();
      return CaseHistoryScreenWrapper(
        caseId: args.caseId,
        caseTitle: args.caseTitle,
        key: args.key,
      );
    },
  );
}

class CaseHistoryRouteArgs {
  const CaseHistoryRouteArgs({
    required this.caseId,
    required this.caseTitle,
    this.key,
  });

  final String caseId;

  final String caseTitle;

  final Key? key;

  @override
  String toString() {
    return 'CaseHistoryRouteArgs{caseId: $caseId, caseTitle: $caseTitle, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! CaseHistoryRouteArgs) return false;
    return caseId == other.caseId &&
        caseTitle == other.caseTitle &&
        key == other.key;
  }

  @override
  int get hashCode => caseId.hashCode ^ caseTitle.hashCode ^ key.hashCode;
}

/// generated route for
/// [CaseHubScreenWrapper]
class CaseHubRoute extends PageRouteInfo<CaseHubRouteArgs> {
  CaseHubRoute({
    required String caseId,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         CaseHubRoute.name,
         args: CaseHubRouteArgs(caseId: caseId, key: key),
         initialChildren: children,
       );

  static const String name = 'CaseHubRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<CaseHubRouteArgs>();
      return CaseHubScreenWrapper(caseId: args.caseId, key: args.key);
    },
  );
}

class CaseHubRouteArgs {
  const CaseHubRouteArgs({required this.caseId, this.key});

  final String caseId;

  final Key? key;

  @override
  String toString() {
    return 'CaseHubRouteArgs{caseId: $caseId, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! CaseHubRouteArgs) return false;
    return caseId == other.caseId && key == other.key;
  }

  @override
  int get hashCode => caseId.hashCode ^ key.hashCode;
}

/// generated route for
/// [CasesScreenWrapper]
class CasesRoute extends PageRouteInfo<void> {
  const CasesRoute({List<PageRouteInfo>? children})
    : super(CasesRoute.name, initialChildren: children);

  static const String name = 'CasesRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const CasesScreenWrapper();
    },
  );
}

/// generated route for
/// [DeleteAccountScreenWrapper]
class DeleteAccountRoute extends PageRouteInfo<DeleteAccountRouteArgs> {
  DeleteAccountRoute({
    required String email,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         DeleteAccountRoute.name,
         args: DeleteAccountRouteArgs(email: email, key: key),
         initialChildren: children,
       );

  static const String name = 'DeleteAccountRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<DeleteAccountRouteArgs>();
      return DeleteAccountScreenWrapper(email: args.email, key: args.key);
    },
  );
}

class DeleteAccountRouteArgs {
  const DeleteAccountRouteArgs({required this.email, this.key});

  final String email;

  final Key? key;

  @override
  String toString() {
    return 'DeleteAccountRouteArgs{email: $email, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DeleteAccountRouteArgs) return false;
    return email == other.email && key == other.key;
  }

  @override
  int get hashCode => email.hashCode ^ key.hashCode;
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
/// [DocumentScreenWrapper]
class DocumentRoute extends PageRouteInfo<DocumentRouteArgs> {
  DocumentRoute({
    required String caseId,
    required String templateId,
    int? stepNumber,
    String? stepTitle,
    Deadline? deadline,
    DateTime? planCreatedAt,
    String? turnId,
    DocumentEntry entry = DocumentEntry.plan,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         DocumentRoute.name,
         args: DocumentRouteArgs(
           caseId: caseId,
           templateId: templateId,
           stepNumber: stepNumber,
           stepTitle: stepTitle,
           deadline: deadline,
           planCreatedAt: planCreatedAt,
           turnId: turnId,
           entry: entry,
           key: key,
         ),
         initialChildren: children,
       );

  static const String name = 'DocumentRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<DocumentRouteArgs>();
      return DocumentScreenWrapper(
        caseId: args.caseId,
        templateId: args.templateId,
        stepNumber: args.stepNumber,
        stepTitle: args.stepTitle,
        deadline: args.deadline,
        planCreatedAt: args.planCreatedAt,
        turnId: args.turnId,
        entry: args.entry,
        key: args.key,
      );
    },
  );
}

class DocumentRouteArgs {
  const DocumentRouteArgs({
    required this.caseId,
    required this.templateId,
    this.stepNumber,
    this.stepTitle,
    this.deadline,
    this.planCreatedAt,
    this.turnId,
    this.entry = DocumentEntry.plan,
    this.key,
  });

  final String caseId;

  final String templateId;

  final int? stepNumber;

  final String? stepTitle;

  final Deadline? deadline;

  final DateTime? planCreatedAt;

  final String? turnId;

  final DocumentEntry entry;

  final Key? key;

  @override
  String toString() {
    return 'DocumentRouteArgs{caseId: $caseId, templateId: $templateId, stepNumber: $stepNumber, stepTitle: $stepTitle, deadline: $deadline, planCreatedAt: $planCreatedAt, turnId: $turnId, entry: $entry, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DocumentRouteArgs) return false;
    return caseId == other.caseId &&
        templateId == other.templateId &&
        stepNumber == other.stepNumber &&
        stepTitle == other.stepTitle &&
        deadline == other.deadline &&
        planCreatedAt == other.planCreatedAt &&
        turnId == other.turnId &&
        entry == other.entry &&
        key == other.key;
  }

  @override
  int get hashCode =>
      caseId.hashCode ^
      templateId.hashCode ^
      stepNumber.hashCode ^
      stepTitle.hashCode ^
      deadline.hashCode ^
      planCreatedAt.hashCode ^
      turnId.hashCode ^
      entry.hashCode ^
      key.hashCode;
}

/// generated route for
/// [IntakeFlowScreenWrapper]
class IntakeFlowRoute extends PageRouteInfo<IntakeFlowRouteArgs> {
  IntakeFlowRoute({
    IntakeTarget target = IntakeTarget.newCase,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         IntakeFlowRoute.name,
         args: IntakeFlowRouteArgs(target: target, key: key),
         initialChildren: children,
       );

  static const String name = 'IntakeFlowRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<IntakeFlowRouteArgs>(
        orElse: () => const IntakeFlowRouteArgs(),
      );
      return IntakeFlowScreenWrapper(target: args.target, key: args.key);
    },
  );
}

class IntakeFlowRouteArgs {
  const IntakeFlowRouteArgs({this.target = IntakeTarget.newCase, this.key});

  final IntakeTarget target;

  final Key? key;

  @override
  String toString() {
    return 'IntakeFlowRouteArgs{target: $target, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! IntakeFlowRouteArgs) return false;
    return target == other.target && key == other.key;
  }

  @override
  int get hashCode => target.hashCode ^ key.hashCode;
}

/// generated route for
/// [LoginScreenWrapper]
class LoginRoute extends PageRouteInfo<LoginRouteArgs> {
  LoginRoute({
    AuthExit exit = AuthExit.home,
    SessionExpiry? expiry,
    String? email,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         LoginRoute.name,
         args: LoginRouteArgs(
           exit: exit,
           expiry: expiry,
           email: email,
           key: key,
         ),
         initialChildren: children,
       );

  static const String name = 'LoginRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<LoginRouteArgs>(
        orElse: () => const LoginRouteArgs(),
      );
      return LoginScreenWrapper(
        exit: args.exit,
        expiry: args.expiry,
        email: args.email,
        key: args.key,
      );
    },
  );
}

class LoginRouteArgs {
  const LoginRouteArgs({
    this.exit = AuthExit.home,
    this.expiry,
    this.email,
    this.key,
  });

  final AuthExit exit;

  final SessionExpiry? expiry;

  final String? email;

  final Key? key;

  @override
  String toString() {
    return 'LoginRouteArgs{exit: $exit, expiry: $expiry, email: $email, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! LoginRouteArgs) return false;
    return exit == other.exit &&
        expiry == other.expiry &&
        email == other.email &&
        key == other.key;
  }

  @override
  int get hashCode =>
      exit.hashCode ^ expiry.hashCode ^ email.hashCode ^ key.hashCode;
}

/// generated route for
/// [MySubmissionsScreenWrapper]
class MySubmissionsRoute extends PageRouteInfo<MySubmissionsRouteArgs> {
  MySubmissionsRoute({
    required String caseId,
    required String caseTitle,
    String? turnId,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         MySubmissionsRoute.name,
         args: MySubmissionsRouteArgs(
           caseId: caseId,
           caseTitle: caseTitle,
           turnId: turnId,
           key: key,
         ),
         initialChildren: children,
       );

  static const String name = 'MySubmissionsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<MySubmissionsRouteArgs>();
      return MySubmissionsScreenWrapper(
        caseId: args.caseId,
        caseTitle: args.caseTitle,
        turnId: args.turnId,
        key: args.key,
      );
    },
  );
}

class MySubmissionsRouteArgs {
  const MySubmissionsRouteArgs({
    required this.caseId,
    required this.caseTitle,
    this.turnId,
    this.key,
  });

  final String caseId;

  final String caseTitle;

  final String? turnId;

  final Key? key;

  @override
  String toString() {
    return 'MySubmissionsRouteArgs{caseId: $caseId, caseTitle: $caseTitle, turnId: $turnId, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! MySubmissionsRouteArgs) return false;
    return caseId == other.caseId &&
        caseTitle == other.caseTitle &&
        turnId == other.turnId &&
        key == other.key;
  }

  @override
  int get hashCode =>
      caseId.hashCode ^ caseTitle.hashCode ^ turnId.hashCode ^ key.hashCode;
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
/// [PlanArchiveScreenWrapper]
class PlanArchiveRoute extends PageRouteInfo<PlanArchiveRouteArgs> {
  PlanArchiveRoute({
    required String caseId,
    required int version,
    String? currentTurnId,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         PlanArchiveRoute.name,
         args: PlanArchiveRouteArgs(
           caseId: caseId,
           version: version,
           currentTurnId: currentTurnId,
           key: key,
         ),
         initialChildren: children,
       );

  static const String name = 'PlanArchiveRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<PlanArchiveRouteArgs>();
      return PlanArchiveScreenWrapper(
        caseId: args.caseId,
        version: args.version,
        currentTurnId: args.currentTurnId,
        key: args.key,
      );
    },
  );
}

class PlanArchiveRouteArgs {
  const PlanArchiveRouteArgs({
    required this.caseId,
    required this.version,
    this.currentTurnId,
    this.key,
  });

  final String caseId;

  final int version;

  final String? currentTurnId;

  final Key? key;

  @override
  String toString() {
    return 'PlanArchiveRouteArgs{caseId: $caseId, version: $version, currentTurnId: $currentTurnId, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! PlanArchiveRouteArgs) return false;
    return caseId == other.caseId &&
        version == other.version &&
        currentTurnId == other.currentTurnId &&
        key == other.key;
  }

  @override
  int get hashCode =>
      caseId.hashCode ^
      version.hashCode ^
      currentTurnId.hashCode ^
      key.hashCode;
}

/// generated route for
/// [PlanScreenWrapper]
class PlanRoute extends PageRouteInfo<PlanRouteArgs> {
  PlanRoute({
    required String caseId,
    required String turnId,
    bool overHistory = false,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         PlanRoute.name,
         args: PlanRouteArgs(
           caseId: caseId,
           turnId: turnId,
           overHistory: overHistory,
           key: key,
         ),
         initialChildren: children,
       );

  static const String name = 'PlanRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<PlanRouteArgs>();
      return PlanScreenWrapper(
        caseId: args.caseId,
        turnId: args.turnId,
        overHistory: args.overHistory,
        key: args.key,
      );
    },
  );
}

class PlanRouteArgs {
  const PlanRouteArgs({
    required this.caseId,
    required this.turnId,
    this.overHistory = false,
    this.key,
  });

  final String caseId;

  final String turnId;

  final bool overHistory;

  final Key? key;

  @override
  String toString() {
    return 'PlanRouteArgs{caseId: $caseId, turnId: $turnId, overHistory: $overHistory, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! PlanRouteArgs) return false;
    return caseId == other.caseId &&
        turnId == other.turnId &&
        overHistory == other.overHistory &&
        key == other.key;
  }

  @override
  int get hashCode =>
      caseId.hashCode ^ turnId.hashCode ^ overHistory.hashCode ^ key.hashCode;
}

/// generated route for
/// [PrivacyPolicyScreenWrapper]
class PrivacyPolicyRoute extends PageRouteInfo<void> {
  const PrivacyPolicyRoute({List<PageRouteInfo>? children})
    : super(PrivacyPolicyRoute.name, initialChildren: children);

  static const String name = 'PrivacyPolicyRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const PrivacyPolicyScreenWrapper();
    },
  );
}

/// generated route for
/// [ProfileScreenWrapper]
class ProfileRoute extends PageRouteInfo<void> {
  const ProfileRoute({List<PageRouteInfo>? children})
    : super(ProfileRoute.name, initialChildren: children);

  static const String name = 'ProfileRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const ProfileScreenWrapper();
    },
  );
}

/// generated route for
/// [QuestionsScreenWrapper]
class QuestionsRoute extends PageRouteInfo<QuestionsRouteArgs> {
  QuestionsRoute({
    required String caseId,
    required String turnId,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         QuestionsRoute.name,
         args: QuestionsRouteArgs(caseId: caseId, turnId: turnId, key: key),
         initialChildren: children,
       );

  static const String name = 'QuestionsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<QuestionsRouteArgs>();
      return QuestionsScreenWrapper(
        caseId: args.caseId,
        turnId: args.turnId,
        key: args.key,
      );
    },
  );
}

class QuestionsRouteArgs {
  const QuestionsRouteArgs({
    required this.caseId,
    required this.turnId,
    this.key,
  });

  final String caseId;

  final String turnId;

  final Key? key;

  @override
  String toString() {
    return 'QuestionsRouteArgs{caseId: $caseId, turnId: $turnId, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! QuestionsRouteArgs) return false;
    return caseId == other.caseId && turnId == other.turnId && key == other.key;
  }

  @override
  int get hashCode => caseId.hashCode ^ turnId.hashCode ^ key.hashCode;
}

/// generated route for
/// [RegionPickerScreenWrapper]
class RegionPickerRoute extends PageRouteInfo<RegionPickerRouteArgs> {
  RegionPickerRoute({
    String? currentCode,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         RegionPickerRoute.name,
         args: RegionPickerRouteArgs(currentCode: currentCode, key: key),
         initialChildren: children,
       );

  static const String name = 'RegionPickerRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<RegionPickerRouteArgs>(
        orElse: () => const RegionPickerRouteArgs(),
      );
      return RegionPickerScreenWrapper(
        currentCode: args.currentCode,
        key: args.key,
      );
    },
  );
}

class RegionPickerRouteArgs {
  const RegionPickerRouteArgs({this.currentCode, this.key});

  final String? currentCode;

  final Key? key;

  @override
  String toString() {
    return 'RegionPickerRouteArgs{currentCode: $currentCode, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! RegionPickerRouteArgs) return false;
    return currentCode == other.currentCode && key == other.key;
  }

  @override
  int get hashCode => currentCode.hashCode ^ key.hashCode;
}

/// generated route for
/// [RegisterScreenWrapper]
class RegisterRoute extends PageRouteInfo<RegisterRouteArgs> {
  RegisterRoute({
    AuthExit exit = AuthExit.home,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         RegisterRoute.name,
         args: RegisterRouteArgs(exit: exit, key: key),
         initialChildren: children,
       );

  static const String name = 'RegisterRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<RegisterRouteArgs>(
        orElse: () => const RegisterRouteArgs(),
      );
      return RegisterScreenWrapper(exit: args.exit, key: args.key);
    },
  );
}

class RegisterRouteArgs {
  const RegisterRouteArgs({this.exit = AuthExit.home, this.key});

  final AuthExit exit;

  final Key? key;

  @override
  String toString() {
    return 'RegisterRouteArgs{exit: $exit, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! RegisterRouteArgs) return false;
    return exit == other.exit && key == other.key;
  }

  @override
  int get hashCode => exit.hashCode ^ key.hashCode;
}

/// generated route for
/// [SituationScreenWrapper]
class SituationRoute extends PageRouteInfo<SituationRouteArgs> {
  SituationRoute({
    required SituationArgs args,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         SituationRoute.name,
         args: SituationRouteArgs(args: args, key: key),
         initialChildren: children,
       );

  static const String name = 'SituationRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<SituationRouteArgs>();
      return SituationScreenWrapper(args: args.args, key: args.key);
    },
  );
}

class SituationRouteArgs {
  const SituationRouteArgs({required this.args, this.key});

  final SituationArgs args;

  final Key? key;

  @override
  String toString() {
    return 'SituationRouteArgs{args: $args, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SituationRouteArgs) return false;
    return args == other.args && key == other.key;
  }

  @override
  int get hashCode => args.hashCode ^ key.hashCode;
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
/// [SubmissionDocumentPickerScreenWrapper]
class SubmissionDocumentPickerRoute
    extends PageRouteInfo<SubmissionDocumentPickerRouteArgs> {
  SubmissionDocumentPickerRoute({
    String? currentId,
    String? caseId,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         SubmissionDocumentPickerRoute.name,
         args: SubmissionDocumentPickerRouteArgs(
           currentId: currentId,
           caseId: caseId,
           key: key,
         ),
         initialChildren: children,
       );

  static const String name = 'SubmissionDocumentPickerRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<SubmissionDocumentPickerRouteArgs>(
        orElse: () => const SubmissionDocumentPickerRouteArgs(),
      );
      return SubmissionDocumentPickerScreenWrapper(
        currentId: args.currentId,
        caseId: args.caseId,
        key: args.key,
      );
    },
  );
}

class SubmissionDocumentPickerRouteArgs {
  const SubmissionDocumentPickerRouteArgs({
    this.currentId,
    this.caseId,
    this.key,
  });

  final String? currentId;

  final String? caseId;

  final Key? key;

  @override
  String toString() {
    return 'SubmissionDocumentPickerRouteArgs{currentId: $currentId, caseId: $caseId, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SubmissionDocumentPickerRouteArgs) return false;
    return currentId == other.currentId &&
        caseId == other.caseId &&
        key == other.key;
  }

  @override
  int get hashCode => currentId.hashCode ^ caseId.hashCode ^ key.hashCode;
}

/// generated route for
/// [SubmissionFormScreenWrapper]
class SubmissionFormRoute extends PageRouteInfo<SubmissionFormRouteArgs> {
  SubmissionFormRoute({
    required SubmissionFormArgs args,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         SubmissionFormRoute.name,
         args: SubmissionFormRouteArgs(args: args, key: key),
         initialChildren: children,
       );

  static const String name = 'SubmissionFormRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<SubmissionFormRouteArgs>();
      return SubmissionFormScreenWrapper(args: args.args, key: args.key);
    },
  );
}

class SubmissionFormRouteArgs {
  const SubmissionFormRouteArgs({required this.args, this.key});

  final SubmissionFormArgs args;

  final Key? key;

  @override
  String toString() {
    return 'SubmissionFormRouteArgs{args: $args, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SubmissionFormRouteArgs) return false;
    return args == other.args && key == other.key;
  }

  @override
  int get hashCode => args.hashCode ^ key.hashCode;
}

/// generated route for
/// [TurnScreenWrapper]
class TurnRoute extends PageRouteInfo<TurnRouteArgs> {
  TurnRoute({
    required String caseId,
    required String turnId,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         TurnRoute.name,
         args: TurnRouteArgs(caseId: caseId, turnId: turnId, key: key),
         initialChildren: children,
       );

  static const String name = 'TurnRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TurnRouteArgs>();
      return TurnScreenWrapper(
        caseId: args.caseId,
        turnId: args.turnId,
        key: args.key,
      );
    },
  );
}

class TurnRouteArgs {
  const TurnRouteArgs({required this.caseId, required this.turnId, this.key});

  final String caseId;

  final String turnId;

  final Key? key;

  @override
  String toString() {
    return 'TurnRouteArgs{caseId: $caseId, turnId: $turnId, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TurnRouteArgs) return false;
    return caseId == other.caseId && turnId == other.turnId && key == other.key;
  }

  @override
  int get hashCode => caseId.hashCode ^ turnId.hashCode ^ key.hashCode;
}

/// generated route for
/// [VerifyEmailScreenWrapper]
class VerifyEmailRoute extends PageRouteInfo<VerifyEmailRouteArgs> {
  VerifyEmailRoute({
    required VerifyEmailArgs args,
    AuthExit exit = AuthExit.home,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         VerifyEmailRoute.name,
         args: VerifyEmailRouteArgs(args: args, exit: exit, key: key),
         initialChildren: children,
       );

  static const String name = 'VerifyEmailRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<VerifyEmailRouteArgs>();
      return VerifyEmailScreenWrapper(
        args: args.args,
        exit: args.exit,
        key: args.key,
      );
    },
  );
}

class VerifyEmailRouteArgs {
  const VerifyEmailRouteArgs({
    required this.args,
    this.exit = AuthExit.home,
    this.key,
  });

  final VerifyEmailArgs args;

  final AuthExit exit;

  final Key? key;

  @override
  String toString() {
    return 'VerifyEmailRouteArgs{args: $args, exit: $exit, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! VerifyEmailRouteArgs) return false;
    return args == other.args && exit == other.exit && key == other.key;
  }

  @override
  int get hashCode => args.hashCode ^ exit.hashCode ^ key.hashCode;
}
