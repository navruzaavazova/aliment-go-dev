import 'package:equatable/equatable.dart';

/// Обёртка для сравнения списков по содержимому (buildWhen / listenWhen).
class EquatableArray extends Equatable {
  const EquatableArray(this.elements);

  const EquatableArray.empty() : elements = const [];

  final List<Object?> elements;

  @override
  List<Object?> get props => elements;
}
