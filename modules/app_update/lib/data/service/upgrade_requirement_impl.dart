import 'dart:async';

import 'package:app_update/data/storage/app_update_storage_key.dart';
import 'package:app_update/domain/services/upgrade_requirement.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';

/// Вердикт из [UpgradeRequiredSignal] плюс память о нём между запусками.
///
/// Пока в этом процессе ответов не было, вердикт — из [LocalStorage]:
/// там лежит версия контракта, на которой поймали `426`. Своя версия
/// с ней не совпала — приложение обновили, блока нет.
///
/// Подписку на сигнал включает composition root ([attach]), снимает
/// сброс DI ([detach]).
class UpgradeRequirementImpl implements UpgradeRequirement {
  UpgradeRequirementImpl({
    required this._signal,
    required this._storage,
    required this._contractVersion,
    required this._logger,
  });

  final UpgradeRequiredSignal _signal;
  final LocalStorage _storage;
  final String _contractVersion;
  final Logger _logger;

  StreamSubscription<bool>? _subscription;

  @override
  bool get isRequired =>
      _signal.isRequired ??
      _storage.getString(AppUpdateStorageKey.upgradeRequiredFor) ==
          _contractVersion;

  @override
  Stream<bool> get changes => _signal.changes;

  void attach() {
    _subscription ??= _signal.changes.listen(_remember);
  }

  Future<void> detach() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  /// Сбой записи блок не отменяет: в этом процессе вердикт уже в сигнале,
  /// а холодный старт узнает его с первым же запросом.
  Future<void> _remember(bool isRequired) async {
    if (isRequired) {
      _logger.warning('Сервер требует обновить приложение: 426');
    }

    try {
      if (isRequired) {
        await _storage.setString(
          AppUpdateStorageKey.upgradeRequiredFor,
          _contractVersion,
        );
      } else {
        await _storage.remove(AppUpdateStorageKey.upgradeRequiredFor);
      }
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Вердикт об обновлении не сохранён',
      );
    }
  }
}
