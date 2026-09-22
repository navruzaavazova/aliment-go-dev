import 'package:equatable/equatable.dart';

/// Дело, в которое ушла анкета: `case_id` и имя, как его собрал сервер
/// (`Case.title`) — всё, что анкете нужно помнить о деле (D50).
class CaseRef extends Equatable {
  const CaseRef({required this.id, required this.title});

  final String id;
  final String title;

  @override
  List<Object?> get props => [id, title];
}
