import 'package:cases/domain/entities/case_action.dart';
import 'package:equatable/equatable.dart';

/// Пункт шита и активен ли он.
class CaseActionItem extends Equatable {
  const CaseActionItem(this.action, {this.isEnabled = true});

  final CaseAction action;

  /// «Завершить», пока идёт разбор, — неактивен с подписью (Д-108).
  final bool isEnabled;

  @override
  List<Object?> get props => [action, isEnabled];
}
