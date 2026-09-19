import 'package:auth/data/dto/token_pair_response.dart';
import 'package:tokens/tokens.dart';

extension TokenPairMapper on TokenPairResponse {
  AuthToken toEntity() =>
      AuthToken(accessToken: accessToken, refreshToken: refreshToken);
}
