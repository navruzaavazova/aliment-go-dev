import 'dart:async';

import 'package:common_base/src/di/base_di_module.dart';
import 'package:flutter/widgets.dart';

/// Держит скоуп [module] на время жизни виджета:
/// `pushScope` в `initState`, `popScope` в `dispose`.
///
/// [builder] вызывается уже после инициализации модуля — внутри можно
/// безопасно брать зависимости через `module.get<T>()`.
/// [onModuleInitialized] срабатывает один раз, сразу после `pushScope`.
class DiScopeWidget<T extends BaseDiModule> extends StatefulWidget {
  const DiScopeWidget({
    required this.module,
    this.child,
    this.builder,
    this.onModuleInitialized,
    super.key,
  }) : assert(
         (child == null) != (builder == null),
         'Provide exactly one of child or builder',
       );

  final T module;
  final Widget? child;
  final Widget Function(BuildContext context, T module)? builder;
  final void Function(BuildContext context)? onModuleInitialized;

  @override
  State<DiScopeWidget<T>> createState() => _DiScopeWidgetState<T>();
}

class _DiScopeWidgetState<T extends BaseDiModule>
    extends State<DiScopeWidget<T>> {
  @override
  void initState() {
    widget.module.pushScope();
    widget.onModuleInitialized?.call(context);
    super.initState();
  }

  @override
  void dispose() {
    unawaited(widget.module.popScope());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.child;
    if (child != null) return child;

    final builder = widget.builder;
    if (builder != null) return builder(context, widget.module);

    // Недостижимо: конструктор требует ровно одно из child/builder.
    throw StateError('DiScopeWidget: provide exactly one of child or builder');
  }
}
