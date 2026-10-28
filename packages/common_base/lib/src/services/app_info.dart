import 'package:equatable/equatable.dart';

/// Версия сборки: «Версия» в профиле S11 — `{version} ({build})`.
class AppInfo extends Equatable {
  const AppInfo({required this.version, required this.build});

  /// `1.4.0` — `version` из `pubspec.yaml` до `+`.
  final String version;

  /// `128` — номер сборки после `+`.
  final String build;

  @override
  List<Object?> get props => [version, build];
}
