import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';

extension WidgetListExtension on List<Widget> {
  /// Вставляет [divider] между элементами.
  List<Widget> divider(Widget divider) =>
      expandIndexed((index, item) => [item, if (index != length - 1) divider])
          .toList();
}
