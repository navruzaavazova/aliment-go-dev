import 'package:flutter/widgets.dart';

/// Выходы с S9.
abstract interface class DocumentRouter {
  /// Назад на S8. [changed] — факты сохранены или документ собран: S8
  /// перечитывает план без скелета (D61).
  void back(BuildContext context, {required bool changed});
}
