import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/now_item.dart';
import 'package:equatable/equatable.dart';

/// Всё, что рисует S2: карточки дел, «Сейчас» и гость ли человек.
class CasesOverview extends Equatable {
  const CasesOverview({
    required this.cases,
    required this.now,
    required this.isGuest,
  });

  /// В порядке сервера (новые сверху); анкета без дела — первой.
  final List<CaseListItem> cases;
  final NowSelection now;
  final bool isGuest;

  bool get isEmpty => cases.isEmpty;

  @override
  List<Object?> get props => [cases, now, isGuest];
}
