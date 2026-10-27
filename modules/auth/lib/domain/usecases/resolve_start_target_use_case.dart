import 'package:auth/domain/entities/start_target.dart';
import 'package:auth/domain/repository_interfaces/consent_repository.dart';
import 'package:auth/domain/repository_interfaces/registration_draft_repository.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:tokens/tokens.dart';

/// Куда вести на старте (SPEC §2, D43): нет согласия с текущим текстом — S0,
/// согласие есть — список дел, без сети и без входа. Исключение — истёкшая
/// сессия, которая ждёт входа меньше суток (D70): на устройстве данные
/// её владельца, гостем дальше нельзя.
///
/// Сессию старт не спрашивает: приложение открывается гостем, а вход
/// требует `AuthGuard` на защищённом экране. `TokensService` здесь остаётся
/// ради чистки устройства — см. [_forgetDevice].
class ResolveStartTargetUseCase
    extends UseCase<StartTarget, EmptyUseCaseParams> {
  const ResolveStartTargetUseCase({
    required this._consentRepository,
    required this._draftRepository,
    required this._tokensService,
    required this._accounts,
    required this._logger,
  });

  final ConsentRepository _consentRepository;
  final RegistrationDraftRepository _draftRepository;
  final TokensService _tokensService;
  final SessionAccountService _accounts;
  final Logger _logger;

  @override
  Future<StartTarget> makeRequest(EmptyUseCaseParams params) async {
    final consent = await _consentRepository.read();

    if (consent == null) {
      await _forgetDevice();

      return StartTarget.disclaimer;
    }
    // Новая версия текста: S0 снова, сессия при этом не трогается —
    // после согласия старт решается заново.
    if (!consent.isCurrent) return StartTarget.disclaimer;

    // Сутки прошли — сервис стирает данные сам и ждать никого не велит.
    final expired = await _accounts.pendingExpired();
    if (expired != null) return StartSessionExpired(email: expired.email);

    return StartTarget.home;
  }

  /// Согласия нет совсем — первый запуск или переустановка. Keychain на iOS
  /// переживает переустановку, а согласие в `SharedPreferences` — нет: без
  /// чистки переустановленное приложение работало бы в прежней сессии,
  /// которую человек не открывал. Сбой чистки старт не останавливает.
  Future<void> _forgetDevice() async {
    try {
      await _tokensService.clear();
      await _draftRepository.clear();
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Старт без согласия: сессия или черновик не очищены',
      );
    }
  }
}
