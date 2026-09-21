import 'package:flutter/widgets.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Подпись над полем: `hint` приглушённым и отступ 6 до коробки.
///
/// Одна на все поля кита — `AppTextField`, `PickerField`,
/// `UnknownAnswerField`: подписи полей в одной колонке не должны расходиться
/// ни кеглем, ни отступом.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  /// Отступ от подписи до коробки поля.
  static const double gap = 6;

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: gap),
    child: Text(
      text,
      style: AlgTypography.hint.copyWith(color: context.alg.onSurfaceMuted),
    ),
  );
}
