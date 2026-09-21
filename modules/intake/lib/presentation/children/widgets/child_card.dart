import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Карточка ребёнка на S4.2 (SPEC §3): стекло, пилюля «РЕБЁНОК N», корзина
/// справа, ФИО, дата рождения и строка возраста под полями.
///
/// Пилюля — тон `needsUser`: единственный тон с primary-тинтом, как
/// `pill-primary` в макете. Корзина — `IconAction`: иконка без кружка,
/// тач-зона 48.
class ChildCard extends StatelessWidget {
  const ChildCard({
    required this.number,
    required this.onRemove,
    required this.nameField,
    required this.birthDateField,
    this.age,
    super.key,
  });

  /// Поля карточки из макета: 14 · 15.
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 14,
  );
  static const double _gap = 12;

  /// Номер по порядку ввода, с единицы.
  final int number;

  final VoidCallback onRemove;
  final Widget nameField;
  final Widget birthDateField;

  /// Строка возраста; `null` — дату ещё не ввели.
  final String? age;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final ageText = age;

    return GlassPanel(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              StatusPill(
                label: locale.intakeChildNumber(number),
                tone: AlgStatusTone.needsUser,
              ),
              IconAction(
                icon: AlgIcons.delete,
                onTap: onRemove,
                semanticLabel: locale.intakeA11yRemoveChild(number),
              ),
            ],
          ),
          const SizedBox(height: _gap),
          nameField,
          const SizedBox(height: _gap),
          birthDateField,
          if (ageText != null) ...<Widget>[
            const SizedBox(height: _gap),
            _AgeRow(ageText),
          ],
        ],
      ),
    );
  }
}

/// «8 лет · несовершеннолетний» с галкой, как в макете.
class _AgeRow extends StatelessWidget {
  const _AgeRow(this.text);

  static const double _gap = 8;

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Row(
      children: <Widget>[
        Icon(AlgIcons.check, size: AlgShapes.iconXs, color: colors.success),
        const SizedBox(width: _gap),
        Expanded(
          child: Text(
            text,
            style: AlgTypography.caption.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
