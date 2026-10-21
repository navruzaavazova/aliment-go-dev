import 'package:cases/domain/entities/now_item.dart';
import 'package:cases/presentation/cases/cases_sheet_choice.dart';
import 'package:cases/presentation/cases/now_texts.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Шит «Требуют действия · N» (`start-2c`, D68): все дела с поводом по
/// приоритету, первое — то, что в «Сейчас». У карточки — короткая подпись
/// и кнопка действия; у первой кнопка основная, у остальных — `secondary`.
class CasesSheet extends StatelessWidget {
  const CasesSheet({required this.items, super.key});

  final List<NowItem> items;

  static Future<CasesSheetChoice?> show(
    BuildContext context,
    List<NowItem> items,
  ) => SheetFrame.show<CasesSheetChoice>(
    context,
    builder: (_) => CasesSheet(items: items),
  );

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return SheetFrame(
      title: locale.casesSheetTitle(items.length),
      closeSemanticsLabel: locale.kitA11yClose,
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final (index, item) in items.indexed) ...<Widget>[
            if (index > 0) const SizedBox(height: AlgLayout.screenGap),
            _SheetCard(item: item, isFirst: index == 0),
          ],
        ],
      ),
    );
  }
}

class _SheetCard extends StatelessWidget {
  const _SheetCard({required this.item, required this.isFirst});

  final NowItem item;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final texts = NowTexts.of(context, item);
    final navigator = Navigator.of(context);

    return CaseCard(
      title: item.caseTitle ?? context.locale.casesDraftTitle,
      subtitle: texts.short,
      isCompact: true,
      isSubtitleError: texts.isUrgent,
      hasErrorBorder: texts.isUrgent,
      action: AppButton(
        label: texts.action,
        onTap: () => navigator.pop(CasesSheetAction(item)),
        variant: isFirst ? ButtonVariant.primary : ButtonVariant.secondary,
        size: ButtonSize.md50,
      ),
      onTap: () => navigator.pop(CasesSheetCase(item)),
    );
  }
}
