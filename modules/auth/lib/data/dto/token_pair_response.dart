import 'package:json_annotation/json_annotation.dart';

part 'token_pair_response.g.dart';

/// Ответ `login` и `email/verify`: пара JWT — та же схема `TokenPair`,
/// что у refresh. Свой DTO, а не импорт из `tokens`: модули не делят
/// data-модели, только доменный `AuthToken`.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class TokenPairResponse {
  const TokenPairResponse({
    required this.accessToken,
    required this.refreshToken,
  });

  factory TokenPairResponse.fromJson(Map<String, dynamic> json) =>
      _$TokenPairResponseFromJson(json);

  final String accessToken;
  final String refreshToken;
}
