import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Иконки кита — Material Symbols Rounded, набор SPEC (`tokens.json` →
/// `semantic.icons`) плюс то, что нужно компонентам кита.
///
/// Фасад поверх `material_symbols_icons` по трём причинам: в самом пакете
/// `Symbols.name` — это outlined, а кит рисует rounded (`Symbols.name_rounded`),
/// имена там в snake_case, и смена источника иконок (свой subset-шрифт вместо
/// 32 МБ пакета) должна править один файл, а не полсотни виджетов.
///
/// Ось FILL задаётся не здесь, а в месте применения — `Icon(..., fill: 1)`:
/// у одной и той же иконки залитый и контурный вид означают разные состояния
/// (`check_circle` готового документа залит).
///
/// Размеры — `AlgShapes.icon*`: в строке 18, по умолчанию 20, в кнопке 22,
/// в пустом состоянии 26.
abstract final class AlgIcons {
  // --- Навигация ---

  /// Назад в заголовке экрана.
  static const IconData arrowBack = Symbols.arrow_back_rounded;

  /// Следующий шаг; строка-выход у отписки.
  static const IconData arrowForward = Symbols.arrow_forward_rounded;

  /// Вниз по экрану: строка спецблока «в плане» прокручивает к его шагам.
  static const IconData arrowDownward = Symbols.arrow_downward_rounded;

  /// Закрыть модальный экран или шит.
  static const IconData close = Symbols.close_rounded;

  /// Переход вглубь: `LinkRow`, строки списка.
  static const IconData chevronRight = Symbols.chevron_right_rounded;

  /// Раскрыть: факт, поле выбора.
  static const IconData expandMore = Symbols.expand_more_rounded;

  /// Свернуть раскрытый факт.
  static const IconData expandLess = Symbols.expand_less_rounded;

  // --- Состояния ---

  /// Отметка в чекбоксе, выполненное требование.
  static const IconData check = Symbols.check_rounded;

  /// Готово: документ, заполненный факт, пройденная стадия (FILL 1).
  static const IconData checkCircle = Symbols.check_circle_rounded;

  /// Стадия впереди.
  static const IconData radioUnchecked = Symbols.radio_button_unchecked_rounded;

  /// Нужны данные: незаполненный факт, документ без полей.
  static const IconData editNote = Symbols.edit_note_rounded;

  /// Ждём: срок ответа второй стороны, шаблон готовится.
  static const IconData schedule = Symbols.schedule_rounded;

  /// «Срок по закону — до …»: жалоба доступна до истечения срока
  /// (`not_before`, AG-0054, SPEC §3).
  static const IconData hourglassTop = Symbols.hourglass_top_rounded;

  /// Ответ получен, срок закрыт.
  static const IconData eventAvailable = Symbols.event_available_rounded;

  /// Срок самого взыскателя — бейдж «Подать до» (`SubmitBadge`, D74).
  static const IconData editCalendar = Symbols.edit_calendar_rounded;

  /// Недоступно.
  static const IconData block = Symbols.block_rounded;

  /// Данные не сохраняются и не уходят в модель.
  static const IconData lock = Symbols.lock_rounded;

  /// Правило платформы, справка.
  static const IconData info = Symbols.info_rounded;

  /// Подсказка, «что это значит».
  static const IconData help = Symbols.help_rounded;

  /// Нет соединения в строке-плашке.
  static const IconData cloudOff = Symbols.cloud_off_rounded;

  /// Не получилось: письмо не ушло, запрос не выполнен (`ConfirmDialog`,
  /// тон `error`).
  static const IconData error = Symbols.error_rounded;

  /// Пришёл ответ-выход: отказ, определение, отписка — «Сейчас» на S2
  /// (AG-0030 SPEC §1).
  static const IconData markEmailUnread = Symbols.mark_email_unread_rounded;

  // --- Действия ---

  /// Изменить.
  static const IconData edit = Symbols.edit_rounded;

  /// Скачать .docx.
  static const IconData download = Symbols.download_rounded;

  /// Обновить: повтор загрузки.
  static const IconData refresh = Symbols.refresh_rounded;

  /// Добавить.
  static const IconData add = Symbols.add_rounded;

  /// Удалить: ребёнка из анкеты (S4.2), дело (AG-0031), аккаунт (AG-0032).
  static const IconData delete = Symbols.delete_rounded;

  /// Выйти из аккаунта — профиль S11 (AG-0032).
  static const IconData logout = Symbols.logout_rounded;

  /// Действия с объектом — шит «Действия с делом» в шапке S3 (AG-0031).
  static const IconData moreHoriz = Symbols.more_horiz_rounded;

  /// Завершить дело, «Дело завершено» (AG-0031).
  static const IconData taskAlt = Symbols.task_alt_rounded;

  /// Вернуть в работу (AG-0031).
  static const IconData replay = Symbols.replay_rounded;

  /// Поиск.
  static const IconData search = Symbols.search_rounded;

  /// Разобрать ситуацию — быстрое действие.
  static const IconData bolt = Symbols.bolt_rounded;

  // --- Предметы ---

  /// Суд, пристав, исполнительное производство.
  static const IconData gavel = Symbols.gavel_rounded;

  /// Профиль, должник, взыскатель.
  static const IconData person = Symbols.person_rounded;

  /// Политика конфиденциальности в профиле (AG-0032).
  static const IconData shieldPerson = Symbols.shield_person_rounded;

  /// Дела аккаунта — строка плашки удаления аккаунта (AG-0032).
  static const IconData cases = Symbols.cases_rounded;

  /// Реквизиты, выплаты.
  static const IconData receipt = Symbols.receipt_long_rounded;

  /// Госпошлина — плашка шага (`StepNote`, D74).
  static const IconData payments = Symbols.payments_rounded;

  /// Документ.
  static const IconData description = Symbols.description_rounded;

  /// Документы дела — строка плашки удаления (AG-0031).
  static const IconData folder = Symbols.folder_rounded;

  /// Адрес, ОСП.
  static const IconData location = Symbols.location_on_rounded;

  /// Зависимый вопрос: открылся ответом на предыдущий (`FollowUpBlock`).
  static const IconData subdirectoryArrowRight =
      Symbols.subdirectory_arrow_right_rounded;

  /// Смена статуса дела из шага плана — действие `StepCard` «Изменить
  /// статус на «Не возбуждено»» (AG-0048, D84).
  static const IconData swapHoriz = Symbols.swap_horiz_rounded;

  /// Регион — субъект РФ на S4.4.
  static const IconData map = Symbols.map_rounded;

  /// Ссылка открывается вне приложения — реестры ФССП в анкете (S4.4, S4.6).
  static const IconData openInNew = Symbols.open_in_new_rounded;

  /// Ситуация своими словами, призыв к плану.
  static const IconData chatBubble = Symbols.chat_bubble_rounded;

  /// История дела.
  static const IconData history = Symbols.history_rounded;

  // --- Спецблоки (AG-0044, SPEC §5) ---
  // Иконка шапки раздела блока на S8 — по `block_id`, выбирает экран.
  // `lock` (Арест и реализация) и `gavel` (Административный иск) — выше.

  /// Розыск должника.
  static const IconData personSearch = Symbols.person_search_rounded;

  /// Расчёт задолженности.
  static const IconData calculate = Symbols.calculate_rounded;

  /// Неустойка.
  static const IconData percent = Symbols.percent_rounded;

  /// 5.35.1 КоАП.
  static const IconData report = Symbols.report_rounded;

  /// 157 УК.
  static const IconData localPolice = Symbols.local_police_rounded;

  /// Контроль административного наказания.
  static const IconData factCheck = Symbols.fact_check_rounded;

  /// Изменение формы на ТДС.
  static const IconData currencyRuble = Symbols.currency_ruble_rounded;

  /// Выдел доли.
  static const IconData pieChart = Symbols.pie_chart_rounded;

  /// Оспаривание сделки.
  static const IconData handshake = Symbols.handshake_rounded;

  /// Земельный участок.
  static const IconData landscape = Symbols.landscape_rounded;

  /// Блок, которого приложение не знает, — запасная.
  static const IconData widgets = Symbols.widgets_rounded;

  /// Подсказка о подаче в ОСП над шагом (SPEC AG-0044 §3).
  static const IconData localPostOffice = Symbols.local_post_office_rounded;

  /// Подсказка о подаче в суд над шагом (SPEC AG-0044 §3).
  static const IconData accountBalance = Symbols.account_balance_rounded;

  // --- Справка в шаге (AG-0047, SPEC §2–§7) ---

  /// Кнопка-инструкция в шаге — `HowToRow`.
  static const IconData menuBook = Symbols.menu_book_rounded;

  /// «Скопировать» у цитаты — `CopyQuote`.
  static const IconData contentCopy = Symbols.content_copy_rounded;

  /// Совет «ответ — на электронную почту» в шите инструкции.
  static const IconData mail = Symbols.mail_rounded;

  /// «Обратиться к юристу» — `LawyerButton`.
  static const IconData supportAgent = Symbols.support_agent_rounded;

  /// Telegram в шите юриста.
  static const IconData send = Symbols.send_rounded;

  /// Max в шите юриста.
  static const IconData chat = Symbols.chat_rounded;

  /// Таблица СЗП Росстата — `SiteRow`.
  static const IconData tableChart = Symbols.table_chart_rounded;

  /// Предупреждение `AlertCard` tone neutral — «Досудебный этап не пройден».
  static const IconData warning = Symbols.warning_rounded;

  /// PDF-инструкция клиента — `GuideFileRow` (AG-0047).
  static const IconData pictureAsPdf = Symbols.picture_as_pdf_rounded;

  // --- Служебные ---

  /// Галерея кита в дебаг-меню. В экранах продукта не применяется.
  static const IconData palette = Symbols.palette_rounded;

  /// Обязательное обновление приложения — блок по `426` (D70).
  static const IconData systemUpdate = Symbols.system_update_rounded;

  // --- Пустые состояния ---

  /// Ничего нет.
  static const IconData emptySearch = Symbols.search_off_rounded;

  /// Нет связи.
  static const IconData emptyOffline = Symbols.wifi_off_rounded;

  /// Под фильтры ничего не подошло. В alimentgo не используется (SPEC §4):
  /// нужен варианту `EmptyState` вне SPEC.
  static const IconData emptyFilters = Symbols.filter_alt_off_rounded;
}
