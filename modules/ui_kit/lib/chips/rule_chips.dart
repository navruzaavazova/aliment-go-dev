import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/badges/alg_status_tone.dart';
import 'package:ui_kit/badges/status_pill.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Требования к вводу пилюлями 24 — правила пароля на S1.2 (design.md §5.2).
///
/// Видны с самого начала, до ввода. Обязательное: не выполнено — нейтральное
/// `inProgress`, выполнено — `done` с галкой. Необязательное всегда нейтральное,
/// выполнение отмечает только галка. Красного нет, и тона `deadEnd` в API нет
/// вовсе: невыполненное требование — подсказка, а не ошибка.
class RuleChips extends StatelessWidget {
  const RuleChips({required this.rules, super.key});

  static const double _gap = 6;

  final List<RuleChipItem> rules;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return Wrap(
      spacing: _gap,
      runSpacing: _gap,
      children: <Widget>[
        for (final rule in rules)
          // Галку скринридер не видит — состояние проговаривается словами.
          Semantics(
            label:
                '${rule.label}, '
                '${rule.isMet ? locale.kitA11yRuleMet : locale.kitA11yRuleNotMet}',
            excludeSemantics: true,
            child: StatusPill(
              label: rule.label,
              tone: rule.isMet && rule.isRequired
                  ? AlgStatusTone.done
                  : AlgStatusTone.inProgress,
              icon: rule.isMet ? AlgIcons.check : null,
            ),
          ),
      ],
    );
  }
}

/// Одно требование: подпись, выполнено ли, обязательно ли.
///
/// Подпись — в sentence case («От 8 символов»): капс поднимает пилюля.
class RuleChipItem {
  const RuleChipItem({
    required this.label,
    required this.isMet,
    this.isRequired = true,
  });

  final String label;
  final bool isMet;

  /// Необязательное требование («желательно — заглавная») тон не меняет.
  final bool isRequired;
}
