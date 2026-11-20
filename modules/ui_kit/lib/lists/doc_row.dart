import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/badges/alg_status_tone.dart';
import 'package:ui_kit/badges/status_pill.dart';
import 'package:ui_kit/buttons/icon_action.dart';
import 'package:ui_kit/feedback/spinner.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Строка документа: иконка 18 и название `row`, высота 40 (design.md §5.2).
///
/// - [DocRow.new] — иконка и название: «что понадобится» (`RequirementsCard`),
///   документ без шаблона на S8 (D21), документ формы подачи — с подписью
///   [caption] «Из плана · шаг N» (AG-0022); подпись [caption] есть у всех
///   вариантов — пояснение к ходатайству на S8 (AG-0047);
/// - [DocRow.ready] — документ готов: `check_circle` `success`, справа
///   действие `download`; пока документ скачивается ([isDownloading]) —
///   спиннер размером с иконку (AG-0017, ⏳ макета нет);
/// - [DocRow.missing] — не хватает данных: `edit_note` `accentText`, справа
///   пилюля статуса;
/// - [DocRow.submitted] — документ подан (AG-0022): иконка как у готового,
///   справа пилюля `done` с `check_circle` — «ПОДАНО» вместо скачивания.
///
/// Справа — действие **или** статус, никогда оба. С [onTap] строка нажимается
/// целиком и растёт до тач-зоны 48. Название переносится и не обрезается
/// (SPEC AG-0015 §3.1: «до трёх строк» — ожидание дизайна, а не лимит).
class DocRow extends StatelessWidget {
  const DocRow({
    required this.icon,
    required this.title,
    this.iconColor,
    this.trailing,
    this.caption,
    this.onTap,
    super.key,
  }) : _variant = _DocRowVariant.plain,
       onDownload = null,
       isDownloading = false,
       statusLabel = null;

  /// Документ готов: тап по строке — [onTap], по иконке справа — [onDownload].
  /// `onDownload: null` — иконка неактивна: идёт другое скачивание.
  const DocRow.ready({
    required this.title,
    required this.onDownload,
    this.isDownloading = false,
    this.caption,
    this.onTap,
    super.key,
  }) : _variant = _DocRowVariant.ready,
       icon = AlgIcons.checkCircle,
       iconColor = null,
       trailing = null,
       statusLabel = null;

  /// Не хватает данных: справа пилюля [statusLabel] — «Нужны данные».
  const DocRow.missing({
    required this.title,
    required String this.statusLabel,
    this.caption,
    this.onTap,
    super.key,
  }) : _variant = _DocRowVariant.missing,
       icon = AlgIcons.editNote,
       iconColor = null,
       trailing = null,
       onDownload = null,
       isDownloading = false;

  /// Документ подан: справа пилюля [statusLabel] — «Подано». Скачать —
  /// с экрана документа по [onTap].
  const DocRow.submitted({
    required this.title,
    required String this.statusLabel,
    this.caption,
    this.onTap,
    super.key,
  }) : _variant = _DocRowVariant.submitted,
       icon = AlgIcons.checkCircle,
       iconColor = null,
       trailing = null,
       onDownload = null,
       isDownloading = false;

  static const double _minHeight = 40;
  static const double _gap = 10;

  final _DocRowVariant _variant;

  final IconData icon;
  final String title;

  /// Цвет иконки. `null` — по варианту; у [DocRow.new] — `accentText`,
  /// как у списка «понадобится».
  final Color? iconColor;

  /// Что стоит справа от названия — только у [DocRow.new].
  final Widget? trailing;

  /// Подпись под названием `caption` `onSurfaceMuted` — «Из плана · шаг N»
  /// (AG-0022), пояснение к ходатайству о восстановлении срока при любом
  /// статусе строки (SPEC AG-0047 §6).
  final String? caption;

  /// Тап по строке целиком: переход к документу.
  final VoidCallback? onTap;

  /// Скачать документ, минуя экран документа, — у [DocRow.ready].
  final VoidCallback? onDownload;

  /// Документ скачивается — спиннер вместо `download`, нажать нечего.
  final bool isDownloading;

  /// Подпись пилюли в sentence case — у [DocRow.missing] и [DocRow.submitted].
  final String? statusLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final end = _trailing(context);
    final action = onTap;

    final row = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: action == null ? _minHeight : AlgShapes.minTouch,
      ),
      child: Row(
        children: <Widget>[
          Icon(
            icon,
            size: AlgShapes.iconXs,
            fill: _isDone ? 1 : 0,
            color: iconColor ?? _iconColor(colors),
          ),
          const SizedBox(width: _gap),
          Expanded(
            child: _DocTitle(title: title, caption: caption),
          ),
          if (end != null) ...<Widget>[const SizedBox(width: _gap), end],
        ],
      ),
    );

    if (action == null) return row;

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: action,
        behavior: HitTestBehavior.opaque,
        child: row,
      ),
    );
  }

  bool get _isDone =>
      _variant == _DocRowVariant.ready || _variant == _DocRowVariant.submitted;

  Color _iconColor(AlgColors colors) => switch (_variant) {
    _DocRowVariant.ready || _DocRowVariant.submitted => colors.success,
    _DocRowVariant.plain || _DocRowVariant.missing => colors.accentText,
  };

  Widget? _trailing(BuildContext context) => switch (_variant) {
    _DocRowVariant.plain => trailing,
    _DocRowVariant.ready when isDownloading => Semantics(
      label: context.locale.kitDocDownloading(title),
      excludeSemantics: true,
      // Та же тап-зона, что у иконки: строка не прыгает при смене.
      child: SizedBox.square(
        dimension: AlgShapes.minTouch,
        child: Center(
          child: Spinner(
            color: context.alg.onSurfaceMuted,
            size: AlgShapes.iconSm,
          ),
        ),
      ),
    ),
    _DocRowVariant.ready => IconAction(
      icon: AlgIcons.download,
      onTap: onDownload,
      semanticLabel: context.locale.kitDocDownload(title),
    ),
    _DocRowVariant.missing => StatusPill(
      label: statusLabel ?? '',
      tone: AlgStatusTone.needsUser,
    ),
    _DocRowVariant.submitted => StatusPill(
      label: statusLabel ?? '',
      tone: AlgStatusTone.done,
      icon: AlgIcons.checkCircle,
    ),
  };
}

/// Название и подпись под ним, если она есть.
class _DocTitle extends StatelessWidget {
  const _DocTitle({required this.title, required this.caption});

  static const double _gap = 3;

  final String title;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final name = Text(
      title,
      style: AlgTypography.row.copyWith(color: colors.onSurface),
    );
    final subtitle = caption;
    if (subtitle == null) return name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        name,
        const SizedBox(height: _gap),
        Text(
          subtitle,
          style: AlgTypography.caption.copyWith(color: colors.onSurfaceMuted),
        ),
      ],
    );
  }
}

enum _DocRowVariant { plain, ready, missing, submitted }
