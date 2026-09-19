import 'package:common_base/src/bloc/base_bloc.dart';
import 'package:common_base/src/bloc/base_event.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Короткая запись `context.read<BlocT>().add(event)` для [StatelessWidget].
mixin AddEvent<BlocT extends BaseBloc<EventT, dynamic>, EventT>
    on StatelessWidget {
  void add(BuildContext context, EventT event) =>
      context.read<BlocT>().add(event);
}

/// То же для [State] у [StatefulWidget].
mixin AddEventStateful<
  WidgetT extends StatefulWidget,
  BlocT extends BaseBloc<EventT, dynamic>,
  EventT extends BaseEvent
>
    on State<WidgetT> {
  void add(EventT event) => context.read<BlocT>().add(event);
}

typedef WhenChangedCompanion<T> = bool Function(T previous, T current);
typedef WhenParamsWrapper<T> = List<Object?> Function(T state);
typedef WhenParamWrapper<T> = Object? Function(T state);

/// `buildWhen` / `listenWhen` по набору полей state (поля — equatable).
WhenChangedCompanion<T> whenParamsChanged<T>(WhenParamsWrapper<T> wrapper) =>
    (previous, current) =>
        EquatableArray(wrapper(previous)) != EquatableArray(wrapper(current));

/// `buildWhen` / `listenWhen` по одному полю state.
WhenChangedCompanion<T> whenParamChanged<T>(WhenParamWrapper<T> wrapper) =>
    (previous, current) => wrapper(previous) != wrapper(current);
