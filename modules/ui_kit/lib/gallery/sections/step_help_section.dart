import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/how_to_row.dart';
import 'package:ui_kit/buttons/lawyer_button.dart';
import 'package:ui_kit/buttons/site_button.dart';
import 'package:ui_kit/buttons/site_row.dart';
import 'package:ui_kit/cards/copy_quote.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/cards/step_card.dart';
import 'package:ui_kit/cards/step_checklist.dart';
import 'package:ui_kit/cards/step_note.dart';
import 'package:ui_kit/feedback/alert_card.dart';
import 'package:ui_kit/feedback/info_banner.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/lists/doc_row.dart';
import 'package:ui_kit/sheets/how_to_sheet.dart';
import 'package:ui_kit/sheets/sheet_frame.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Секция «Справка в шаге» (AG-0047, SPEC §1–§7, §10): инструкция клиента
/// плашкой и кнопкой с шитом, цитата с «Скопировать», «Обратиться
/// к юристу», ссылки с условием, `AlertCard` tone neutral и порядок слотов
/// `StepCard`. Своя секция — снимки AG-0038 не растут.
class StepHelpSection extends StatelessWidget {
  const StepHelpSection({super.key});

  static const String _quote =
      '«Прошу сообщить, принято ли на реализацию имущество должника '
      '(Козлов Дмитрий Сергеевич), переданное приставом (Ленинский РОСП '
      'г. Самары). Если нет — по какой причине (недосланы документы, '
      'ограничения)».';

  static const StepNote _calcComplex = StepNote(
    icon: AlgIcons.gavel,
    tone: StepNoteTone.lawyer,
    title: 'Математика сложная?',
    text:
        'Индексация требует учёта кратности, а СЗП меняется каждый месяц. '
        'Если вы не уверены в расчётах или боитесь ошибиться в суде — '
        'обратитесь к юристу.',
    lawyerLabel: 'Обратиться к юристу',
    onLawyer: _noop,
  );

  static const String _pretrialText =
      'Перед подачей административного иска нужно пройти досудебное '
      'обжалование (ст. 122-124 ФЗ-229). Сейчас суд может вернуть иск.';

  @override
  Widget build(BuildContext context) => GallerySection(
    title: 'Справка в шаге (AG-0047)',
    children: <Widget>[
      const GallerySpecimen(
        label: 'StepCard — инструкция плашкой (InfoBanner info), сайты под ней',
        child: StepCard(
          number: 4,
          title: 'Проверьте имущество на торгах',
          caption: 'Без документов',
          instruction: InfoBanner(
            icon: AlgIcons.search,
            text:
                'Зайдите на сайт ТУ Росимущества  своего региона '
                '(rosim.gov.ru) в раздел "Маркетплейсы" -> "Купить". Либо на '
                'torgi.gov.ru в "Реестр лотов". Введите ФИО должника или '
                'кадастровый/госномер.',
          ),
          links: <Widget>[
            SiteButton(label: 'ТУ Росимущества', onTap: _noop),
            SiteButton(label: 'torgi.gov.ru', onTap: _noop),
          ],
        ),
      ),
      const GallerySpecimen(
        label: 'HowToRow — кнопка-инструкция, тап → шит',
        child: HowToRow(
          label: 'Как подать обращение в ТУ Росимущества',
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'StepCard — условие, документ, HowToRow',
        child: StepCard(
          number: 5,
          title: 'Запрос в ТУ Росимущества',
          caption: '1 документ · электронно, на сайте ТУ',
          condition: 'Если на сайтах имущества нет',
          documents: <Widget>[
            DocRow(
              icon: AlgIcons.description,
              title: 'Запрос в ТУ Росимущества',
            ),
          ],
          howTo: HowToRow(
            label: 'Как подать обращение в ТУ Росимущества',
            onTap: _noop,
          ),
        ),
      ),
      GallerySpecimen(
        label: 'CopyQuote — обычное',
        child: CopyQuote(
          text: _quote,
          copyLabel: 'Скопировать',
          copiedLabel: 'Скопировано',
          onCopy: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'CopyQuote — «Скопировано» 2 секунды',
        child: CopyQuote(
          text: _quote,
          copyLabel: 'Скопировать',
          copiedLabel: 'Скопировано',
          onCopy: _noop,
          isCopied: true,
        ),
      ),
      GallerySpecimen(
        // Без SheetFrame: его прокрутка внутри списка галереи перехватывает
        // перетаскивание. Шапку листа показывает HowToSheet(...).show.
        label:
            'HowToSheet — тело SheetFrame: шаги, цитата, совет, сайт; '
            'шапка «Как подать обращение» · «В ТУ Росимущества вашего '
            'региона»',
        child: GlassPanel(
          padding: SheetFrame.bodyPadding,
          child: HowToSheet(
            steps: <HowToSheetStep>[
              const HowToSheetStep(
                text:
                    'Откройте сайт ТУ Росимущества своего региона и выберите '
                    'в меню «Обращение к Руководителю».',
              ),
              HowToSheetStep(
                text:
                    '«Заполняем поля»: фамилия, имя, отчество, e-mail. '
                    'Тематика — «Личное обращение к руководителю», '
                    'подразделение — ТУ вашего региона. В текст обращения '
                    '(до 3000 символов) вставьте:',
                quote: CopyQuote(
                  text: _quote,
                  copyLabel: 'Скопировать',
                  copiedLabel: 'Скопировано',
                  onCopy: _noop,
                ),
              ),
              const HowToSheetStep(
                text:
                    '«Подгружаем файлы, отправляем обращение»: прикрепите '
                    'запрос из шага — один файл до 5 Мб, введите код '
                    'с картинки и нажмите «Отправить обращение».',
              ),
            ],
            note:
                'В любом случае в обращении указывайте чтоб вам ответ '
                'направили по электронной почте',
            actionLabel: 'Открыть сайт ТУ Росимущества',
            onAction: _noop,
          ),
        ),
      ),
      const GallerySpecimen(
        label: 'LawyerButton — только внутри плашки юриста',
        child: LawyerButton(label: 'Обратиться к юристу', onTap: _noop),
      ),
      const GallerySpecimen(
        label: 'StepNote.lawyer — LawyerButton под текстом',
        child: _calcComplex,
      ),
      const GallerySpecimen(
        label: 'SiteRow — ссылка с условием второй строкой',
        child: SiteRow(
          icon: AlgIcons.calculate,
          title: 'Калькулятор индексации',
          condition: 'если алименты в ТДС',
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'StepCard — SiteRow столбиком и «Математика сложная?»',
        child: StepCard(
          number: 1,
          title: 'Проверьте расчёт пристава самостоятельно',
          caption:
              'Прежде чем жаловаться, проверьте, где пристав ошибся. Это '
              'нужно, чтобы приложить ваш правильный расчёт к жалобе.',
          links: <Widget>[
            SiteRow(
              icon: AlgIcons.calculate,
              title: 'Калькулятор индексации',
              condition: 'если алименты в ТДС',
              onTap: _noop,
            ),
            SiteRow(
              icon: AlgIcons.tableChart,
              title: 'Таблица СЗП Росстата',
              condition: 'если алименты в долях, а должник не работает',
              onTap: _noop,
            ),
          ],
          notes: <Widget>[_calcComplex],
        ),
      ),
      const GallerySpecimen(
        label: 'StepCard — порядок: документ, чек-лист, плашка юриста ниже',
        child: StepCard(
          number: 2,
          title: 'Подайте административный иск',
          caption: 'Иск подается в районный суд по месту нахождения ОСП.',
          documents: <Widget>[
            DocRow(
              icon: AlgIcons.description,
              title: 'Административное исковое заявление',
            ),
          ],
          checklist: StepChecklist(
            title: 'Что приложить',
            items: <String>['Копия ИП', 'Квитанция об оплате госпошлины'],
          ),
          notes: <Widget>[
            StepNote(
              icon: AlgIcons.gavel,
              tone: StepNoteTone.lawyer,
              title: 'Нужна помощь юриста',
              text:
                  'Административный иск — это состязательный судебный '
                  'процесс против госоргана.',
              lawyerLabel: 'Обратиться к юристу',
              onLawyer: _noop,
            ),
          ],
        ),
      ),
      const GallerySpecimen(
        label: 'AlertCard — tone neutral, одна кнопка',
        child: AlertCard(
          icon: AlgIcons.warning,
          tone: AlertTone.neutral,
          title: 'Досудебный этап не пройден',
          text: _pretrialText,
          primaryLabel: 'Сначала подать жалобы',
          onPrimary: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'AlertCard — tone neutral без кнопки (только чтение)',
        child: AlertCard(
          icon: AlgIcons.warning,
          tone: AlertTone.neutral,
          title: 'Досудебный этап не пройден',
          text: _pretrialText,
        ),
      ),
    ],
  );
}

void _noop() {}
