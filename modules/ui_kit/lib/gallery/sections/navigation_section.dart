import 'package:flutter/material.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/navigation/screen_header.dart';

/// Секция «Навигация»: шапка экрана `back` (SPEC §3–4) — и без кнопки
/// «назад», когда возвращаться некуда.
class NavigationSection extends StatelessWidget {
  const NavigationSection({super.key});

  @override
  Widget build(BuildContext context) => const GallerySection(
    title: 'Навигация',
    children: <Widget>[
      GallerySpecimen(
        label: 'HeaderVariant.back — заголовок и контекст',
        child: ScreenHeader(
          title: 'Иванов П. А.',
          subtitle: 'План от 18 сентября',
          onLeadingTap: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'HeaderVariant.back + progress — анкета',
        child: ScreenHeader(
          title: 'Должник',
          subtitle: 'Анкета · шаг 2 из 5',
          progress: 0.4,
          onLeadingTap: _noop,
        ),
      ),
      GallerySpecimen(
        label:
            'HeaderVariant.back без onLeadingTap — корень потока, назад некуда',
        child: ScreenHeader(title: 'Вход', subtitle: 'или создайте аккаунт'),
      ),
    ],
  );

  static void _noop() {}
}
