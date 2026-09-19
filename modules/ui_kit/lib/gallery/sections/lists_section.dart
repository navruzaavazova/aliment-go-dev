import 'package:flutter/material.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/lists/checklist_row.dart';
import 'package:ui_kit/lists/sheet_option_row.dart';

/// Секция «Списки»: радио- и чекбокс-строки ответов (SPEC §4).
class ListsSection extends StatelessWidget {
  const ListsSection({super.key});

  @override
  Widget build(BuildContext context) => GallerySection(
    title: 'Списки',
    children: <Widget>[
      const GallerySpecimen(
        label: 'SheetOptionRow — один ответ, выбран первый',
        child: Column(
          children: <Widget>[
            SheetOptionRow(
              label: 'Работает официально',
              selected: true,
              onTap: _noop,
            ),
            SizedBox(height: 8),
            SheetOptionRow(
              label: 'Работает неофициально',
              selected: false,
              onTap: _noop,
            ),
            SizedBox(height: 8),
            SheetOptionRow(label: 'Не работает', selected: false, onTap: _noop),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'ChecklistRow — отмечено / не отмечено',
        child: Column(
          children: <Widget>[
            ChecklistRow(
              title: 'Понимаю, что приложение — не юридическая консультация',
              checked: true,
              onChanged: (_) {},
            ),
            const SizedBox(height: 8),
            ChecklistRow(
              title: 'Есть исполнительный лист',
              checked: false,
              onChanged: (_) {},
            ),
          ],
        ),
      ),
    ],
  );

  static void _noop() {}
}
