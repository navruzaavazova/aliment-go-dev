import 'package:flutter/material.dart';
import 'package:ui_kit/badges/wait_badge.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/cards/metric_strip.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/lists/key_value_list.dart';
import 'package:ui_kit/lists/link_row.dart';
import 'package:ui_kit/lists/section_caps.dart';
import 'package:ui_kit/sheets/sticky_action_bar.dart';

/// Секция «Блоки каркаса»: общие блоки SPEC §5 без домена — на стекле L1,
/// как их ставят экраны.
class BlocksSection extends StatelessWidget {
  const BlocksSection({super.key});

  @override
  Widget build(BuildContext context) => const GallerySection(
    title: 'Блоки каркаса',
    children: <Widget>[
      GallerySpecimen(
        label: 'GlassPanel — стекло L1: glass, граница, радиус 20, без тени',
        child: GlassPanel(child: SizedBox(height: 56, width: double.infinity)),
      ),
      GallerySpecimen(
        label: 'SectionCaps: со счётчиком и без',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SectionCaps(title: 'Сейчас', count: 2),
            SizedBox(height: 12),
            SectionCaps(title: 'Если'),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'LinkRow: акцент · muted',
        child: GlassPanel(
          child: Column(
            children: <Widget>[
              LinkRow(title: 'Документы', meta: '3 документа', onTap: _noop),
              LinkRow(title: 'Вся история', onTap: _noop, muted: true),
            ],
          ),
        ),
      ),
      GallerySpecimen(
        label: 'KeyValueList: значение-текст и WaitBadge',
        child: GlassPanel(
          child: KeyValueList(
            entries: <KeyValueEntry>[
              KeyValueEntry.text('Куда', 'ОСП Центрального района г. Москвы'),
              KeyValueEntry.text('Как подать', 'Лично или почтой с описью'),
              KeyValueEntry.widget(
                'Срок ответа',
                WaitBadge(label: 'Ответ до 12 октября'),
              ),
            ],
          ),
        ),
      ),
      GallerySpecimen(
        label: 'MetricStrip: 3 метрики, одна акцентом',
        child: GlassPanel(
          child: MetricStrip(
            items: <MetricItem>[
              MetricItem(value: '320 000 ₽', label: 'долг', isAccent: true),
              MetricItem(value: '5 из 13', label: 'рабочих дней'),
              MetricItem(value: '3', label: 'документа'),
            ],
          ),
        ),
      ),
      GallerySpecimen(
        label: 'MetricStrip: 2 метрики, «—» вместо нуля',
        child: GlassPanel(
          child: MetricStrip(
            items: <MetricItem>[
              MetricItem(value: '—', label: 'подано'),
              MetricItem(value: '4', label: 'шага в плане'),
            ],
          ),
        ),
      ),
      GallerySpecimen(
        label: 'StickyActionBar: главное действие и подсказка',
        child: StickyActionBar(
          action: AppButton(
            label: 'Разобрать ситуацию',
            onTap: _noop,
            variant: ButtonVariant.primaryGlow,
          ),
          caption: 'Имена и адреса в модель не уходят',
        ),
      ),
      GallerySpecimen(
        label: 'StickyActionBar: сопровождение + главное',
        child: StickyActionBar(
          companion: AppButton(
            label: 'Поделиться',
            onTap: _noop,
            variant: ButtonVariant.secondary,
          ),
          action: AppButton(
            label: 'Скачать .docx',
            onTap: _noop,
            variant: ButtonVariant.primaryGlow,
          ),
        ),
      ),
      GallerySpecimen(
        label: 'StickyActionBar: подпись со ссылкой — нажимается вся строка',
        child: StickyActionBar(
          action: AppButton(
            label: 'Создать аккаунт',
            onTap: _noop,
            variant: ButtonVariant.primaryGlow,
          ),
          caption: 'Уже есть аккаунт? Войти',
          captionLink: 'Войти',
          onCaptionTap: _noop,
        ),
      ),
    ],
  );

  static void _noop() {}
}
