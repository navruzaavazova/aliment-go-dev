import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:profile/domain/entities/account.dart';
import 'package:profile/domain/entities/profile_data.dart';
import 'package:profile/domain/usecases/load_account_use_case.dart';
import 'package:profile/domain/usecases/logout_use_case.dart';
import 'package:profile/domain/usecases/prepare_logout_use_case.dart';
import 'package:profile/domain/usecases/read_profile_session_use_case.dart';

part 'profile_command.dart';
part 'profile_event.dart';
part 'profile_state.dart';

/// Профиль S11 и S11-guest (SPEC AG-0032 §2–5, D71).
///
/// - Загрузка: сразу — гость или почта из сессии
///   ([ReadProfileSessionUseCase]), следом `/me` ([LoadAccountUseCase]) —
///   подпись и числа. `/me` не ответил — карточка без подписи, остальное
///   работает. Вернулись на экран (гость вошёл) — перечитать тихо.
/// - Выход: диалог `logout` или `logout-draft` по анкете без дела, затем
///   [LogoutUseCase] и вход с почтой.
/// - Удаление, шаг 1: диалог с числами `/me`. Их нет — `/me` ещё раз;
///   не вышло — тост «Нет сети», шаг 1 не открывается.
class ProfileBloc extends BaseBloc<ProfileEvent, ProfileState>
    with UiCommands<ProfileCommand> {
  ProfileBloc({
    required this._readSession,
    required this._loadAccount,
    required this._prepareLogout,
    required this._logout,
    required this._appInfo,
  }) : super(const ProfileState()) {
    on<ProfileLoadEvent>(_onLoad, transformer: sequential());
    on<ProfileLogoutTapped>(
      (_, emit) => _onLogoutTapped(),
      transformer: droppable(),
    );
    on<ProfileLogoutConfirmed>(_onLogoutConfirmed, transformer: droppable());
    on<ProfileDeleteTapped>(_onDeleteTapped, transformer: droppable());
    on<ProfileNavigationEvent>(_onNavigation);
  }

  final ReadProfileSessionUseCase _readSession;
  final LoadAccountUseCase _loadAccount;
  final PrepareLogoutUseCase _prepareLogout;
  final LogoutUseCase _logout;
  final AppInfoService _appInfo;

  Future<void> _onLoad(
    ProfileLoadEvent event,
    Emitter<ProfileState> emit,
  ) async {
    final appInfo = state.appInfo ?? await _appInfo.read();
    final session = await _readSession(const EmptyUseCaseParams());
    if (isClosed) return;

    final data = session.fold(onSuccess: (data) => data, onFailure: onFailure);
    final known = state.data;
    // Тот же аккаунт — показанные числа остаются до ответа `/me`; другой —
    // сбрасываются. Почта сессии не прочиталась — аккаунт тот же: сессия
    // за время жизни экрана не менялась.
    final isSameAccount =
        known is AccountProfile &&
        data is AccountProfile &&
        (data.email == null || _sameEmail(data.email, known.email));
    emit(
      ProfileState(
        data: isSameAccount
            ? AccountProfile(
                email: data.email ?? known.email,
                account: known.account,
              )
            : data,
        appInfo: appInfo,
      ),
    );
    if (data is! AccountProfile) return;

    final account = await _loadAccount(const EmptyUseCaseParams());
    if (isClosed) return;

    // Без сети и при ошибке — карточка из сессии (SPEC §2); 401 уводит
    // на вход интерцептор.
    final loaded = account.fold(
      onSuccess: (account) => account,
      onFailure: (_) => null,
    );
    if (loaded != null) {
      emit(
        state.copyWith(
          data: AccountProfile(email: loaded.email, account: loaded),
        ),
      );
    }
  }

  Future<void> _onLogoutTapped() async {
    final data = state.data;
    if (data is! AccountProfile) return;

    final result = await _prepareLogout(const EmptyUseCaseParams());
    if (isClosed) return;

    addUiCommand(
      ProfileConfirmLogoutCommand(
        email: data.email,
        draftStep: result.fold(
          onSuccess: (step) => step,
          onFailure: (_) => null,
        ),
      ),
    );
  }

  Future<void> _onLogoutConfirmed(
    ProfileLogoutConfirmed event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(isLeaving: true));
    final result = await _logout(const EmptyUseCaseParams());
    if (isClosed) return;

    result.fold(
      onSuccess: (email) => addUiCommand(ProfileLoggedOutCommand(email)),
      onFailure: onFailure,
    );
  }

  Future<void> _onDeleteTapped(
    ProfileDeleteTapped event,
    Emitter<ProfileState> emit,
  ) async {
    final data = state.data;
    if (data is! AccountProfile) return;

    final known = data.account;
    if (known != null) {
      addUiCommand(ProfileConfirmDeleteCommand(known));

      return;
    }

    final result = await _loadAccount(const EmptyUseCaseParams());
    if (isClosed) return;

    result.fold(
      onSuccess: (account) {
        emit(
          state.copyWith(
            data: AccountProfile(email: account.email, account: account),
          ),
        );
        addUiCommand(ProfileConfirmDeleteCommand(account));
      },
      onFailure: (failure) {
        switch (failure) {
          // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
          case UnauthorizedFailure() || RequestCancelledFailure():
            break;
          // 5xx — тот же тост до ответа дизайнера (⏳ Q67 Д-121).
          default:
            addUiCommand(const ProfileOfflineCommand());
        }
      },
    );
  }

  /// Как сравнивает сервер: после trim и нижнего регистра.
  static bool _sameEmail(String? a, String? b) =>
      a != null &&
      b != null &&
      a.trim().toLowerCase() == b.trim().toLowerCase();

  void _onNavigation(ProfileNavigationEvent event, Emitter<ProfileState> emit) {
    final command = switch (event) {
      ProfileBackTapped() => const ProfileBackCommand(),
      ProfilePolicyTapped() => const ProfileOpenPolicyCommand(),
      ProfileLoginTapped() => const ProfileOpenLoginCommand(),
      ProfileRegisterTapped() => const ProfileOpenRegisterCommand(),
      // Шаг 1 показывается только с ответом `/me` — почта из него.
      ProfileDeleteContinued() => switch (state.data) {
        AccountProfile(:final account?) => ProfileOpenDeleteConfirmCommand(
          account.email,
        ),
        _ => null,
      },
    };
    if (command != null) addUiCommand(command);
  }
}
