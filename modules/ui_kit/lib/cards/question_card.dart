import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/text_link.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/lists/checklist_row.dart';
import 'package:ui_kit/lists/sheet_option_row.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Как отвечают на вопрос карточки.
enum QuestionCardKind {
  /// Один вариант — радио-строки [SheetOptionRow].
  single,

  /// Несколько вариантов — [ChecklistRow] и подпись «Можно выбрать несколько».
  multi,

  /// Поля для ответа приложение пока не рисует: пояснение и единственный
  /// ответ «Не знаю» (AG-0014, ⏳ Q36).
  unsupported,
}

/// Карточка уточняющего вопроса S7 (design.md §5.2, SPEC AG-0011 §6):
/// «N · вопрос», варианты и «Не знаю» текстовой ссылкой с тач-зоной 48.
///
/// «Не знаю» — законный ответ, а не пропуск. Отмеченное — как у
/// `UnknownAnswerField`: варианты гаснут, но нажимаются (нажатие — новый
/// ответ), под ними приглушённое «Не знаю» и ссылка «Выбрать», которая
/// его снимает.
///
/// Карточка только показывает выбор и сообщает о нажатиях: что считать
/// ответом и во что превращается «Не знаю», решает экран.
class QuestionCard extends StatelessWidget {
  const QuestionCard({
    required this.number,
    required this.question,
    required this.kind,
    required this.options,
    required this.isUnknown,
    required this.onOptionTap,
    required this.onUnknownTap,
    required this.onChooseTap,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 14,
  );

  static const double _gap = 8;
  static const double _titleGap = 4;

  /// Номер вопроса в раунде, с 1.
  final int number;

  /// Формулировка из банка вопросов.
  final String question;

  final QuestionCardKind kind;

  /// Варианты [QuestionCardKind.single] и [QuestionCardKind.multi];
  /// у [QuestionCardKind.unsupported] не рисуются.
  final List<QuestionCardOption> options;

  /// Отмечено «Не знаю».
  final bool isUnknown;

  /// Нажат вариант с этим индексом в [options].
  final ValueChanged<int> onOptionTap;

  /// Нажато «Не знаю».
  final VoidCallback onUnknownTap;

  /// Нажато «Выбрать» — снять «Не знаю».
  final VoidCallback onChooseTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final locale = context.locale;
    final note = switch (kind) {
      QuestionCardKind.single => null,
      QuestionCardKind.multi => locale.kitQuestionMultiHint,
      QuestionCardKind.unsupported => locale.kitQuestionUnsupported,
    };

    return GlassPanel(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              locale.kitQuestionTitle(number, question),
              style: AlgTypography.rowStrong.copyWith(color: colors.onSurface),
            ),
          ),
          if (note != null) ...<Widget>[
            const SizedBox(height: _titleGap),
            Text(
              note,
              style: AlgTypography.caption.copyWith(
                color: colors.onSurfaceMuted,
              ),
            ),
          ],
          for (final (index, option) in _visibleOptions.indexed) ...<Widget>[
            const SizedBox(height: _gap),
            _QuestionOption(
              kind: kind,
              option: option,
              isMuted: isUnknown,
              onTap: () => onOptionTap(index),
            ),
          ],
          const SizedBox(height: _gap),
          _UnknownAnswer(
            isUnknown: isUnknown,
            onUnknownTap: onUnknownTap,
            // Выбирать у неподдерживаемого вопроса нечего — ссылки нет.
            onChooseTap: kind == QuestionCardKind.unsupported
                ? null
                : onChooseTap,
          ),
        ],
      ),
    );
  }

  List<QuestionCardOption> get _visibleOptions =>
      kind == QuestionCardKind.unsupported ? const [] : options;
}

/// Вариант ответа: подпись и отмечен ли он.
class QuestionCardOption {
  const QuestionCardOption({required this.label, required this.isSelected});

  final String label;
  final bool isSelected;
}

/// Вариант: радио-строка или чекбокс — по [kind].
class _QuestionOption extends StatelessWidget {
  const _QuestionOption({
    required this.kind,
    required this.option,
    required this.isMuted,
    required this.onTap,
  });

  final QuestionCardKind kind;
  final QuestionCardOption option;
  final bool isMuted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => switch (kind) {
    QuestionCardKind.multi => ChecklistRow(
      title: option.label,
      checked: option.isSelected,
      isMuted: isMuted,
      onChanged: (_) => onTap(),
    ),
    _ => SheetOptionRow(
      label: option.label,
      selected: option.isSelected,
      isMuted: isMuted,
      onTap: onTap,
    ),
  };
}

/// Строка «Не знаю» в конце карточки: ссылка, а отмеченное — приглушённый
/// текст и ссылка «Выбрать» справа.
class _UnknownAnswer extends StatelessWidget {
  const _UnknownAnswer({
    required this.isUnknown,
    required this.onUnknownTap,
    required this.onChooseTap,
  });

  final bool isUnknown;
  final VoidCallback onUnknownTap;
  final VoidCallback? onChooseTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final locale = context.locale;
    final choose = onChooseTap;

    if (!isUnknown) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextLink(label: locale.kitUnknown, onTap: onUnknownTap),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Semantics(
              selected: true,
              child: Text(
                locale.kitUnknown,
                style: AlgTypography.label.copyWith(
                  color: colors.onSurfaceMuted,
                ),
              ),
            ),
          ),
          if (choose != null)
            TextLink(label: locale.kitUnknownChoose, onTap: choose),
        ],
      ),
    );
  }
}
