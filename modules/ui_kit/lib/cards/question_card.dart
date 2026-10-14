import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/buttons/text_link.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/inputs/code_point_length_formatter.dart';
import 'package:ui_kit/inputs/value_text_field.dart';
import 'package:ui_kit/lists/checklist_row.dart';
import 'package:ui_kit/lists/sheet_option_row.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Как отвечают на вопрос карточки.
enum QuestionCardKind {
  /// Один вариант — радио-строки [SheetOptionRow].
  single,

  /// Несколько вариантов — [ChecklistRow] и подпись «Можно выбрать несколько».
  multi,

  /// Несколько текстовых полей — работодатель: название и адрес (D66).
  fields,

  /// Поля для ответа приложение пока не рисует: пояснение и единственный
  /// ответ «Не знаю» (AG-0014, ⏳ Q36).
  unsupported,
}

/// Как выглядит «Не знаю» внизу карточки.
enum QuestionCardUnknown {
  /// Ссылка; отмеченное — приглушённый текст и «Выбрать» (D53). Варианты
  /// гаснут, но нажимаются: нажатие — новый ответ.
  link,

  /// Переключатель с галкой: повторное нажатие снимает. Пока отмечено,
  /// варианты и поля выключены (макет AG-0027: поля, «Ничего из этого»).
  toggle,

  /// Ссылки нет: «Не знаю» — один из вариантов (раскрытие, макет AG-0027).
  none,
}

/// Карточка уточняющего вопроса S7 (design.md §5.2, SPEC AG-0011 §6,
/// макет AG-0027): «N · вопрос», тело по [kind] и «Не знаю» по [unknown].
///
/// «Не знаю» — законный ответ, а не пропуск.
///
/// Тело — варианты ([options]) или поля ([fields]). Под вариантом
/// [followUpIndex] встаёт [followUp] — раскрытие под «Да». Исключающие
/// варианты (`QuestionCardOption.isExclusive`, «Ничего из этого») стоят
/// в конце, за разделителем.
///
/// Ошибка — после «Продолжить»: [isError] красит границу карточки,
/// [errorText] — строка под вариантами.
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
    this.onChooseTap,
    this.unknown = QuestionCardUnknown.link,
    this.fields = const [],
    this.onFieldChanged,
    this.followUp,
    this.followUpIndex,
    this.isError = false,
    this.errorText,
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
  /// у остальных видов не рисуются.
  final List<QuestionCardOption> options;

  /// Отмечено «Не знаю».
  final bool isUnknown;

  /// Нажат вариант с этим индексом в [options].
  final ValueChanged<int> onOptionTap;

  /// Нажато «Не знаю».
  final VoidCallback onUnknownTap;

  /// Нажато «Выбрать» — снять «Не знаю» ([QuestionCardUnknown.link]).
  final VoidCallback? onChooseTap;

  final QuestionCardUnknown unknown;

  /// Поля [QuestionCardKind.fields].
  final List<QuestionCardField> fields;

  /// Изменено поле с этим индексом в [fields]. `null` — поля только
  /// показывают значение: ответы уходят.
  final void Function(int index, String text)? onFieldChanged;

  /// Раскрытие под вариантом [followUpIndex] — `QuestionYearPeriodField`.
  final Widget? followUp;

  /// Индекс варианта в [options], под которым стоит [followUp].
  final int? followUpIndex;

  /// Граница карточки — error.
  final bool isError;

  /// Строка ошибки под вариантами и полями.
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final locale = context.locale;
    final note = switch (kind) {
      QuestionCardKind.multi => locale.kitQuestionMultiHint,
      QuestionCardKind.unsupported => locale.kitQuestionUnsupported,
      QuestionCardKind.single || QuestionCardKind.fields => null,
    };
    // Переключатель «Не знаю» выключает ввод, ссылка — только приглушает.
    final isLocked = isUnknown && unknown == QuestionCardUnknown.toggle;
    final error = errorText;

    return GlassPanel(
      padding: _padding,
      borderColor: isError ? colors.error : null,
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
          switch (kind) {
            QuestionCardKind.single || QuestionCardKind.multi => _OptionsBody(
              kind: kind,
              options: options,
              isMuted: isUnknown,
              isLocked: isLocked,
              onOptionTap: onOptionTap,
              followUp: followUp,
              followUpIndex: followUpIndex,
            ),
            QuestionCardKind.fields => _FieldsBody(
              fields: fields,
              isLocked: isLocked,
              onFieldChanged: onFieldChanged,
            ),
            QuestionCardKind.unsupported => const SizedBox.shrink(),
          },
          if (error != null) ...<Widget>[
            const SizedBox(height: _gap),
            QuestionErrorText(error),
          ],
          if (unknown != QuestionCardUnknown.none) ...<Widget>[
            const SizedBox(height: _gap),
            _UnknownAnswer(
              isUnknown: isUnknown,
              isToggle: unknown == QuestionCardUnknown.toggle,
              onUnknownTap: onUnknownTap,
              // Выбирать у неподдерживаемого вопроса нечего — ссылки нет.
              onChooseTap: kind == QuestionCardKind.unsupported
                  ? null
                  : onChooseTap,
            ),
          ],
        ],
      ),
    );
  }
}

/// Вариант ответа: подпись и отмечен ли он.
class QuestionCardOption {
  const QuestionCardOption({
    required this.label,
    required this.isSelected,
    this.isExclusive = false,
  });

  final String label;
  final bool isSelected;

  /// «Ничего из этого»: стоит в конце, за разделителем.
  final bool isExclusive;
}

/// Поле карточки [QuestionCardKind.fields]: подпись из банка и значение
/// как введено.
class QuestionCardField {
  const QuestionCardField({
    required this.label,
    required this.value,
    this.hint,
    this.maxLength,
    this.errorText,
  });

  final String label;
  final String value;
  final String? hint;

  /// Предел в кодовых точках: ввод режется [CodePointLengthFormatter].
  final int? maxLength;

  final String? errorText;
}

/// Строка ошибки карточки вопроса: иконка и текст цветом `error`.
/// Под вариантами карточки и под полями периода (макет AG-0027).
class QuestionErrorText extends StatelessWidget {
  const QuestionErrorText(this.text, {super.key});

  static const double _iconSize = 16;
  static const double _iconGap = 6;

  final String text;

  @override
  Widget build(BuildContext context) {
    final color = context.alg.error;

    return Semantics(
      liveRegion: true,
      child: Row(
        children: <Widget>[
          ExcludeSemantics(
            child: Icon(AlgIcons.error, size: _iconSize, color: color),
          ),
          const SizedBox(width: _iconGap),
          Expanded(
            child: Text(
              text,
              style: AlgTypography.caption.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Варианты `single` и `multi`: раскрытие под своим вариантом,
/// исключающие — в конце за разделителем.
class _OptionsBody extends StatelessWidget {
  const _OptionsBody({
    required this.kind,
    required this.options,
    required this.isMuted,
    required this.isLocked,
    required this.onOptionTap,
    required this.followUp,
    required this.followUpIndex,
  });

  static const double _gap = 8;
  static const double _dividerGap = 2;

  final QuestionCardKind kind;
  final List<QuestionCardOption> options;
  final bool isMuted;
  final bool isLocked;
  final ValueChanged<int> onOptionTap;
  final Widget? followUp;
  final int? followUpIndex;

  @override
  Widget build(BuildContext context) {
    final regular = [
      for (final (index, option) in options.indexed)
        if (!option.isExclusive) (index, option),
    ];
    final exclusive = [
      for (final (index, option) in options.indexed)
        if (option.isExclusive) (index, option),
    ];
    final followUp = this.followUp;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (index, option) in regular) ...<Widget>[
          const SizedBox(height: _gap),
          _QuestionOption(
            kind: kind,
            option: option,
            isMuted: isMuted,
            onTap: isLocked ? null : () => onOptionTap(index),
          ),
          if (followUp != null && index == followUpIndex) ...<Widget>[
            const SizedBox(height: _gap),
            followUp,
          ],
        ],
        if (exclusive.isNotEmpty) ...<Widget>[
          const SizedBox(height: _gap + _dividerGap),
          Divider(height: 1, thickness: 1, color: context.alg.outlineVariant),
          const SizedBox(height: _dividerGap),
          for (final (index, option) in exclusive) ...<Widget>[
            const SizedBox(height: _gap),
            _QuestionOption(
              kind: kind,
              option: option,
              isMuted: isMuted,
              onTap: isLocked ? null : () => onOptionTap(index),
            ),
          ],
        ],
      ],
    );
  }
}

/// Вариант: радио-строка или чекбокс — по [kind]. [onTap] `null` —
/// выключен: отмечено «Не знаю» переключателем.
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
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tap = onTap;

    return switch (kind) {
      QuestionCardKind.multi => ChecklistRow(
        title: option.label,
        checked: option.isSelected,
        isMuted: isMuted,
        onChanged: tap == null ? null : (_) => tap(),
      ),
      _ => SheetOptionRow(
        label: option.label,
        selected: option.isSelected,
        isMuted: isMuted,
        onTap: tap,
      ),
    };
  }
}

/// Поля [QuestionCardKind.fields]: при «Не знаю» выключены — экран их
/// очищает.
class _FieldsBody extends StatelessWidget {
  const _FieldsBody({
    required this.fields,
    required this.isLocked,
    required this.onFieldChanged,
  });

  static const double _gap = 12;

  final List<QuestionCardField> fields;
  final bool isLocked;
  final void Function(int index, String text)? onFieldChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = onFieldChanged;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (index, field) in fields.indexed) ...<Widget>[
          const SizedBox(height: _gap),
          ValueTextField(
            value: field.value,
            label: field.label,
            hint: field.hint,
            errorText: field.errorText,
            state: switch ((isLocked, field.errorText)) {
              (true, _) => FieldState.disabled,
              (false, null) => FieldState.normal,
              (false, _) => FieldState.error,
            },
            textInputAction: index == fields.length - 1
                ? TextInputAction.done
                : TextInputAction.next,
            inputFormatters: <TextInputFormatter>[
              if (field.maxLength case final max?)
                CodePointLengthFormatter(max),
            ],
            onChanged: onChanged == null || isLocked
                ? null
                : (text) => onChanged(index, text),
          ),
        ],
      ],
    );
  }
}

/// Строка «Не знаю» в конце карточки.
///
/// Ссылка: отмеченное — приглушённый текст и ссылка «Выбрать» справа.
/// Переключатель: отмеченное — ссылка с галкой, повторное нажатие снимает.
class _UnknownAnswer extends StatelessWidget {
  const _UnknownAnswer({
    required this.isUnknown,
    required this.isToggle,
    required this.onUnknownTap,
    required this.onChooseTap,
  });

  final bool isUnknown;
  final bool isToggle;
  final VoidCallback onUnknownTap;
  final VoidCallback? onChooseTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final locale = context.locale;
    final choose = onChooseTap;

    if (!isUnknown || isToggle) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          toggled: isToggle ? isUnknown : null,
          child: TextLink(
            label: locale.kitUnknown,
            icon: isUnknown ? AlgIcons.check : null,
            onTap: onUnknownTap,
          ),
        ),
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
