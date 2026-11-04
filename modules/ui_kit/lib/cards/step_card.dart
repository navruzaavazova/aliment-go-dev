import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/text_link.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Карточка шага плана (design.md §5.2, S8): номер в круге 28, заголовок
/// `rowStrong`, подпись `caption`, под ней — бейдж срока и строки документов
/// под волосяной линией.
///
/// Шаг всегда раскрыт: сворачивания тела в макете нет (AG-0015). Шаг-ветка
/// (AG-0034, D73) — с плашкой условия [condition] над содержимым и текстовой
/// кнопкой [actionLabel] внизу («Пришёл ответ»). Номер нейтральный
/// ([isMuted]) — приглушённый шаг.
///
/// Шаг спецблока (AG-0037, D74) — с меткой блока [blockLabel] капсом
/// над заголовком и переходом [goToLabel] «Перейти к блоку «…»» на всю
/// ширину под содержимым (макет AG-0035, П3, П4).
///
/// Содержимое шага спецблока (AG-0038, D74, П5–П7) — под документами по
/// порядку: выбор пути [choice] («или», `StepAlternatives`), сайты [links]
/// (`SiteButton`), плашки [notes] (`StepNote`: юрист, госпошлина) и чек-лист
/// [checklist] (`StepChecklist`). Срок взыскателя в [badge] — `SubmitBadge`.
class StepCard extends StatelessWidget {
  const StepCard({
    required this.number,
    required this.title,
    this.caption,
    this.badge,
    this.documents = const <Widget>[],
    this.condition,
    this.choice,
    this.links = const <Widget>[],
    this.notes = const <Widget>[],
    this.checklist,
    this.blockLabel,
    this.goToLabel,
    this.onGoTo,
    this.actionLabel,
    this.onAction,
    this.isMuted = false,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(14, 12, 14, 14);
  static const double _numberSize = 28;
  static const double _numberGap = 12;
  static const double _captionGap = 3;
  static const EdgeInsets _badgePadding = EdgeInsets.only(top: 11, bottom: 2);
  static const double _documentsGap = 12;
  static const EdgeInsets _conditionPadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 8,
  );
  static const double _conditionIconGap = 6;
  static const double _conditionIconSize = 18;
  static const double _conditionGap = 12;
  static const double _actionGap = 8;
  static const double _blockLabelGap = 6;
  static const double _goToGap = 12;
  static const double _detailsGap = 12;
  static const double _linksSpacing = 8;

  final int number;
  final String title;

  /// Тело шага: что и как делать.
  final String? caption;

  /// Срок под текстом — `WaitBadge` «Ответ до …» или `SubmitBadge`
  /// «Подать до …».
  final Widget? badge;

  /// Строки документов шага — `DocRow`; линии между ними рисует карточка.
  final List<Widget> documents;

  /// Условие ветки — «Если пришла отписка или срок истёк»: плашка над
  /// номером и заголовком. Текст — как есть, без своего «Если».
  final String? condition;

  /// Выбор пути «или» — `StepAlternatives`.
  final Widget? choice;

  /// «Открыть сайт» — `SiteButton`, в строку с переносом.
  final List<Widget> links;

  /// Плашки внутри шага — `StepNote`, друг под другом.
  final List<Widget> notes;

  /// Чек-лист только для чтения — `StepChecklist`.
  final Widget? checklist;

  /// Название спецблока шага — метка капсом над заголовком; у базовых
  /// шагов `null`.
  final String? blockLabel;

  /// Переход в другой блок — «Перейти к блоку «157 УК»»; без [onGoTo]
  /// не рисуется.
  final String? goToLabel;
  final VoidCallback? onGoTo;

  /// Текстовая кнопка внизу карточки; без [onAction] не рисуется.
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Номер на нейтральной заливке вместо тинта акцента.
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final body = caption;
    final dateBadge = badge;
    final branch = condition;
    final action = actionLabel;
    final onActionTap = onAction;
    final block = blockLabel;
    final goTo = goToLabel;
    final onGoToTap = onGoTo;
    final choiceWidget = choice;
    final checklistWidget = checklist;

    return GlassPanel(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (branch != null) ...<Widget>[
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.neutralTintFill,
                borderRadius: BorderRadius.circular(AlgShapes.radiusField),
              ),
              child: Padding(
                padding: _conditionPadding,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ExcludeSemantics(
                      child: Icon(
                        AlgIcons.subdirectoryArrowRight,
                        size: _conditionIconSize,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: _conditionIconGap),
                    Expanded(
                      child: Text(
                        branch,
                        style: AlgTypography.label.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: _conditionGap),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isMuted
                        ? colors.neutralTintFill
                        : colors.tintOf(colors.primary),
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: _numberSize,
                    child: Center(
                      child: Text(
                        '$number',
                        style: AlgTypography.avatarInitialsSm.copyWith(
                          color: isMuted
                              ? colors.onSurfaceVariant
                              : colors.accentText,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: _numberGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (block != null) ...<Widget>[
                      _BlockLabel(block),
                      const SizedBox(height: _blockLabelGap),
                    ],
                    Text(
                      title,
                      style: AlgTypography.rowStrong.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    if (body != null) ...<Widget>[
                      const SizedBox(height: _captionGap),
                      Text(
                        body,
                        style: AlgTypography.caption.copyWith(
                          color: colors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (dateBadge != null)
            Padding(padding: _badgePadding, child: dateBadge),
          if (documents.isNotEmpty) ...<Widget>[
            const SizedBox(height: _documentsGap),
            _Hairline(color: colors.outlineVariant),
            for (var index = 0; index < documents.length; index++) ...<Widget>[
              if (index > 0) _Hairline(color: colors.outlineVariant),
              documents[index],
            ],
          ],
          if (choiceWidget != null) ...<Widget>[
            const SizedBox(height: _detailsGap),
            choiceWidget,
          ],
          if (links.isNotEmpty) ...<Widget>[
            const SizedBox(height: _detailsGap),
            Wrap(
              spacing: _linksSpacing,
              runSpacing: _linksSpacing,
              children: links,
            ),
          ],
          for (final note in notes) ...<Widget>[
            const SizedBox(height: _detailsGap),
            note,
          ],
          if (checklistWidget != null) ...<Widget>[
            const SizedBox(height: _detailsGap),
            checklistWidget,
          ],
          if (goTo != null && onGoToTap != null) ...<Widget>[
            const SizedBox(height: _goToGap),
            _GoToBlock(label: goTo, onTap: onGoToTap),
          ],
          if (action != null && onActionTap != null) ...<Widget>[
            const SizedBox(height: _actionGap),
            TextLink(
              label: action,
              onTap: onActionTap,
              textAlign: TextAlign.start,
            ),
          ],
        ],
      ),
    );
  }
}

/// Метка блока: капс на нейтральной подложке, не пилюля — не спорит
/// со статусами (П3). Скринридер читает исходную подпись.
class _BlockLabel extends StatelessWidget {
  const _BlockLabel(this.label);

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 7,
    vertical: 3,
  );
  static const double _radius = 5;

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.containerHigh,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: Padding(
          padding: _padding,
          child: Text(
            label.toUpperCase(),
            style: AlgTypography.caps.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

/// Переход в блок: тинт primary на всю ширину, стрелка, подпись и шеврон
/// (П4). Высота не меньше [AlgShapes.minTouch].
class _GoToBlock extends StatelessWidget {
  const _GoToBlock({required this.label, required this.onTap});

  static const EdgeInsets _padding = EdgeInsets.only(left: 14, right: 12);
  static const double _gap = 8;
  static const double _arrowSize = 18;
  static const double _chevronSize = 20;
  static const double _radius = 14;

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.tintOf(colors.primary),
            borderRadius: BorderRadius.circular(_radius),
            border: Border.all(color: colors.borderOf(colors.primary)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
            child: Padding(
              padding: _padding,
              child: Row(
                children: <Widget>[
                  Icon(
                    AlgIcons.arrowForward,
                    size: _arrowSize,
                    color: colors.accentText,
                  ),
                  const SizedBox(width: _gap),
                  Expanded(
                    child: Text(
                      label,
                      style: AlgTypography.chip.copyWith(
                        color: colors.accentText,
                      ),
                    ),
                  ),
                  const SizedBox(width: _gap),
                  Icon(
                    AlgIcons.chevronRight,
                    size: _chevronSize,
                    color: colors.accentText,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Hairline extends StatelessWidget {
  const _Hairline({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: color,
    child: const SizedBox(height: 1, width: double.infinity),
  );
}
