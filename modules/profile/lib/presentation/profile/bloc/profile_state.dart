part of 'profile_bloc.dart';

class ProfileState extends Equatable {
  const ProfileState({this.data, this.appInfo, this.isLeaving = false});

  /// `null` — ещё грузится.
  final ProfileData? data;

  /// Версия сборки; `null` — строка «Версия» без значения.
  final AppInfo? appInfo;

  /// Выход идёт: строки не нажимаются.
  final bool isLeaving;

  ProfileState copyWith({
    ProfileData? data,
    AppInfo? appInfo,
    bool? isLeaving,
  }) => ProfileState(
    data: data ?? this.data,
    appInfo: appInfo ?? this.appInfo,
    isLeaving: isLeaving ?? this.isLeaving,
  );

  @override
  List<Object?> get props => [data, appInfo, isLeaving];
}
