import 'package:flutter/material.dart';
import 'package:ui_kit/cards/plan_skeleton.dart';
import 'package:ui_kit/cards/requirements_card.dart';
import 'package:ui_kit/chips/rule_chips.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/lists/doc_row.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Секция «Доменные паттерны» (design.md §5.2): паттерны экранов, которые
/// попали в кит вместе с фичей — сейчас вход (AG-0006).
class PatternsSection extends StatelessWidget {
  const PatternsSection({super.key});

  static const String _length = 'От 8 символов';
  static const String _digit = 'Есть цифра';
  static const String _capital = 'Желательно — заглавная';

  @override
  Widget build(BuildContext context) => const GallerySection(
    title: 'Доменные паттерны',
    children: <Widget>[
      GallerySpecimen(
        label: 'RuleChips — до ввода: всё нейтральное, красного нет',
        child: RuleChips(
          rules: <RuleChipItem>[
            RuleChipItem(label: _length, isMet: false),
            RuleChipItem(label: _digit, isMet: false),
            RuleChipItem(label: _capital, isMet: false, isRequired: false),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'RuleChips — обязательные выполнены: done с галкой',
        child: RuleChips(
          rules: <RuleChipItem>[
            RuleChipItem(label: _length, isMet: true),
            RuleChipItem(label: _digit, isMet: true),
            RuleChipItem(label: _capital, isMet: false, isRequired: false),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'RuleChips — необязательное выполнено: нейтральное с галкой',
        child: RuleChips(
          rules: <RuleChipItem>[
            RuleChipItem(label: _length, isMet: true),
            RuleChipItem(label: _digit, isMet: true),
            RuleChipItem(label: _capital, isMet: true, isRequired: false),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'DocRow — иконка 18 и название, высота 40',
        child: DocRow(
          icon: AlgIcons.gavel,
          title: 'Исполнительный лист или судебный приказ',
        ),
      ),
      GallerySpecimen(
        label: 'RequirementsCard — капс и три DocRow на стекле',
        child: RequirementsCard(
          title: 'Понадобится под рукой',
          items: <RequirementItem>[
            RequirementItem(
              icon: AlgIcons.gavel,
              title: 'Исполнительный лист или судебный приказ',
            ),
            RequirementItem(
              icon: AlgIcons.person,
              title: 'ФИО и дата рождения должника',
            ),
            RequirementItem(
              icon: AlgIcons.receipt,
              title: 'Номер производства, если оно возбуждено',
            ),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'PlanSkeleton — ожидание разбора S6: три шага, третий приглушён',
        child: PlanSkeleton(),
      ),
    ],
  );
}
