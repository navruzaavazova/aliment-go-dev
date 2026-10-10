import 'package:equatable/equatable.dart';

/// Субъект РФ: код и название.
///
/// Код — двузначный код региона ФНС: Москва `77`, Севастополь `92`, ДНР `93`,
/// ЛНР `94`, Запорожская область `90`, Херсонская `95`. В `facts` уходит
/// только код (`enforcement.region`), название берётся отсюда.
class RuRegion extends Equatable {
  const RuRegion({required this.code, required this.name});

  final String code;
  final String name;

  @override
  List<Object?> get props => [code, name];
}
