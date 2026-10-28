import 'package:flutter/material.dart';
import 'package:ui_kit/cards/account_card.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/lists/checklist_row.dart';
import 'package:ui_kit/lists/settings_group.dart';
import 'package:ui_kit/navigation/screen_header.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Секция «Профиль» — компоненты S11 (SPEC AG-0032 §2–3, D71): карточка
/// аккаунта и гостя, группы настроек, шапки без подзаголовка и с крестиком,
/// ссылка в отметке согласия S1.2. Своя, чтобы снимки соседних секций
/// не менялись.
class ProfileSection extends StatelessWidget {
  const ProfileSection({super.key});

  static void _noop() {}

  @override
  Widget build(BuildContext context) => const GallerySection(
    title: 'Профиль',
    children: <Widget>[
      GallerySpecimen(
        label: 'ScreenHeader back без подзаголовка — экран вне дела',
        child: ScreenHeader(title: 'Профиль', onLeadingTap: _noop),
      ),
      GallerySpecimen(
        label: 'ScreenHeader back с крестиком — последний шаг потока',
        child: ScreenHeader(
          title: 'Удаление аккаунта',
          subtitle: 'шаг 2 из 2',
          leadingIcon: AlgIcons.close,
          onLeadingTap: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'AccountCard — аккаунт',
        child: AccountCard(
          title: 'm.ivanova@mail.ru',
          subtitle: 'Аккаунт с 18 сентября 2026 · 2 дела',
        ),
      ),
      GallerySpecimen(
        label: 'AccountCard — длинная почта, без подписи (нет сети)',
        child: AccountCard(
          title: 'maria.alexandrovna.ivanova.vzyskatel@long-domain-mail.ru',
        ),
      ),
      GallerySpecimen(
        label: 'AccountCard — гость',
        child: AccountCard(
          title: 'Вы вошли как гость',
          subtitle: 'Дело хранится только на этом телефоне',
          variant: AccountCardVariant.guest,
        ),
      ),
      GallerySpecimen(
        label: 'SettingsGroup — шеврон, значение без нажатия',
        child: SettingsGroup(
          title: 'О приложении',
          rows: <SettingsRow>[
            SettingsRow(
              icon: AlgIcons.shieldPerson,
              title: 'Политика конфиденциальности',
              hasChevron: true,
              onTap: _noop,
            ),
            SettingsRow(
              icon: AlgIcons.info,
              title: 'Версия',
              value: '1.0.0 (42)',
            ),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'SettingsGroup — accent и отдельная карточка error',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SettingsGroup(
              title: 'Аккаунт',
              rows: <SettingsRow>[
                SettingsRow(
                  icon: AlgIcons.logout,
                  title: 'Выйти',
                  tone: SettingsRowTone.accent,
                  onTap: _noop,
                ),
              ],
            ),
            SizedBox(height: 8),
            SettingsGroup(
              rows: <SettingsRow>[
                SettingsRow(
                  icon: AlgIcons.delete,
                  title: 'Удалить аккаунт и данные',
                  tone: SettingsRowTone.error,
                  onTap: _noop,
                ),
              ],
            ),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'ChecklistRow — ссылка в подписи (S1.2)',
        child: ChecklistRow(
          title: 'Согласен с политикой и обработкой данных',
          checked: false,
          link: 'политикой',
          onLinkTap: _noop,
        ),
      ),
    ],
  );
}
