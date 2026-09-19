import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

/// Базовый BLoC проекта. Все блоки наследуются отсюда.
///
/// Ошибка из обработчика события: [AppFailure] пробрасывается как есть,
/// всё остальное заворачивается в [UnhandledFailure] — до глобального
/// обработчика долетает единый тип.
abstract class BaseBloc<E, S> extends Bloc<E, S> {
  BaseBloc(super.initialState);

  /// Подписки, отменяемые при закрытии блока.
  @protected
  final List<StreamSubscription<dynamic>> subscriptions = [];

  /// Стрим-контроллеры, закрываемые при закрытии блока.
  @protected
  final List<StreamController<dynamic>> streamControllers = [];

  // ignore: avoid_public_bloc_methods, инфраструктура: пакетная отправка событий
  void addAll(Iterable<E> events) {
    for (final event in events) {
      add(event);
    }
  }

  @mustCallSuper
  @override
  Future<void> close() {
    // Не ждём: close() контроллера без слушателя не завершится никогда.
    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
    for (final controller in streamControllers) {
      unawaited(controller.close());
    }

    return super.close();
  }

  @override
  void onError(Object error, StackTrace stackTrace) {
    final failure = error is AppFailure
        ? error
        : UnhandledFailure(error, stackTrace);
    // В BlocObserver и наружу уходит один и тот же объект.
    super.onError(failure, stackTrace);

    throw failure;
  }

  /// Эскалация ошибки, которую блок не обрабатывает сам
  /// (`result.fold(onFailure: onFailure, ...)`).
  @mustCallSuper
  // ignore: avoid_public_bloc_methods, инфраструктура: эскалация ошибки из fold
  Never onFailure(AppFailure failure) => throw failure;
}
