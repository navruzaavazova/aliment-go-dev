part of 'intake_flow_bloc.dart';

enum IntakeFlowStatus {
  /// Черновик читается, шагов ещё нет.
  opening,

  /// Шаги открыты.
  opened,

  /// Дело удалено с другого устройства — анкета закрывается.
  caseGone,
}

/// Состояние анкеты. Вид по нему ничего не рисует — фон и шаги рисует
/// вложенная навигация; статус нужен блоку, чтобы не повторять диалог
/// и не слать черновик удалённого дела.
class IntakeFlowState extends Equatable {
  const IntakeFlowState({this.status = IntakeFlowStatus.opening});

  final IntakeFlowStatus status;

  IntakeFlowState copyWith({IntakeFlowStatus? status}) =>
      IntakeFlowState(status: status ?? this.status);

  @override
  List<Object?> get props => <Object?>[status];
}
