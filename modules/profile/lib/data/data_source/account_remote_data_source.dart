import 'package:network/network.dart';
import 'package:profile/data/account_urls.dart';
import 'package:profile/data/dto/account_response.dart';
import 'package:profile/data/dto/delete_account_request.dart';
import 'package:profile/data/dto/logout_request.dart';

/// Remote-вызовы аккаунта. Ошибки — `AppFailure` из `NetworkErrorHandler`:
/// ответ с `detail.code` — `ServerFailure<ServerError>` (D42).
abstract interface class AccountRemoteDataSource {
  /// `GET` [AccountUrls.me].
  Future<AccountResponse> getAccount();

  /// `POST` [AccountUrls.deleteMe].
  Future<void> deleteAccount(DeleteAccountRequest request);

  /// `POST` [AccountUrls.logout].
  Future<void> logout(LogoutRequest request);
}

/// Общий `RestClientService`: у `logout` токены к моменту запроса стёрты —
/// `AuthInterceptor` заголовок не подставит и refresh не запустит.
class AccountRemoteDataSourceImpl implements AccountRemoteDataSource {
  const AccountRemoteDataSourceImpl({required this._restClient});

  final RestClientService _restClient;

  static const _account = ObjectParser(AccountResponse.fromJson);

  @override
  Future<AccountResponse> getAccount() =>
      _restClient.get(AccountUrls.me, parser: _account);

  @override
  Future<void> deleteAccount(DeleteAccountRequest request) =>
      _restClient.post<Object?>(AccountUrls.deleteMe, body: request.toJson());

  @override
  Future<void> logout(LogoutRequest request) =>
      _restClient.post<Object?>(AccountUrls.logout, body: request.toJson());
}
