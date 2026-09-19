import 'package:equatable/equatable.dart';

/// Базовое событие BLoC — [Equatable] для сравнения в тестах.
class BaseEvent extends Equatable {
  const BaseEvent();

  @override
  List<Object?> get props => [];
}
