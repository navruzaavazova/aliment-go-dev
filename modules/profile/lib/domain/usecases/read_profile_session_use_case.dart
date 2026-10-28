import 'package:core_contracts/core_contracts.dart';
import 'package:profile/domain/entities/profile_data.dart';
import 'package:tokens/tokens.dart';

/// Кого показывать сразу, без сети (D71): гость или аккаунт с почтой
/// из сессии. Подпись и числа из `/me` профиль добирает следом
/// (`LoadAccountUseCase`) — экран не ждёт сеть и не знает экрана загрузки.
class ReadProfileSessionUseCase
    extends UseCase<ProfileData, EmptyUseCaseParams> {
  const ReadProfileSessionUseCase({
    required this._tokensService,
    required this._accounts,
  });

  final TokensService _tokensService;
  final SessionAccountService _accounts;

  @override
  Future<ProfileData> makeRequest(EmptyUseCaseParams params) async {
    if (!await _tokensService.hasLiveSession()) return const GuestProfile();

    return AccountProfile(email: await _accounts.currentEmail() ?? '');
  }
}
