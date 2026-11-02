import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/feedback/alert_card.dart';
import 'package:ui_kit/feedback/confirm_details_list.dart';
import 'package:ui_kit/feedback/confirm_dialog.dart';
import 'package:ui_kit/feedback/empty_state.dart';
import 'package:ui_kit/feedback/info_banner.dart';
import 'package:ui_kit/feedback/spinner.dart';
import 'package:ui_kit/feedback/step_hero.dart';
import 'package:ui_kit/feedback/step_progress.dart';
import 'package:ui_kit/feedback/toast.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/lists/doc_row.dart';
import 'package:ui_kit/lists/section_caps.dart';
import 'package:ui_kit/sheets/action_menu_sheet.dart';
import 'package:ui_kit/sheets/action_sheet.dart';
import 'package:ui_kit/sheets/option_sheet.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Секция «Обратная связь»: баннеры, тост, карточка `stop`, пустые
/// состояния, прогресс и спиннер — варианты из SPEC §4.
class FeedbackSection extends StatelessWidget {
  const FeedbackSection({super.key});

  @override
  Widget build(BuildContext context) => GallerySection(
    title: 'Обратная связь',
    children: <Widget>[
      const GallerySpecimen(
        label: 'BannerTone.info · BannerTone.error',
        child: Column(
          children: <Widget>[
            InfoBanner(
              icon: AlgIcons.info,
              text:
                  'Срок ответа считается в рабочих днях от даты подачи '
                  'заявления.',
            ),
            SizedBox(height: 8),
            InfoBanner(
              icon: AlgIcons.block,
              text: 'Номер производства не найден — проверьте цифры.',
              tone: BannerTone.error,
            ),
          ],
        ),
      ),
      const GallerySpecimen(
        label: 'BannerTone.surface: данные не сохраняются',
        child: InfoBanner(
          icon: AlgIcons.lock,
          text: 'Паспорт и реквизиты нужны только для этого документа.',
          tone: BannerTone.surface,
        ),
      ),
      const GallerySpecimen(
        label: 'BannerTone.surface: допущение модели с действием',
        child: InfoBanner(
          icon: AlgIcons.help,
          text: 'Считаем, что должник работает официально.',
          tone: BannerTone.surface,
          actionLabel: 'Это не так',
          onAction: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'ToastTone.neutral: офлайн',
        child: Toast(
          icon: AlgIcons.cloudOff,
          text: 'Нет соединения. Показываем сохранённые дела.',
        ),
      ),
      const GallerySpecimen(
        label: 'AlertTone.error — состояние stop, два выхода',
        child: AlertCard(
          icon: AlgIcons.gavel,
          title: 'Здесь нужен юрист',
          text:
              'Ситуация выходит за рамки того, что приложение разбирает '
              'по правилам.',
          primaryLabel: 'Найти юриста',
          onPrimary: _noop,
          secondaryLabel: 'Изменить факты',
          onSecondary: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'ConfirmDialog · success — итог действия, один выход',
        child: ConfirmDialog(
          tone: ConfirmDialogTone.success,
          title: 'Ссылка отправлена',
          message:
              'Письмо ушло на m.ivanova@mail.ru. Ссылка действует час. '
              'Не пришло за пять минут — проверьте «Спам».',
          actionLabel: 'Перейти ко входу',
          onAction: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'ConfirmDialog · error — второй выход ссылкой',
        child: ConfirmDialog(
          tone: ConfirmDialogTone.error,
          title: 'Письмо не отправилось',
          message:
              'Сервис почты не ответил. Аккаунт в порядке — попробуйте '
              'ещё раз через минуту.',
          actionLabel: 'Попробовать ещё раз',
          onAction: _noop,
          secondaryLabel: 'Вернуться ко входу',
          onSecondary: _noop,
        ),
      ),
      const GallerySpecimen(
        label:
            'ConfirmDialog · account — стена, второй выход кнопкой, '
            '«назад» закрывает',
        child: ConfirmDialog(
          tone: ConfirmDialogTone.account,
          title: 'Нужен аккаунт',
          message:
              'Разбор занимает до 20 секунд, а план и документы останутся '
              'в деле — к ним вы будете возвращаться месяцами. Регистрация '
              'займёт минуту, анкета и описание сохранены.',
          actionLabel: 'Создать аккаунт',
          onAction: _noop,
          secondaryLabel: 'У меня уже есть аккаунт',
          onSecondary: _noop,
          secondaryStyle: ConfirmSecondaryStyle.button,
          backBehavior: ConfirmBackBehavior.dismiss,
        ),
      ),
      const GallerySpecimen(
        label:
            'ConfirmDialog · account с крестиком — выход без выбора там, '
            'где нет системной «назад» (iOS)',
        child: ConfirmDialog(
          tone: ConfirmDialogTone.account,
          title: 'Нужен аккаунт',
          message:
              'Разбор занимает до 20 секунд, а план и документы останутся '
              'в деле — к ним вы будете возвращаться месяцами. Регистрация '
              'займёт минуту, анкета и описание сохранены.',
          actionLabel: 'Создать аккаунт',
          onAction: _noop,
          secondaryLabel: 'У меня уже есть аккаунт',
          onSecondary: _noop,
          secondaryStyle: ConfirmSecondaryStyle.button,
          backBehavior: ConfirmBackBehavior.dismiss,
          showClose: true,
          onClose: _noop,
          closeSemanticsLabel: 'Закрыть',
        ),
      ),
      const GallerySpecimen(
        label:
            'OptionSheet — одно значение из списка: «Суть ответа» на S4.5b '
            '(AG-0026)',
        child: OptionSheet<int>(
          title: 'Суть ответа',
          options: <(int, String)>[
            (0, 'Отказ в расчёте задолженности'),
            (1, 'Отказ в аресте счетов'),
            (2, 'Иное'),
          ],
          selected: 0,
          onSelected: _noopInt,
          onClose: _noop,
          closeSemanticsLabel: 'Закрыть',
        ),
      ),
      const GallerySpecimen(
        label:
            'ActionMenuSheet — «Действия с делом» (AG-0031): неактивный пункт '
            'с подписью, деструктивный последним',
        child: ActionMenuSheet<int>(
          title: 'Пристав бездействует',
          message: 'Иванов П. А.',
          items: <ActionMenuItem<int>>[
            ActionMenuItem<int>(
              value: 0,
              icon: AlgIcons.edit,
              label: 'Переименовать',
            ),
            ActionMenuItem<int>(
              value: 1,
              icon: AlgIcons.taskAlt,
              label: 'Завершить дело',
              isEnabled: false,
              hint: 'Дождитесь, пока соберём план',
            ),
            ActionMenuItem<int>(
              value: 2,
              icon: AlgIcons.delete,
              label: 'Удалить дело',
              isDestructive: true,
            ),
          ],
          onSelected: _noopInt,
          onClose: _noop,
          closeSemanticsLabel: 'Закрыть',
        ),
      ),
      const GallerySpecimen(
        label:
            'ConfirmDialog вопрос — «Удалить дело?» (AG-0031): плашка, сноска, '
            'destructive и «Отмена»',
        child: ConfirmDialog(
          title: 'Удалить дело?',
          message:
              '«Пристав бездействует» удалится вместе со всем, что в нём есть. '
              'Сроки перестанем считать, напоминаний не будет.',
          details: ConfirmDetailsList(
            rows: <(IconData, String)>[
              (AlgIcons.description, 'План, версия 2'),
              (AlgIcons.folder, '14 документов'),
              (AlgIcons.schedule, '5 подач и их сроки'),
              (AlgIcons.history, 'История и факты дела'),
            ],
          ),
          footnote: 'Скачанные .docx на телефоне останутся.',
          actionLabel: 'Удалить',
          actionVariant: ButtonVariant.destructive,
          onAction: _noop,
          secondaryLabel: 'Отмена',
          onSecondary: _noop,
          secondaryStyle: ConfirmSecondaryStyle.cancel,
        ),
      ),
      const GallerySpecimen(
        label: 'ConfirmDialog вопрос — «Завершить дело?»: два абзаца, primary',
        child: ConfirmDialog(
          title: 'Завершить дело?',
          message:
              'Отметьте, если взыскание закончилось: долг погашен, ребёнок '
              'вырос или вы договорились. Дело уйдёт в «Завершённые».',
          secondaryMessage:
              'План, документы и история сохранятся. Сроки и напоминания '
              'остановим. Вернуть в работу можно в любой момент.',
          actionLabel: 'Завершить',
          actionVariant: ButtonVariant.primary,
          onAction: _noop,
          secondaryLabel: 'Отмена',
          onSecondary: _noop,
          secondaryStyle: ConfirmSecondaryStyle.cancel,
        ),
      ),
      const GallerySpecimen(
        label:
            'ActionSheet — выбор из двух путей: «Готово N из M» на S8 '
            '(AG-0017)',
        child: ActionSheet(
          title: 'Готово 9 из 11',
          message: '2 документа не войдут в архив: для них не хватает данных.',
          primaryLabel: 'Скачать готовые',
          primaryIcon: AlgIcons.download,
          onPrimary: _noop,
          secondaryLabel: 'Дозаполнить',
          onSecondary: _noop,
          onClose: _noop,
          closeSemanticsLabel: 'Закрыть',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SectionCaps(title: 'Не войдут в архив'),
              SizedBox(height: 6),
              GlassPanel(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: Column(
                  children: <Widget>[
                    DocRow.missing(
                      title: 'Арест счетов и имущества',
                      statusLabel: 'Нужны данные',
                    ),
                    DocRow.missing(
                      title: 'Заявление по ст. 5.35.1 КоАП',
                      statusLabel: 'Нужны данные',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const GallerySpecimen(
        label:
            'StepHero — шаг-вопрос анкеты: иконка, вопрос, пояснение (AG-0034)',
        child: StepHero(
          icon: AlgIcons.gavel,
          title: 'Что с исполнительным производством?',
          text: 'От ответа зависят следующие вопросы анкеты.',
        ),
      ),
      const GallerySpecimen(
        label: 'EmptyKind.search',
        child: EmptyState(
          title: 'Дел пока нет',
          text: 'Опишите ситуацию — составим план и документы.',
          actionLabel: 'Начать дело',
          onAction: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'EmptyKind.search: пустой поиск — только заголовок (D60)',
        child: EmptyState(title: 'Ничего не нашли'),
      ),
      const GallerySpecimen(
        label: 'EmptyKind.offline: второе действие — выход к делу',
        child: EmptyState(
          illustration: EmptyKind.offline,
          title: 'Не удалось загрузить план',
          text: 'Попробуйте ещё раз через минуту.',
          actionLabel: 'Повторить',
          onAction: _noop,
          secondaryLabel: 'Вернуться к делу',
          onSecondary: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'StepProgress: value 0.4',
        child: StepProgress(value: 0.4),
      ),
      GallerySpecimen(
        label: 'Spinner · stageSize 20',
        child: Row(
          children: <Widget>[
            Spinner(color: context.alg.primary, size: Spinner.stageSize),
          ],
        ),
      ),
    ],
  );

  static void _noop() {}

  static void _noopInt(int _) {}
}
