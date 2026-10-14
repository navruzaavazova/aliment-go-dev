import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/buttons/icon_circle_button.dart';
import 'package:ui_kit/buttons/linked_text.dart';
import 'package:ui_kit/buttons/text_link.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Секция «Кнопки»: варианты из SPEC §4 и состояния — и ничего сверх них.
/// Она же — эталон golden-тестов группы: то, что видно в галерее, и есть то,
/// что проверяется снимком.
class ButtonsSection extends StatelessWidget {
  const ButtonsSection({super.key});

  @override
  Widget build(BuildContext context) => const GallerySection(
    title: 'Кнопки',
    children: <Widget>[
      GallerySpecimen(
        label: 'ButtonVariant.primaryGlow · lg54 — главное действие экрана',
        child: AppButton(
          label: 'Разобрать ситуацию',
          onTap: _noop,
          variant: ButtonVariant.primaryGlow,
        ),
      ),
      GallerySpecimen(
        label: 'ButtonVariant.primary · lg54',
        child: AppButton(label: 'Продолжить', onTap: _noop),
      ),
      GallerySpecimen(
        label: 'выключена: isEnabled: false или onTap: null',
        child: AppButton(
          label: 'Разобрать ситуацию',
          onTap: _noop,
          variant: ButtonVariant.primaryGlow,
          isEnabled: false,
        ),
      ),
      GallerySpecimen(
        label: 'isLoading: true — гаснет так же, но со спиннером',
        child: AppButton(label: 'Отправляем…', onTap: _noop, isLoading: true),
      ),
      GallerySpecimen(
        label: 'ButtonVariant.secondary · md50',
        child: AppButton(
          label: 'Ситуация изменилась',
          onTap: _noop,
          variant: ButtonVariant.secondary,
          size: ButtonSize.md50,
        ),
      ),
      GallerySpecimen(
        label: 'ButtonVariant.text · sm46',
        child: AppButton(
          label: 'Не знаю',
          onTap: _noop,
          variant: ButtonVariant.text,
          size: ButtonSize.sm46,
        ),
      ),
      GallerySpecimen(
        label: 'IconCircleButton · surface',
        child: Row(
          children: <Widget>[
            IconCircleButton(
              icon: AlgIcons.person,
              onTap: _noop,
              semanticLabel: 'Профиль',
            ),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'TextLink · chip — ссылка в потоке; выключена: onTap: null',
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            TextLink(label: 'Забыли пароль?', onTap: _noop),
            TextLink(label: 'Отправить код повторно', onTap: null),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'TextLink · icon — ссылка уводит из приложения',
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextLink(
            label: 'Проверить в реестре розыска',
            icon: AlgIcons.openInNew,
            onTap: _noop,
          ),
        ),
      ),
      GallerySpecimen(
        label: 'TextLink · caption — второй выход под кнопкой диалога',
        child: Center(
          child: TextLink(
            label: 'Вернуться ко входу',
            onTap: _noop,
            size: TextLinkSize.caption,
          ),
        ),
      ),
      GallerySpecimen(
        label: 'LinkedText — подпись со ссылкой, нажимается вся строка',
        child: LinkedText(
          text: 'Продолжая, вы соглашаетесь с политикой конфиденциальности',
          link: 'политикой конфиденциальности',
          onTap: _noop,
        ),
      ),
    ],
  );

  /// Галерея ничего не делает по нажатию: она показывает вид, а не сценарий.
  static void _noop() {
    // Намеренно пусто.
  }
}
