import 'dart:async';

import 'package:case_data/domain/entities/prepared_documents_action.dart';
import 'package:case_data/domain/repository_interfaces/case_history_repository.dart';
import 'package:core_contracts/core_contracts.dart';

/// Сообщает бэкенду, что документы отданы пользователю — событие S10
/// «Подготовлен документ «…»» (AG-0046, D80, К-5).
///
/// Fire-and-forget: [report] не ждёт ответа и ничего не бросает —
/// скачивание и «Поделиться» не задерживаются. Сбой (сеть, `4xx`, `5xx`)
/// событие теряет: без тоста и без повторов. В лог — только `template_id`
/// и тип сбоя.
///
/// День склейки — `local_date` устройства: S10 группирует ленту по местному
/// дню, день сервера с ним расходится.
class PreparedDocumentsReporter {
  const PreparedDocumentsReporter({
    required this._repository,
    required this._clock,
    required this._logger,
  });

  final CaseHistoryRepository _repository;
  final AppClock _clock;
  final Logger _logger;

  /// [templateIds] пусто — вызова нет («Скачать все», где в архив
  /// не попал ни один документ).
  void report({
    required String caseId,
    required List<String> templateIds,
    required PreparedDocumentsAction action,
  }) {
    if (templateIds.isEmpty) return;

    unawaited(_send(caseId, List.unmodifiable(templateIds), action));
  }

  Future<void> _send(
    String caseId,
    List<String> templateIds,
    PreparedDocumentsAction action,
  ) async {
    try {
      await _repository.markDocumentsPrepared(
        caseId: caseId,
        templateIds: templateIds,
        action: action,
        localDate: _clock.today(),
      );
    } on Object catch (error) {
      _logger.info(
        'Подготовка ${templateIds.join(', ')} не записана — '
        '${error.runtimeType}',
      );
    }
  }
}
