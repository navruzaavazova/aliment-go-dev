import 'package:common_base/src/bloc/base_bloc.dart';
import 'package:flutter/widgets.dart';

typedef BlocCreator<T extends BaseBloc<dynamic, dynamic>> = T Function(
  BuildContext context,
);

typedef BlocDisposerBuilder<T extends BaseBloc<dynamic, dynamic>> =
    Widget Function(BuildContext context, T bloc);

/// Создаёт и закрывает блок как `BlocProvider`, но не кладёт его в дерево.
class BlocDisposer<T extends BaseBloc<dynamic, dynamic>>
    extends StatefulWidget {
  const BlocDisposer({required this.create, required this.builder, super.key});

  final BlocCreator<T> create;
  final BlocDisposerBuilder<T> builder;

  @override
  State<BlocDisposer<T>> createState() => _BlocDisposerState<T>();
}

class _BlocDisposerState<T extends BaseBloc<dynamic, dynamic>>
    extends State<BlocDisposer<T>> {
  late final T _bloc;

  @override
  void initState() {
    _bloc = widget.create(context);
    super.initState();
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _bloc);
}
