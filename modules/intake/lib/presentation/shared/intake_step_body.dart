import 'package:common_base/utils.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Тело шага анкеты (SPEC §3): скролл одной колонкой. Шапку с прогрессом
/// и липкую панель рисует оболочка анкеты (`IntakeFlowView`, D55).
///
/// Скролл остаётся и в центре: крупный шрифт на маленьком экране его
/// перерастёт.
class IntakeStepBody extends StatelessWidget {
  const IntakeStepBody({
    required this.children,
    this.isCentered = false,
    super.key,
  });

  final List<Widget> children;

  /// Содержимое по центру свободного места — пустое состояние (S4.5),
  /// а не форма от верха скролла.
  final bool isCentered;

  @override
  Widget build(BuildContext context) {
    final scroll = SingleChildScrollView(
      padding: AlgLayout.scrollPadding.copyWith(bottom: AlgLayout.screenGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children.divider(const SizedBox(height: AlgLayout.screenGap)),
      ),
    );

    return isCentered ? Center(child: scroll) : scroll;
  }
}
