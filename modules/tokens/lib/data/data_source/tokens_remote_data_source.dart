import 'package:network/network.dart';
import 'package:tokens/data/dto/refresh_token_request.dart';
import 'package:tokens/data/dto/refresh_token_response.dart';
import 'package:tokens/data/tokens_urls.dart';

/// Remote-вызовы auth-токенов.
abstract interface class TokensRemoteDataSource {
  /// `POST` [TokensUrls.refresh]. Ошибки приходят `AppFailure`
  /// (`NetworkErrorHandler`): 401 → `UnauthorizedFailure`,
  /// оффлайн → `NoConnectionFailure`.
  Future<RefreshTokenResponse> refreshTokens(RefreshTokenRequest request);
}

/// `restClient` обязан быть собран поверх «голого» `Dio` — без
/// `AuthInterceptor`, иначе 401 на самом refresh зациклит обновление.
class TokensRemoteDataSourceImpl implements TokensRemoteDataSource {
  const TokensRemoteDataSourceImpl({required this._restClient});

  final RestClientService _restClient;

  @override
  Future<RefreshTokenResponse> refreshTokens(RefreshTokenRequest request) =>
      _restClient.post(
        TokensUrls.refresh,
        body: request.toJson(),
        parser: const ObjectParser(RefreshTokenResponse.fromJson),
      );
}
