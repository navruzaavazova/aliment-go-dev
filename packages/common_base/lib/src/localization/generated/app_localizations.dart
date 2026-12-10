import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ru')];

  /// Кнопка повторной попытки после ошибки.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get commonRetry;

  /// Тост при отсутствии сети или таймауте запроса (Toast neutral). Введённое на экране не теряется. Текст — пакет дизайна AG-0006, SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Нет сети. Проверьте подключение'**
  String get commonNoConnection;

  /// Вход S1.1 для гостя (D51): вторая кнопка стены аккаунта S5-guest, S0 и заглушки S2. Место и вид на S0 и S2 — ⏳ дизайнер.
  ///
  /// In ru, this message translates to:
  /// **'У меня уже есть аккаунт'**
  String get commonHaveAccount;

  /// Тост общей ошибки: 5xx, нечитаемый ответ, неизвестный сбой.
  ///
  /// In ru, this message translates to:
  /// **'Что-то пошло не так. Попробуйте ещё раз'**
  String get commonSomethingWentWrong;

  /// Подпись для скринридера: кнопка возврата в шапке экрана (ScreenHeader).
  ///
  /// In ru, this message translates to:
  /// **'Назад'**
  String get kitA11yBack;

  /// Подпись для скринридера: закрыть модальный экран (ScreenHeader modal).
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get kitA11yClose;

  /// Подпись для скринридера: скрытое поле ввода кода за ячейками OtpField. Код приходит на почту.
  ///
  /// In ru, this message translates to:
  /// **'Код подтверждения'**
  String get kitA11yOtpCode;

  /// Подпись для скринридера: крестик снятия чипа FilterPill.
  ///
  /// In ru, this message translates to:
  /// **'Убрать фильтр'**
  String get kitA11yRemoveFilter;

  /// Подпись для скринридера после названия требования в RuleChips (правила пароля): требование выполнено. Галку на пилюле скринридер не видит.
  ///
  /// In ru, this message translates to:
  /// **'выполнено'**
  String get kitA11yRuleMet;

  /// Подпись для скринридера после названия требования в RuleChips (правила пароля): требование ещё не выполнено.
  ///
  /// In ru, this message translates to:
  /// **'не выполнено'**
  String get kitA11yRuleNotMet;

  /// UnknownAnswerField: ссылка справа от необязательного поля — человек не знает ответа, поле уходит в факты как «неизвестно». В том же состоянии — приглушённый текст в самом поле.
  ///
  /// In ru, this message translates to:
  /// **'Не знаю'**
  String get kitUnknown;

  /// UnknownAnswerField: ссылка, которая снимает «Не знаю» и возвращает поле для ввода.
  ///
  /// In ru, this message translates to:
  /// **'Ввести'**
  String get kitUnknownEnter;

  /// DateField: подсказка в пустом поле даты — формат ввода с клавиатуры. ⏳ дизайнеру на сверку (AG-0010).
  ///
  /// In ru, this message translates to:
  /// **'дд.мм.гггг'**
  String get kitDateHint;

  /// AppTextArea: счётчик справа под многострочным полем — сколько введено из предела (S5: «312 / 2000»).
  ///
  /// In ru, this message translates to:
  /// **'{count} / {max}'**
  String kitTextCounter(int count, int max);

  /// QuestionCard (S7): ссылка, которая снимает «Не знаю» с вопроса и возвращает выбор варианта — пара к «Ввести» у UnknownAnswerField. Черновик — ⏳ дизайнер (AG-0014).
  ///
  /// In ru, this message translates to:
  /// **'Выбрать'**
  String get kitUnknownChoose;

  /// DocRow.ready (S8): подпись действия download для скринридера — скачать один документ, минуя S9. Черновик — в макете текста нет (AG-0015).
  ///
  /// In ru, this message translates to:
  /// **'Скачать «{title}»'**
  String kitDocDownload(String title);

  /// DocRow.ready (S8): спиннер вместо download, пока документ скачивается, — подпись для скринридера. Черновик — ⏳ дизайн, макета спиннера нет (AG-0017).
  ///
  /// In ru, this message translates to:
  /// **'Скачивается «{title}»'**
  String kitDocDownloading(String title);

  /// QuestionCard (S7): заголовок карточки — номер вопроса в раунде и формулировка из банка вопросов (SPEC AG-0011 §6).
  ///
  /// In ru, this message translates to:
  /// **'{number} · {question}'**
  String kitQuestionTitle(int number, String question);

  /// QuestionCard (S7): подпись под заголовком вопроса с несколькими ответами (SPEC AG-0011 §6).
  ///
  /// In ru, this message translates to:
  /// **'Можно выбрать несколько'**
  String get kitQuestionMultiHint;

  /// QuestionCard (S7): пояснение у вопроса типа, который приложение пока не показывает (текст, число, дата, период, регион) — единственный ответ «Не знаю». Черновик — ⏳ Q36, дизайнер (AG-0014).
  ///
  /// In ru, this message translates to:
  /// **'Ответ на этот вопрос в приложении пока не ввести. Отметьте «Не знаю» — план учтёт это как допущение'**
  String get kitQuestionUnsupported;

  /// QuestionYearPeriodField (S7): заголовок раскрытия под «Да» — период больничных и вычетов годами (макет AG-0027, D66).
  ///
  /// In ru, this message translates to:
  /// **'Период'**
  String get kitQuestionPeriod;

  /// QuestionYearPeriodField (S7): подпись поля начала периода (макет AG-0027).
  ///
  /// In ru, this message translates to:
  /// **'С года'**
  String get kitQuestionYearFrom;

  /// QuestionYearPeriodField (S7): подпись поля конца периода (макет AG-0027).
  ///
  /// In ru, this message translates to:
  /// **'По год'**
  String get kitQuestionYearTo;

  /// QuestionYearPeriodField (S7, D67): переключатель «по сегодня» — to_year null (ответ клиента 3.5, «с 2022 по сегодняшний день»). Как период долга на S4.4.
  ///
  /// In ru, this message translates to:
  /// **'По сегодня'**
  String get kitQuestionYearToToday;

  /// QuestionYearPeriodField (S7, D67): подсказка в выключенном «По год» при «По сегодня» — как на S4.4.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get kitQuestionYearToday;

  /// QuestionYearPeriodField (S7): подсказка в пустом поле года — четыре цифры (макет AG-0027).
  ///
  /// In ru, this message translates to:
  /// **'ГГГГ'**
  String get kitQuestionYearHint;

  /// QuestionDateField (S7 блока, D74): подпись поля даты под «Да (укажите дату)» и заголовок раскрытия, если банк не дал своего (макет AG-0035, П2). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get kitQuestionDate;

  /// QuestionMonthPeriodField (S7 блока, D74): начало периода «месяц и год» (макет AG-0035, Д-144). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'С месяца'**
  String get kitQuestionMonthFrom;

  /// QuestionMonthPeriodField (S7 блока, D74): конец периода «месяц и год» (макет AG-0035, Д-144). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'По месяц'**
  String get kitQuestionMonthTo;

  /// QuestionMonthPeriodField (S7 блока, D74): подсказка в пустом поле месяца (макет AG-0035, Д-144). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'ММ.ГГГГ'**
  String get kitQuestionMonthHint;

  /// QuestionTextField (S7 блока, D74): поле под «Другое (свободный текст)» (макет AG-0035, П2). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Опишите своими словами'**
  String get kitQuestionTextLabel;

  /// QuestionTextField (S7 блока, D74): подсказка под полем свободного текста — правило 07 кита (макет AG-0035, П2). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Без имён и адресов'**
  String get kitQuestionTextHelper;

  /// BlockRow (шит спецблоков S8, D74, D85): действие у закрытого спецблока — вопросы блока с прежними ответами (макет AG-0035, П1). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Пройти заново'**
  String get kitBlockRestart;

  /// S0: вордмарк на стартовом экране — имя продукта, не переводится.
  ///
  /// In ru, this message translates to:
  /// **'AlimentGo'**
  String get authWordmark;

  /// S0: подпись под вордмарком. В sentence case — капсом её делает экран.
  ///
  /// In ru, this message translates to:
  /// **'Взыскание алиментов'**
  String get authWordmarkCaption;

  /// S0: первая карточка пути на фоне (анкета → ситуация → план). Число шагов — ⏳ дизайнер №30.
  ///
  /// In ru, this message translates to:
  /// **'Анкета — 5 шагов'**
  String get authDisclaimerStepForm;

  /// S0: вторая карточка пути на фоне.
  ///
  /// In ru, this message translates to:
  /// **'Ситуация своими словами'**
  String get authDisclaimerStepSituation;

  /// S0: третья карточка пути на фоне, с галкой.
  ///
  /// In ru, this message translates to:
  /// **'План и документы'**
  String get authDisclaimerStepPlan;

  /// S0: заголовок шита дисклеймера.
  ///
  /// In ru, this message translates to:
  /// **'Прежде чем начать'**
  String get authDisclaimerTitle;

  /// S0: описание под заголовком. Текст клиента дословно, с его написанием «Приложение- помощник» и без точки в конце (Q25, AG-0016). Правка текста — поднять currentDisclaimerVersion.
  ///
  /// In ru, this message translates to:
  /// **'Приложение- помощник для взыскателей алиментов на стадии принудительного взыскания. Пошаговые алгоритмы, готовые документы, контроль пристава'**
  String get authDisclaimerText;

  /// S0: первая обязательная отметка. Текст дисклеймера — ⏳ Q25: в релиз только после утверждения клиентом.
  ///
  /// In ru, this message translates to:
  /// **'Понимаю, что приложение не заменяет юриста'**
  String get authDisclaimerCheckLawyer;

  /// S0: вторая обязательная отметка. Текст дисклеймера — ⏳ Q25: в релиз только после утверждения клиентом. Условие «18 лет, взыскатель» — тоже вопрос клиенту.
  ///
  /// In ru, this message translates to:
  /// **'Мне есть 18 лет, я взыскатель алиментов'**
  String get authDisclaimerCheckAdult;

  /// S0: главная кнопка шита; активна, только когда отмечены обе отметки.
  ///
  /// In ru, this message translates to:
  /// **'Принять и продолжить'**
  String get authDisclaimerAccept;

  /// S0: подпись под кнопкой. Часть authDisclaimerPolicyLink обязана дословно входить в эту строку. Политика и согласие на ПДн — ⏳ Q26.
  ///
  /// In ru, this message translates to:
  /// **'Продолжая, вы соглашаетесь с политикой конфиденциальности'**
  String get authDisclaimerPolicy;

  /// S0: часть подписи authDisclaimerPolicy, которая выглядит ссылкой и ведёт на политику.
  ///
  /// In ru, this message translates to:
  /// **'политикой конфиденциальности'**
  String get authDisclaimerPolicyLink;

  /// S0: тост, если согласие не записалось на устройстве. ⏳ дизайнер №39 — черновик: в пакете дизайна такого состояния нет.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить согласие. Попробуйте ещё раз'**
  String get authDisclaimerNotSaved;

  /// Вход, регистрация, восстановление: подпись поля почты.
  ///
  /// In ru, this message translates to:
  /// **'E-mail'**
  String get authEmailLabel;

  /// Вход и регистрация: подпись поля пароля.
  ///
  /// In ru, this message translates to:
  /// **'Пароль'**
  String get authPasswordLabel;

  /// Ошибка под полем почты, когда адрес не распознан (SPEC §5).
  ///
  /// In ru, this message translates to:
  /// **'Проверьте адрес: в нём нет символа @ или домена'**
  String get authEmailInvalid;

  /// S1.1: заголовок шапки и первого блока экрана.
  ///
  /// In ru, this message translates to:
  /// **'Вход'**
  String get authLoginTitle;

  /// S1.1: подзаголовок шапки.
  ///
  /// In ru, this message translates to:
  /// **'или создайте аккаунт'**
  String get authLoginHeaderSubtitle;

  /// S1.1: пояснение под заголовком.
  ///
  /// In ru, this message translates to:
  /// **'Дела и документы хранятся в вашем аккаунте — на новом телефоне ничего не потеряется.'**
  String get authLoginSubtitle;

  /// S1.1: ссылка справа под полями, ведёт на восстановление пароля.
  ///
  /// In ru, this message translates to:
  /// **'Забыли пароль?'**
  String get authLoginForgotPassword;

  /// S1.1-e: та же ссылка после ошибки пароля.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить пароль'**
  String get authLoginRestorePassword;

  /// S1.1: главная кнопка.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get authLoginSubmit;

  /// S1.1: вторичная кнопка, ведёт на регистрацию. После ошибки пароля скрывается.
  ///
  /// In ru, this message translates to:
  /// **'Создать аккаунт'**
  String get authLoginCreateAccount;

  /// S1.1-e: ошибка под полем пароля при неверной паре почта/пароль (SPEC §5).
  ///
  /// In ru, this message translates to:
  /// **'Неверный пароль. Проверьте раскладку или восстановите пароль'**
  String get authLoginInvalidCredentials;

  /// S1.1: тост, если сервер не ответил (SPEC §5).
  ///
  /// In ru, this message translates to:
  /// **'Не удалось войти. Попробуйте ещё раз'**
  String get authLoginServerError;

  /// S1.2 и S1.3: заголовок шапки.
  ///
  /// In ru, this message translates to:
  /// **'Регистрация'**
  String get authRegisterHeaderTitle;

  /// S1.2 и S1.3: подзаголовок шапки. Для S1.3 — ⏳ дизайнер №6.
  ///
  /// In ru, this message translates to:
  /// **'Шаг 1 · почта и пароль'**
  String get authRegisterHeaderSubtitle;

  /// S1.2: заголовок экрана.
  ///
  /// In ru, this message translates to:
  /// **'Создать аккаунт'**
  String get authRegisterTitle;

  /// S1.2: пояснение под заголовком.
  ///
  /// In ru, this message translates to:
  /// **'Понадобится только почта. Имя, адрес и данные дела спросим позже — в анкете.'**
  String get authRegisterSubtitle;

  /// S1.2: требование к паролю в пилюле. В sentence case — капсом его делает пилюля.
  ///
  /// In ru, this message translates to:
  /// **'От 8 символов'**
  String get authPasswordRuleLength;

  /// S1.2: требование к паролю в пилюле.
  ///
  /// In ru, this message translates to:
  /// **'Есть цифра'**
  String get authPasswordRuleDigit;

  /// S1.2: необязательное требование к паролю в пилюле.
  ///
  /// In ru, this message translates to:
  /// **'Желательно — заглавная'**
  String get authPasswordRuleCapital;

  /// S1.2: ошибка под полем пароля, если символов больше предела контракта (128). ⏳ дизайнер №41 — черновик: в пакете дизайна такого состояния нет.
  ///
  /// In ru, this message translates to:
  /// **'Пароль длиннее 128 символов. Сократите его'**
  String get authPasswordTooLong;

  /// S1.2: обязательная отметка согласия. Текст и число отметок — ⏳ Q26.
  ///
  /// In ru, this message translates to:
  /// **'Согласен с политикой и обработкой данных'**
  String get authRegisterPolicyConsent;

  /// S1.2: часть authRegisterPolicyConsent, которая выглядит ссылкой и открывает политику (D71). Обязана дословно входить в эту строку.
  ///
  /// In ru, this message translates to:
  /// **'политикой'**
  String get authRegisterPolicyConsentLink;

  /// Политика (AG-0032 SPEC §6): заголовок шапки. Экран открывается с S0, S1.2 и S11.
  ///
  /// In ru, this message translates to:
  /// **'Политика конфиденциальности'**
  String get policyTitle;

  /// Политика: подзаголовок шапки. date — «1 октября 2026», дата редакции рядом с версией согласия S0.
  ///
  /// In ru, this message translates to:
  /// **'редакция от {date}'**
  String policyEdition(String date);

  /// Политика: заголовок раздела. ⏳ Q26: каркас из макета AG-0032, финальный текст — от клиента; в релиз не идёт.
  ///
  /// In ru, this message translates to:
  /// **'Какие данные мы получаем'**
  String get policyDataTitle;

  /// Политика: абзац раздела «Какие данные мы получаем». ⏳ Q26: каркас из макета AG-0032, финальный текст — от клиента; в релиз не идёт.
  ///
  /// In ru, this message translates to:
  /// **'Почту для входа, ответы анкеты и описание ситуации: данные о вас, должнике и детях, сведения об исполнительном производстве.'**
  String get policyDataText;

  /// Политика: заголовок раздела. ⏳ Q26: каркас из макета AG-0032, финальный текст — от клиента; в релиз не идёт.
  ///
  /// In ru, this message translates to:
  /// **'Зачем'**
  String get policyPurposeTitle;

  /// Политика: абзац раздела «Зачем». ⏳ Q26: каркас из макета AG-0032, финальный текст — от клиента; в релиз не идёт.
  ///
  /// In ru, this message translates to:
  /// **'Чтобы составить план действий, заполнить документы и считать сроки по подачам.'**
  String get policyPurposeText;

  /// Политика: заголовок раздела. ⏳ Q26: каркас из макета AG-0032, финальный текст — от клиента; в релиз не идёт.
  ///
  /// In ru, this message translates to:
  /// **'Где хранятся'**
  String get policyStorageTitle;

  /// Политика: абзац раздела «Где хранятся». ⏳ Q26: каркас из макета AG-0032, финальный текст — от клиента; в релиз не идёт.
  ///
  /// In ru, this message translates to:
  /// **'В вашем аккаунте на сервере. На телефоне — список дел для работы без сети и анкета, пока она не отправлена.'**
  String get policyStorageText;

  /// Политика: заголовок раздела. ⏳ Q26: каркас из макета AG-0032, финальный текст — от клиента; в релиз не идёт.
  ///
  /// In ru, this message translates to:
  /// **'Как удалить'**
  String get policyDeletionTitle;

  /// Политика: абзац раздела «Как удалить». ⏳ Q26: каркас из макета AG-0032, финальный текст — от клиента; в релиз не идёт. Срок уничтожения — ⏳ Q66.
  ///
  /// In ru, this message translates to:
  /// **'Профиль → «Удалить аккаунт и данные». Аккаунт и все дела удаляются сразу.'**
  String get policyDeletionText;

  /// Политика: заголовок раздела. ⏳ Q26: каркас из макета AG-0032, финальный текст — от клиента; в релиз не идёт.
  ///
  /// In ru, this message translates to:
  /// **'Контакты'**
  String get policyContactsTitle;

  /// Политика: абзац раздела «Контакты». ⏳ Q26: каркас из макета AG-0032, финальный текст — от клиента; в релиз не идёт. Реквизиты оператора ПДн — Q26 (2).
  ///
  /// In ru, this message translates to:
  /// **'Вопросы об обработке данных — на почту оператора.'**
  String get policyContactsText;

  /// S1.2: баннер (замок) — зачем почта.
  ///
  /// In ru, this message translates to:
  /// **'Почта нужна для входа и уведомлений о сроках. Рассылок не будет.'**
  String get authRegisterWhyEmail;

  /// S1.2: главная кнопка в липкой панели.
  ///
  /// In ru, this message translates to:
  /// **'Создать аккаунт'**
  String get authRegisterSubmit;

  /// S1.2: подпись под кнопкой. Часть authRegisterHaveAccountLink обязана дословно входить в эту строку.
  ///
  /// In ru, this message translates to:
  /// **'Уже есть аккаунт? Войти'**
  String get authRegisterHaveAccount;

  /// S1.2: часть подписи authRegisterHaveAccount, которая выглядит ссылкой и возвращает на вход.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get authRegisterHaveAccountLink;

  /// S1.2: ошибка под полем почты, если аккаунт уже есть (SPEC §5).
  ///
  /// In ru, this message translates to:
  /// **'На эту почту уже есть аккаунт. Войдите или восстановите пароль'**
  String get authRegisterEmailTaken;

  /// S1.2: тост, если сервер не ответил. ⏳ дизайнер №20 — черновик в формате SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось создать аккаунт. Попробуйте ещё раз'**
  String get authRegisterServerError;

  /// S1.3: заголовок экрана.
  ///
  /// In ru, this message translates to:
  /// **'Введите код из письма'**
  String get authVerifyTitle;

  /// S1.3: пояснение; адрес экран выделяет начертанием.
  ///
  /// In ru, this message translates to:
  /// **'Отправили шестизначный код на {email}.'**
  String authVerifySubtitle(String email);

  /// S1.3: отсчёт до повтора кода, раз в секунду; S1.5 — до повторной ссылки. time — мм:сс.
  ///
  /// In ru, this message translates to:
  /// **'Отправить снова можно через {time}'**
  String authVerifyResendIn(String time);

  /// S1.3: ссылка (или кнопка после ошибки) повторной отправки кода.
  ///
  /// In ru, this message translates to:
  /// **'Отправить код повторно'**
  String get authVerifyResend;

  /// S1.3-e: ошибка под полем кода (SPEC §5).
  ///
  /// In ru, this message translates to:
  /// **'Код не подошёл. Проверьте последнее письмо — предыдущие коды уже не действуют'**
  String get authVerifyCodeInvalid;

  /// S1.3: ошибка под полем кода, если срок кода истёк. ⏳ дизайнер №24 — черновик из нашего предложения.
  ///
  /// In ru, this message translates to:
  /// **'Код устарел. Запросите новый'**
  String get authVerifyCodeExpired;

  /// S1.3: блокировка после неверных попыток; minutes — сколько осталось, с сервера. ⏳ дизайнер №2 — черновик: текст SPEC с подстановкой вместо «15 минут».
  ///
  /// In ru, this message translates to:
  /// **'Слишком много попыток. Новый код можно запросить через {minutes} мин'**
  String authVerifyCodeLocked(int minutes);

  /// S1.3: главная кнопка в липкой панели.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердить'**
  String get authVerifySubmit;

  /// S1.3: тост, если сервер не ответил при проверке кода. ⏳ дизайнер №27 — черновик в формате SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось проверить код. Попробуйте ещё раз'**
  String get authVerifyServerError;

  /// S1.3: тост, если сервер не ответил при повторной отправке кода. ⏳ дизайнер №27 — черновик в формате SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось отправить код. Попробуйте ещё раз'**
  String get authResendServerError;

  /// S1.4: заголовок.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт готов'**
  String get authCreatedTitle;

  /// S1.4: что будет дальше. Состав анкеты — ⏳ дизайнер №30.
  ///
  /// In ru, this message translates to:
  /// **'Дальше — короткая анкета: стороны, дети, исполнительный документ, производство. Займёт около семи минут, прерваться можно в любой момент.'**
  String get authCreatedText;

  /// S1.4: заголовок карточки. В sentence case — капсом его делает карточка.
  ///
  /// In ru, this message translates to:
  /// **'Понадобится под рукой'**
  String get authCreatedRequirementsTitle;

  /// S1.4: строка карточки «понадобится».
  ///
  /// In ru, this message translates to:
  /// **'Исполнительный лист или судебный приказ'**
  String get authCreatedRequirementWrit;

  /// S1.4: строка карточки «понадобится».
  ///
  /// In ru, this message translates to:
  /// **'ФИО и дата рождения должника'**
  String get authCreatedRequirementDebtor;

  /// S1.4: строка карточки «понадобится».
  ///
  /// In ru, this message translates to:
  /// **'Номер производства, если оно возбуждено'**
  String get authCreatedRequirementCase;

  /// S1.4: главная кнопка, ведёт в анкету.
  ///
  /// In ru, this message translates to:
  /// **'Заполнить анкету'**
  String get authCreatedStart;

  /// S1.4: подпись под кнопкой.
  ///
  /// In ru, this message translates to:
  /// **'Документов под рукой нет? Начните — поля можно заполнить позже'**
  String get authCreatedHint;

  /// S1.5: заголовок шапки.
  ///
  /// In ru, this message translates to:
  /// **'Восстановление'**
  String get authResetHeaderTitle;

  /// S1.5: подзаголовок шапки. ⏳ дизайнер №4: по ссылке меняют пароль, а не входят.
  ///
  /// In ru, this message translates to:
  /// **'Вход по ссылке из письма'**
  String get authResetHeaderSubtitle;

  /// S1.5: заголовок экрана.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить пароль'**
  String get authResetTitle;

  /// S1.5: пояснение под заголовком.
  ///
  /// In ru, this message translates to:
  /// **'Пришлём ссылку для нового пароля. Ссылка действует час и открывается один раз.'**
  String get authResetSubtitle;

  /// S1.5: главная кнопка в липкой панели.
  ///
  /// In ru, this message translates to:
  /// **'Отправить ссылку'**
  String get authResetSubmit;

  /// S1.5: тост, если сервер не ответил. ⏳ дизайнер №34 — черновик в формате SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось отправить ссылку. Попробуйте ещё раз'**
  String get authResetServerError;

  /// S1.5-ok: заголовок диалога.
  ///
  /// In ru, this message translates to:
  /// **'Ссылка отправлена'**
  String get authLinkSentTitle;

  /// S1.5-ok: текст диалога.
  ///
  /// In ru, this message translates to:
  /// **'Письмо ушло на {email}. Ссылка действует час. Не пришло за пять минут — проверьте «Спам».'**
  String authLinkSentText(String email);

  /// S1.5-ok: кнопка диалога, возвращает на вход.
  ///
  /// In ru, this message translates to:
  /// **'Перейти ко входу'**
  String get authLinkSentAction;

  /// S1.5-err: заголовок диалога. Тот же диалог — когда не ушло письмо с кодом при регистрации, повторе кода и входе в неподтверждённый аккаунт (⏳ дизайнер №38).
  ///
  /// In ru, this message translates to:
  /// **'Письмо не отправилось'**
  String get authMailFailedTitle;

  /// S1.5-err: текст диалога.
  ///
  /// In ru, this message translates to:
  /// **'Сервис почты не ответил. Аккаунт в порядке — попробуйте ещё раз через минуту.'**
  String get authMailFailedText;

  /// S1.5-err: кнопка диалога — закрыть диалог и остаться на экране.
  ///
  /// In ru, this message translates to:
  /// **'Попробовать ещё раз'**
  String get authMailFailedRetry;

  /// S1.5-err: ссылка под кнопкой диалога — вернуться на вход.
  ///
  /// In ru, this message translates to:
  /// **'Вернуться ко входу'**
  String get authMailFailedBack;

  /// Подзаголовок шапки на шагах анкеты S4.1–S4.5 (SPEC §3).
  ///
  /// In ru, this message translates to:
  /// **'Анкета · шаг {step} из {total}'**
  String intakeStepSubtitle(int step, int total);

  /// Главная кнопка шагов анкеты S4.1–S4.4 в липкой панели: проверить шаг, сохранить черновик и перейти к следующему.
  ///
  /// In ru, this message translates to:
  /// **'Дальше'**
  String get intakeNext;

  /// Тост на шаге анкеты: черновик не записался на устройстве, шаг не пройден (SPEC §5).
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить черновик. Проверьте подключение'**
  String get intakeDraftNotSaved;

  /// Заголовок диалога: дело, которое заполняется в анкете, удалили на другом устройстве. Анкета закрывается. ⏳ дизайнеру на сверку (AG-0010).
  ///
  /// In ru, this message translates to:
  /// **'Дело удалено'**
  String get intakeCaseGoneTitle;

  /// Текст диалога «Дело удалено». ⏳ дизайнеру на сверку (AG-0010).
  ///
  /// In ru, this message translates to:
  /// **'Его удалили на другом устройстве. Заполненные данные анкеты не сохранились.'**
  String get intakeCaseGoneText;

  /// Единственная кнопка диалога «Дело удалено» — закрыть его и выйти из анкеты на список дел.
  ///
  /// In ru, this message translates to:
  /// **'Понятно'**
  String get intakeCaseGoneAction;

  /// Ошибка под пустым полем ФИО на шагах анкеты — взыскатель, должник, ребёнок (SPEC §5).
  ///
  /// In ru, this message translates to:
  /// **'Без ФИО документ не примут'**
  String get intakeErrorFullNameMissing;

  /// Ошибка под пустым адресом для корреспонденции взыскателя, S4.1 (SPEC §5).
  ///
  /// In ru, this message translates to:
  /// **'Сюда придёт ответ пристава'**
  String get intakeErrorCorrespondenceAddressMissing;

  /// Ошибка под пустым обязательным полем мужского рода: адрес регистрации должника (S4.1), «кем выдан» исполнительный документ (S4.3). SPEC §5 и анализ AG-0010.
  ///
  /// In ru, this message translates to:
  /// **'Нужен для шапки заявления'**
  String get intakeErrorNeededForHeader;

  /// Ошибка под пустой датой исполнительного документа, S4.3. Утверждена в анализе AG-0010, ⏳ дизайнеру на сверку.
  ///
  /// In ru, this message translates to:
  /// **'Нужна для шапки заявления'**
  String get intakeErrorDateNeededForHeader;

  /// Ошибка под полем даты: дата недописана (12.0) или такой нет (31.02.2024). Утверждена в анализе AG-0010, ⏳ дизайнеру на сверку.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте дату: такой нет'**
  String get intakeErrorDateInvalid;

  /// Ошибка под датой в будущем: дата документа, рождения должника, производства (SPEC §5).
  ///
  /// In ru, this message translates to:
  /// **'Дата не может быть позже сегодняшней'**
  String get intakeErrorDateInFuture;

  /// Ошибка под пустой датой рождения ребёнка, S4.2. Утверждена в анализе AG-0010, ⏳ дизайнеру на сверку.
  ///
  /// In ru, this message translates to:
  /// **'Нужна, чтобы посчитать долю'**
  String get intakeErrorChildBirthDateMissing;

  /// Ошибка под датой рождения ребёнка в будущем, S4.2 (SPEC §5).
  ///
  /// In ru, this message translates to:
  /// **'Проверьте дату: она позже сегодняшней'**
  String get intakeErrorChildBirthDateInFuture;

  /// Ошибка на S4.2, когда в списке нет ни одного ребёнка (SPEC §5).
  ///
  /// In ru, this message translates to:
  /// **'Добавьте хотя бы одного ребёнка — на него взыскиваются алименты'**
  String get intakeErrorNoChildren;

  /// Ошибка на S4.3: не выбран вид назначения алиментов или его размер (SPEC §5).
  ///
  /// In ru, this message translates to:
  /// **'Выберите долю или укажите сумму — без этого не посчитать долг'**
  String get intakeErrorSizeMissing;

  /// Ошибка под суммой, в которой есть не только цифры: твёрдая сумма (S4.3), долг (S4.4). SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Только цифры, без копеек'**
  String get intakeErrorAmountNotNumber;

  /// S4.4: пустая сумма долга по «Дальше» — сумма обязательна (ответ клиента 17). Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0024).
  ///
  /// In ru, this message translates to:
  /// **'Укажите сумму, можно примерную'**
  String get intakeErrorDebtAmountRequired;

  /// S4.4: период долга — «По» или «По сегодня» есть, «С» пусто. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0024).
  ///
  /// In ru, this message translates to:
  /// **'Укажите, с какой даты долг'**
  String get intakeErrorPeriodFromMissing;

  /// S4.4: период долга — «С» есть, «По» пусто и «По сегодня» выключено. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0024).
  ///
  /// In ru, this message translates to:
  /// **'Укажите дату или включите «По сегодня»'**
  String get intakeErrorPeriodToMissing;

  /// S4.4: период долга перевёрнут. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0024).
  ///
  /// In ru, this message translates to:
  /// **'Дата «По» не может быть раньше «С»'**
  String get intakeErrorPeriodOrder;

  /// Подпись поля ФИО: взыскатель и должник на S4.1, ребёнок на S4.2.
  ///
  /// In ru, this message translates to:
  /// **'ФИО'**
  String get intakeFullNameLabel;

  /// Подпись поля даты рождения: должник на S4.1, ребёнок на S4.2.
  ///
  /// In ru, this message translates to:
  /// **'Дата рождения'**
  String get intakeBirthDateLabel;

  /// S4.1: заголовок шапки шага.
  ///
  /// In ru, this message translates to:
  /// **'Стороны'**
  String get intakePartiesTitle;

  /// S4.1: заголовок группы полей взыскателя. В sentence case — капсом его делает SectionCaps.
  ///
  /// In ru, this message translates to:
  /// **'Взыскатель — вы'**
  String get intakePartiesCreditorCaps;

  /// S4.1: заголовок группы полей должника. В sentence case — капсом его делает SectionCaps.
  ///
  /// In ru, this message translates to:
  /// **'Должник'**
  String get intakePartiesDebtorCaps;

  /// S4.1: подпись поля адреса взыскателя, куда пристав пришлёт ответ.
  ///
  /// In ru, this message translates to:
  /// **'Адрес для корреспонденции'**
  String get intakePartiesCorrespondenceAddressLabel;

  /// S4.1: подпись поля телефона взыскателя.
  ///
  /// In ru, this message translates to:
  /// **'Телефон'**
  String get intakePartiesPhoneLabel;

  /// S4.1: подпись поля почты взыскателя.
  ///
  /// In ru, this message translates to:
  /// **'E-mail'**
  String get intakePartiesEmailLabel;

  /// S4.1: подпись поля адреса регистрации должника.
  ///
  /// In ru, this message translates to:
  /// **'Адрес регистрации'**
  String get intakePartiesRegistrationAddressLabel;

  /// S4.1: подсказка в пустом поле адреса регистрации должника.
  ///
  /// In ru, this message translates to:
  /// **'Город, улица, дом'**
  String get intakePartiesRegistrationAddressHint;

  /// S4.1: подпись необязательного поля фактического адреса должника, рядом ссылка «Не знаю».
  ///
  /// In ru, this message translates to:
  /// **'Фактический адрес · необязательно'**
  String get intakePartiesActualAddressLabel;

  /// S4.1: подсказка в пустом поле фактического адреса должника.
  ///
  /// In ru, this message translates to:
  /// **'Если известен'**
  String get intakePartiesActualAddressHint;

  /// S4.2: заголовок шапки шага.
  ///
  /// In ru, this message translates to:
  /// **'Дети'**
  String get intakeChildrenTitle;

  /// S4.2: вступление над карточками детей.
  ///
  /// In ru, this message translates to:
  /// **'Алименты взыскиваются на каждого ребёнка — от их количества и возраста зависит доля и набор документов.'**
  String get intakeChildrenIntro;

  /// S4.2: пилюля в карточке ребёнка — номер по порядку ввода. В sentence case — капсом её делает StatusPill.
  ///
  /// In ru, this message translates to:
  /// **'Ребёнок {number}'**
  String intakeChildNumber(int number);

  /// S4.2: строка возраста под полями ребёнка младше года — «0 лет» читается как ошибка. ⏳ дизайнеру на сверку, формулировка — клиенту (AG-0010).
  ///
  /// In ru, this message translates to:
  /// **'меньше года · несовершеннолетний'**
  String get intakeChildAgeInfant;

  /// S4.2: строка возраста под полями несовершеннолетнего ребёнка (SPEC §3): «8 лет · несовершеннолетний».
  ///
  /// In ru, this message translates to:
  /// **'{years, plural, one{{years} год} few{{years} года} many{{years} лет} other{{years} года}} · несовершеннолетний'**
  String intakeChildAgeMinor(int years);

  /// S4.2: строка возраста ребёнка, которому исполнилось 18 (SPEC §3): «18 лет · взыскивается только долг за прошлые годы».
  ///
  /// In ru, this message translates to:
  /// **'{years, plural, one{{years} год} few{{years} года} many{{years} лет} other{{years} года}} · взыскивается только долг за прошлые годы'**
  String intakeChildAgeAdult(int years);

  /// S4.2: строка под списком детей — доля по закону от числа несовершеннолетних (1/4, 1/3, 1/2). Только подсказка, в факты не пишется. ⏳ дизайнеру на сверку, формулировка — клиенту (AG-0010).
  ///
  /// In ru, this message translates to:
  /// **'Доля по закону — {share}'**
  String intakeChildrenLegalShare(String share);

  /// S4.2: кнопка под списком — новая пустая карточка ребёнка.
  ///
  /// In ru, this message translates to:
  /// **'Добавить ребёнка'**
  String get intakeChildrenAdd;

  /// Подпись для скринридера: корзина в карточке ребёнка на S4.2, номер — как на пилюле.
  ///
  /// In ru, this message translates to:
  /// **'Удалить ребёнка {number}'**
  String intakeA11yRemoveChild(int number);

  /// S4.3: заголовок шапки шага.
  ///
  /// In ru, this message translates to:
  /// **'Исполнительный документ'**
  String get intakeWritTitle;

  /// S4.3: заголовок группы над выбором вида документа. В sentence case — капсом его делает SectionCaps.
  ///
  /// In ru, this message translates to:
  /// **'Что у вас на руках'**
  String get intakeWritTypeCaps;

  /// S4.3: первая вкладка вида документа. Сопоставление с контрактом — ⏳ Q28.
  ///
  /// In ru, this message translates to:
  /// **'Исполнительный лист'**
  String get intakeWritTypeList;

  /// S4.3: вторая вкладка вида документа.
  ///
  /// In ru, this message translates to:
  /// **'Судебный приказ'**
  String get intakeWritTypeOrder;

  /// S4.3: подпись поля — суд, выдавший документ.
  ///
  /// In ru, this message translates to:
  /// **'Кем выдан'**
  String get intakeWritIssuedByLabel;

  /// S4.3: подпись поля даты исполнительного документа.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get intakeWritDateLabel;

  /// S4.3: подпись поля номера исполнительного документа.
  ///
  /// In ru, this message translates to:
  /// **'Номер'**
  String get intakeWritNumberLabel;

  /// S4.3: заголовок группы над видом назначения алиментов. В sentence case — капсом его делает SectionCaps.
  ///
  /// In ru, this message translates to:
  /// **'Алименты назначены'**
  String get intakeWritKindCaps;

  /// S4.3: строка вида назначения — доля от дохода; значение доли — в чипах ниже, в строке не дублируется (SPEC §7.2).
  ///
  /// In ru, this message translates to:
  /// **'В долях от дохода'**
  String get intakeWritKindShare;

  /// S4.3: строка вида назначения — твёрдая сумма в месяц.
  ///
  /// In ru, this message translates to:
  /// **'В твёрдой сумме'**
  String get intakeWritKindFixed;

  /// S4.3: строка вида назначения — доли и твёрдая сумма вместе (⏳ Q29).
  ///
  /// In ru, this message translates to:
  /// **'Смешанно: доли и твёрдая сумма'**
  String get intakeWritKindMixed;

  /// S4.3: подпись поля твёрдой суммы алиментов, целые рубли (SPEC §3).
  ///
  /// In ru, this message translates to:
  /// **'Сумма в месяц, ₽'**
  String get intakeWritFixedAmountLabel;

  /// S4.3: подпись необязательного поля даты начала взыскания твёрдой суммы. Поля нет в макете — подпись по правилу design.md §4, ⏳ дизайнеру на сверку (AG-0010).
  ///
  /// In ru, this message translates to:
  /// **'Дата начала взыскания · необязательно'**
  String get intakeWritFixedSinceLabel;

  /// S4.4: заголовок шапки шага.
  ///
  /// In ru, this message translates to:
  /// **'Производство и долг'**
  String get intakeEnforcementTitle;

  /// S4.4: вкладка статуса исполнительного производства — производство возбуждено.
  ///
  /// In ru, this message translates to:
  /// **'Возбуждено'**
  String get intakeEnforcementStatusActive;

  /// S4.4: вкладка статуса — производство не возбуждено.
  ///
  /// In ru, this message translates to:
  /// **'Не возбуждено'**
  String get intakeEnforcementStatusNotOpened;

  /// S4.4: вкладка статуса — производство окончено.
  ///
  /// In ru, this message translates to:
  /// **'Окончено'**
  String get intakeEnforcementStatusClosed;

  /// S4.4: подпись поля номера исполнительного производства.
  ///
  /// In ru, this message translates to:
  /// **'Номер ИП'**
  String get intakeEnforcementNumberLabel;

  /// S4.4: подпись поля даты возбуждения производства — в паре с номером ИП.
  ///
  /// In ru, this message translates to:
  /// **'Возбуждено'**
  String get intakeEnforcementOpenedAtLabel;

  /// S4.4: подпись поля даты окончания производства — при статусе «Окончено». Поля нет в макете — подпись по образцу «Возбуждено», ⏳ дизайнеру на сверку (AG-0010).
  ///
  /// In ru, this message translates to:
  /// **'Окончено'**
  String get intakeEnforcementClosedAtLabel;

  /// S4.4: подпись необязательного поля названия ОСП — ручной ввод, пока нет справочника (Q13, D55, AG-0016). Черновик — ⏳ дизайнер.
  ///
  /// In ru, this message translates to:
  /// **'Название отдела'**
  String get intakeEnforcementOspNameLabel;

  /// S4.4: подпись необязательного поля адреса ОСП — ручной ввод, пока нет справочника (Q13, D55, AG-0016). Черновик — ⏳ дизайнер.
  ///
  /// In ru, this message translates to:
  /// **'Адрес отдела'**
  String get intakeEnforcementOspAddressLabel;

  /// S4.4: подпись поля ФИО пристава-исполнителя.
  ///
  /// In ru, this message translates to:
  /// **'Пристав'**
  String get intakeEnforcementBailiffLabel;

  /// S4.4: подпись необязательного поля начальника ОСП, рядом ссылка «Не знаю».
  ///
  /// In ru, this message translates to:
  /// **'Начальник ОСП'**
  String get intakeEnforcementOspHeadLabel;

  /// S4.4: заголовок группы полей долга. В sentence case — капсом его делает SectionCaps.
  ///
  /// In ru, this message translates to:
  /// **'Задолженность'**
  String get intakeEnforcementDebtCaps;

  /// S4.4: подпись поля суммы долга, целые рубли.
  ///
  /// In ru, this message translates to:
  /// **'Сумма, ₽'**
  String get intakeEnforcementDebtAmountLabel;

  /// S4.4: вкладка рядом с суммой долга — сумма точная.
  ///
  /// In ru, this message translates to:
  /// **'Точная'**
  String get intakeEnforcementDebtExact;

  /// S4.4: вкладка рядом с суммой долга — сумма названа примерно; это не ошибка, точную посчитает пристав.
  ///
  /// In ru, this message translates to:
  /// **'Примерная'**
  String get intakeEnforcementDebtApproximate;

  /// S4.4: вопрос над чипами «Да · Нет · Не знаю».
  ///
  /// In ru, this message translates to:
  /// **'Есть постановление о расчёте задолженности?'**
  String get intakeEnforcementCalcOrderQuestion;

  /// S4.4: вопрос над чипами «Да · Нет» при статусе «Возбуждено» и «Окончено» — формулировка клиента. Под ним — ссылка «Проверить в базе ФССП» (AG-0025).
  ///
  /// In ru, this message translates to:
  /// **'Проверяли на сайте ФССП?'**
  String get intakeEnforcementFsspQuestion;

  /// S4.4: ссылка под вопросом «Проверяли на сайте ФССП?» — открывает банк данных исполнительных производств ФССП во внешнем браузере (адрес из инструкции клиента). Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0025).
  ///
  /// In ru, this message translates to:
  /// **'Проверить в базе ФССП'**
  String get intakeEnforcementFsspLink;

  /// S4.4: заголовок группы региона и ОСП. В sentence case — капсом его делает SectionCaps. Макет AG-0024.
  ///
  /// In ru, this message translates to:
  /// **'Отдел судебных приставов'**
  String get intakeEnforcementOspCaps;

  /// S4.4: подпись поля региона — первое поле группы ОСП. Макет AG-0024; обязателен — ответ клиента 3.2 (D67).
  ///
  /// In ru, this message translates to:
  /// **'Регион'**
  String get intakeEnforcementRegionLabel;

  /// S4.4: поле региона, ничего не выбрано. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0024).
  ///
  /// In ru, this message translates to:
  /// **'Выберите регион'**
  String get intakeEnforcementRegionHint;

  /// S4.4: подпись крестика поля региона для скринридера. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0024).
  ///
  /// In ru, this message translates to:
  /// **'Сбросить регион'**
  String get intakeEnforcementRegionClear;

  /// S4.4 (D67): регион не выбран — обязателен по ответу клиента 3.2. Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Выберите регион'**
  String get intakeErrorRegionMissing;

  /// S4.4 (D67): мини-инструкция у полей ОСП под регионом — текст письма от 14.10.2026 (п. 3.2), одобрен клиентом.
  ///
  /// In ru, this message translates to:
  /// **'Откройте сайт управления ФССП вашего региона (адрес заканчивается на fssp.gov.ru). Меню → «Руководство» → руководство структурных подразделений: название отдела и ФИО начальника. Меню → «Контакты»: адрес и индекс отдела.'**
  String get intakeEnforcementOspBanner;

  /// S4.4 (D67): действие плашки ОСП — сайт управления ФССП выбранного региона во внешнем браузере; без региона кнопки нет. Как «Открыть сайт» на S9, черновик ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Открыть сайт'**
  String get intakeEnforcementOspOpenSite;

  /// S4.4: подпись пары дат периода долга под суммой. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0024). Формат периода — ⏳ К13.
  ///
  /// In ru, this message translates to:
  /// **'Период задолженности · необязательно'**
  String get intakeEnforcementDebtPeriodLabel;

  /// S4.4: подпись даты начала периода долга. Макет AG-0024.
  ///
  /// In ru, this message translates to:
  /// **'С'**
  String get intakeEnforcementDebtPeriodFromLabel;

  /// S4.4: подпись даты конца периода долга. Макет AG-0024.
  ///
  /// In ru, this message translates to:
  /// **'По'**
  String get intakeEnforcementDebtPeriodToLabel;

  /// S4.4: подпись переключателя «по сегодня» под периодом долга; включён — поле «По» выключено. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0024).
  ///
  /// In ru, this message translates to:
  /// **'По сегодня'**
  String get intakeEnforcementDebtPeriodToToday;

  /// S4.4: подсказка в выключенном поле «По», когда включено «По сегодня». Макет AG-0024.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get intakeEnforcementDebtPeriodTodayHint;

  /// S4.4: зависимый вопрос при «есть постановление о расчёте» = «Да». Макет AG-0024.
  ///
  /// In ru, this message translates to:
  /// **'Дата постановления о расчёте'**
  String get intakeEnforcementCalcDateQuestion;

  /// S4.4: подпись поля даты постановления о расчёте. Макет AG-0024.
  ///
  /// In ru, this message translates to:
  /// **'Дата · необязательно'**
  String get intakeEnforcementCalcDateLabel;

  /// S4.4: зависимый вопрос при «есть постановление о расчёте» = «Нет» или «Не знаю», чипы «Да · Нет» — формулировка клиента (группа 1, №6).
  ///
  /// In ru, this message translates to:
  /// **'Запрашивали помесячный расчёт?'**
  String get intakeEnforcementCalcRequestedQuestion;

  /// Шаг статуса: вопрос под иллюстрацией (StepHero). Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Что с исполнительным производством?'**
  String get intakeStatusQuestion;

  /// Шаг статуса: пояснение под вопросом. Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'От ответа зависят следующие вопросы анкеты. Не уверены — проверьте дело в базе ФССП по ссылке ниже.'**
  String get intakeStatusExplanation;

  /// Заголовок шага статуса — первый шаг анкеты; название из отзыва клиента 02.11. Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Исполнительное производство'**
  String get intakeStatusTitle;

  /// Шаг статуса: ссылка на банк данных исполнительных производств, адрес из инструкции клиента (AG-0034).
  ///
  /// In ru, this message translates to:
  /// **'Проверить в базе ФССП'**
  String get intakeStatusFsspLink;

  /// Шаг статуса: «Дальше» без выбора. Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Выберите, что с производством'**
  String get intakeErrorStatusMissing;

  /// Диалог смены статуса в заполненной анкете. Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Сменить статус производства?'**
  String get intakeStatusChangeTitle;

  /// Диалог смены статуса: что сотрётся (D47) — общей фразой, без перечня: состав зависит от перехода (ревью AG-0034). Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Ответы, которые к новому статусу не относятся, сотрутся.'**
  String get intakeStatusChangeText;

  /// Диалог смены статуса: подтверждение. Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Сменить'**
  String get intakeStatusChangeAction;

  /// Диалог смены статуса: отмена — статус прежний.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get intakeStatusChangeCancel;

  /// Заголовок S4.4 при «Не возбуждено». Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Подача листа'**
  String get intakeWritDeliveryTitle;

  /// Шаг статуса при «Не возбуждено»: вопрос раскрытием под чипами статуса (вариант А, AG-0048, D84). Документ клиента от 30.10.2026, вкладка «Не возбуждено».
  ///
  /// In ru, this message translates to:
  /// **'Вы уже направляли исполнительный лист в ОСП?'**
  String get intakeWritSentQuestion;

  /// Шаг статуса, вопрос о листе: «да» — маршрут «шаг N из 2» (AG-0048, D84). Документ клиента от 30.10.2026, вкладка «Не возбуждено».
  ///
  /// In ru, this message translates to:
  /// **'Да, направлял(а)'**
  String get intakeWritSentYes;

  /// Шаг статуса, вопрос о листе: «нет» — маршрут «шаг N из 4» (AG-0048, D84). Документ клиента от 30.10.2026, вкладка «Не возбуждено».
  ///
  /// In ru, this message translates to:
  /// **'Нет, ещё не направлял(а)'**
  String get intakeWritSentNo;

  /// S4.4 «Подача листа», вопрос 2 при «да». Документ клиента от 30.10.2026, вкладка «Не возбуждено» (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Каким способом направляли?'**
  String get intakeWritChannelQuestion;

  /// S4.4 «Подача листа», способ: канцелярия. Документ клиента от 30.10.2026, вкладка «Не возбуждено» (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Лично через канцелярию (под штамп)'**
  String get intakeWritChannelInPerson;

  /// S4.4 «Подача листа», способ: почта. Документ клиента от 30.10.2026, вкладка «Не возбуждено» (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Почтой (заказным с уведомлением)'**
  String get intakeWritChannelPost;

  /// S4.4 «Подача листа», вопрос 3 при «да». Документ клиента от 30.10.2026, вкладка «Не возбуждено» (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Дата получения ваших документов службой судебных приставов'**
  String get intakeWritReceivedAtQuestion;

  /// S4.4 «Подача листа»: подпись поля даты. Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Дата получения'**
  String get intakeWritReceivedAtLabel;

  /// S4.4 «Подача листа» при «нет»: подсказка со ссылкой. Документ клиента от 30.10.2026, вкладка «Не возбуждено» (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Найдите ОСП по месту жительства должника на сайте ФССП'**
  String get intakeWritFindOsp;

  /// S4.4 «Подача листа»: кнопка подсказки — поиск отделов на сайте ФССП. Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Найти ОСП'**
  String get intakeWritFindOspAction;

  /// Шаг статуса при «Не возбуждено»: «Дальше» без ответа о листе (SPEC AG-0048 §2). Наш текст — ⏳ Q83.
  ///
  /// In ru, this message translates to:
  /// **'Выберите, направляли ли лист'**
  String get intakeErrorWritSentMissing;

  /// Диалог смены ответа о листе, когда после шага 1 что-то пройдено (SPEC AG-0048 §2); текст и кнопки — строки смены статуса. Наш текст — ⏳ Q83.
  ///
  /// In ru, this message translates to:
  /// **'Сменить ответ?'**
  String get intakeWritAnswerChangeTitle;

  /// «Подача листа» при «Да»: «Дальше» без способа (SPEC AG-0048 §3). Наш текст — ⏳ Q83.
  ///
  /// In ru, this message translates to:
  /// **'Выберите способ'**
  String get intakeErrorWritChannelMissing;

  /// «Подача листа» при «Нет»: подзаголовок над полем о должнике, капсом рисует SectionCaps (SPEC AG-0048 §4). Наш текст — ⏳ Q83.
  ///
  /// In ru, this message translates to:
  /// **'О должнике'**
  String get intakeKnownInfoCaps;

  /// «Подача листа» при «Нет»: многострочное поле клиента (К-34, AG-0048), `debtor_profile.known_info`.
  ///
  /// In ru, this message translates to:
  /// **'Что известно о работе и имуществе'**
  String get intakeKnownInfoLabel;

  /// «Подача листа» при «Нет»: подсказка в пустом поле о должнике (SPEC AG-0048 §4). Наш текст — ⏳ Q83.
  ///
  /// In ru, this message translates to:
  /// **'Кратко: где работает, что есть из имущества'**
  String get intakeKnownInfoHint;

  /// «Подача листа» при «Нет»: слева в строке счётчика поля о должнике, справа — «N / 500» (SPEC AG-0048 §4). Наш текст — ⏳ Q83.
  ///
  /// In ru, this message translates to:
  /// **'Необязательно'**
  String get intakeKnownInfoOptional;

  /// S4.4 при «Окончено», вопрос 2. Документ клиента от 30.10.2026, вкладка «Окончено» (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'По какому основанию окончено?'**
  String get intakeClosedReasonQuestion;

  /// S4.4 «Окончено»: основание. Документ клиента от 30.10.2026, вкладка «Окончено» (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Фактическое исполнение (долг погашен)'**
  String get intakeClosedReasonActualExecution;

  /// S4.4 «Окончено»: основание. Документ клиента от 30.10.2026, вкладка «Окончено» (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Исполнительные документы направлены для удержания на работу должника'**
  String get intakeClosedReasonSentToEmployer;

  /// S4.4 «Окончено»: основание. Документ клиента от 30.10.2026, вкладка «Окончено» (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Невозможность взыскания (нет имущества)'**
  String get intakeClosedReasonImpossible;

  /// S4.4 при «Окончено», вопрос 4. Документ клиента от 30.10.2026, вкладка «Окончено» (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Терялся ли исполнительный лист?'**
  String get intakeWritLostQuestion;

  /// S4.4 «Окончено»: лист потеряли приставы. Документ клиента от 30.10.2026, вкладка «Окончено» (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Да, потеряли приставы (при окончании)'**
  String get intakeWritLostBailiffs;

  /// S4.4 «Окончено»: лист потерял взыскатель. Документ клиента от 30.10.2026, вкладка «Окончено» (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Да, потерял(а) я'**
  String get intakeWritLostCreditor;

  /// S4.4 при «Окончено», вопрос 5, чипы «Да · Нет · Не знаю». Документ клиента от 30.10.2026, вкладка «Окончено» (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Есть ли на руках постановление об окончании?'**
  String get intakeClosingOrderQuestion;

  /// Чип ответа «Да» в анкете (S4.4, S4.6).
  ///
  /// In ru, this message translates to:
  /// **'Да'**
  String get intakeAnswerYes;

  /// Чип ответа «Нет» в анкете (S4.4, S4.6).
  ///
  /// In ru, this message translates to:
  /// **'Нет'**
  String get intakeAnswerNo;

  /// Чип ответа «Не знаю» в анкете (S4.4, S4.6) — законный ответ, уходит в факты как unknown.
  ///
  /// In ru, this message translates to:
  /// **'Не знаю'**
  String get intakeAnswerUnknown;

  /// S4.6: заголовок шапки шага — название шага из D64. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0025).
  ///
  /// In ru, this message translates to:
  /// **'О должнике'**
  String get intakeDebtorTitle;

  /// S4.6: вводная строка над вопросами — обязательных полей в шаге нет, пустое уточнит модель. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0025).
  ///
  /// In ru, this message translates to:
  /// **'Всё необязательно. Что не знаете — пропустите, уточним позже.'**
  String get intakeDebtorIntro;

  /// S4.6: заголовок группы вопросов о розыске. В sentence case — капсом его делает SectionCaps. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0025).
  ///
  /// In ru, this message translates to:
  /// **'Розыск'**
  String get intakeDebtorWantedCaps;

  /// S4.6: заголовок группы вопросов о занятости и имуществе. В sentence case — капсом его делает SectionCaps. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0025).
  ///
  /// In ru, this message translates to:
  /// **'Работа и имущество'**
  String get intakeDebtorWorkCaps;

  /// S4.6: заголовок группы вопросов о браке и вождении. В sentence case — капсом его делает SectionCaps. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0025).
  ///
  /// In ru, this message translates to:
  /// **'Семья и транспорт'**
  String get intakeDebtorFamilyCaps;

  /// S4.6: заголовок группы вопросов об административной и уголовной ответственности. В sentence case — капсом его делает SectionCaps. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0025).
  ///
  /// In ru, this message translates to:
  /// **'Ответственность'**
  String get intakeDebtorLiabilityCaps;

  /// S4.6: заголовок группы вопроса о документах на руках. В sentence case — капсом его делает SectionCaps. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0025).
  ///
  /// In ru, this message translates to:
  /// **'Документы'**
  String get intakeDebtorDocumentsCaps;

  /// S4.6: вопрос над чипами «Да · Нет · Не знаю» — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Должник в официальном розыске?'**
  String get intakeDebtorWantedQuestion;

  /// S4.6: ссылка под вопросом о розыске — открывает реестр розыска ФССП во внешнем браузере (адрес из инструкции клиента). Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0025).
  ///
  /// In ru, this message translates to:
  /// **'Проверить в реестре розыска'**
  String get intakeDebtorWantedLink;

  /// S4.6: зависимый вопрос при розыске «Нет» или «Не знаю» — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Есть ли признаки, что скрывается?'**
  String get intakeDebtorHidingQuestion;

  /// S4.6: вариант ответа о признаках сокрытия — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Пристав не может найти'**
  String get intakeDebtorHidingBailiff;

  /// S4.6: вариант ответа о признаках сокрытия — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Сам скрывается'**
  String get intakeDebtorHidingSelf;

  /// S4.6: вопрос о занятости, одиночный выбор чипами — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Что из себя представляет должник?'**
  String get intakeDebtorEmploymentQuestion;

  /// S4.6: вариант ответа о занятости — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Работает официально'**
  String get intakeDebtorEmploymentOfficial;

  /// S4.6: вариант ответа о занятости — формулировка клиента (группа 1); подпись как у варианта вопроса q5_1 банка, чтобы S7 показывал тот же текст.
  ///
  /// In ru, this message translates to:
  /// **'Работает неофициально'**
  String get intakeDebtorEmploymentUnofficial;

  /// S4.6: вариант ответа о занятости — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Пенсионер'**
  String get intakeDebtorEmploymentPension;

  /// S4.6: вариант ответа о занятости — и работает, и пенсионер (правило клиента 12). Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0025).
  ///
  /// In ru, this message translates to:
  /// **'Работает официально и получает пенсию'**
  String get intakeDebtorEmploymentOfficialAndPension;

  /// S4.6: вариант ответа о занятости — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Не работает'**
  String get intakeDebtorEmploymentUnemployed;

  /// S4.6: вариант ответа о занятости — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Скрывает доход'**
  String get intakeDebtorEmploymentHiddenIncome;

  /// S4.6: вопрос об имуществе должника, одиночный выбор чипами — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Есть ли имущество?'**
  String get intakeDebtorPropertyQuestion;

  /// S4.6: вариант ответа об имуществе — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Движимое'**
  String get intakeDebtorPropertyMovable;

  /// S4.6: вариант ответа об имуществе — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Недвижимое'**
  String get intakeDebtorPropertyReal;

  /// S4.6: вариант ответа об имуществе — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'И то, и другое'**
  String get intakeDebtorPropertyBoth;

  /// S4.6: вопрос над чипами «Да · Нет · Не знаю» — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Должник в новом браке?'**
  String get intakeDebtorMarriageQuestion;

  /// S4.6: зависимый вопрос при новом браке «Да», чипы «Да · Нет · Не знаю» — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Есть ли имущество на супругу?'**
  String get intakeDebtorSpousePropertyQuestion;

  /// S4.6: зависимый вопрос при имуществе на супругу «Да» — множественный выбор видов. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0025).
  ///
  /// In ru, this message translates to:
  /// **'Какое?'**
  String get intakeDebtorSpouseKindsQuestion;

  /// S4.6: пояснение над списком с множественным выбором — виды имущества супруги, документы на руках. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0025).
  ///
  /// In ru, this message translates to:
  /// **'Можно выбрать несколько'**
  String get intakeDebtorMultiHint;

  /// S4.6: вид имущества на супругу — список клиента (ответ 4 от 11.10.2026).
  ///
  /// In ru, this message translates to:
  /// **'Автомобиль'**
  String get intakeDebtorSpouseKindCar;

  /// S4.6: вид имущества на супругу — список клиента (ответ 4 от 11.10.2026).
  ///
  /// In ru, this message translates to:
  /// **'Квартира'**
  String get intakeDebtorSpouseKindApartment;

  /// S4.6: вид имущества на супругу — список клиента (ответ 4 от 11.10.2026).
  ///
  /// In ru, this message translates to:
  /// **'Дом'**
  String get intakeDebtorSpouseKindHouse;

  /// S4.6: вид имущества на супругу — список клиента (ответ 4 от 11.10.2026).
  ///
  /// In ru, this message translates to:
  /// **'Земельный участок'**
  String get intakeDebtorSpouseKindLand;

  /// S4.6: вид имущества на супругу — список клиента (ответ 4 от 11.10.2026).
  ///
  /// In ru, this message translates to:
  /// **'Дачный дом'**
  String get intakeDebtorSpouseKindDacha;

  /// S4.6: вопрос над чипами «Да · Нет · Не знаю» — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Управляет ли ТС? (водительские права)'**
  String get intakeDebtorDrivesQuestion;

  /// S4.6: вопрос над чипами «Да · Нет · Не знаю» — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Привлекался ли к административной ответственности? (ст. 5.35.1 КоАП)'**
  String get intakeDebtorAdministrativeQuestion;

  /// S4.6: зависимый вопрос при 5.35.1 КоАП «Да» — поле даты, не позже сегодняшней; формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Дата постановления'**
  String get intakeDebtorAdministrativeDateQuestion;

  /// S4.6: зависимый вопрос при 5.35.1 КоАП «Да» — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Отработал ли обязательные работы?'**
  String get intakeDebtorWorksQuestion;

  /// S4.6, 6.2: «отработал» — дословно К-36 б (AG-0048, D84); «Частично» и «Не назначали» убраны.
  ///
  /// In ru, this message translates to:
  /// **'Отработал'**
  String get intakeDebtorWorksServed;

  /// S4.6, 6.2: «не отработал» — дословно К-36 б (AG-0048, D84).
  ///
  /// In ru, this message translates to:
  /// **'Не отработал'**
  String get intakeDebtorWorksNotServed;

  /// S4.6: зависимый вопрос при 5.35.1 КоАП «Да», чипы «Да · Нет · Не знаю» — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Привлекался ли к уголовной ответственности? (ст. 157 УК РФ)'**
  String get intakeDebtorCriminalQuestion;

  /// S4.6: вопрос над списком с множественным выбором — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Какие документы из материалов ИП есть на руках?'**
  String get intakeDebtorDocumentsQuestion;

  /// S4.6: документ на руках — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Постановление о возбуждении'**
  String get intakeDebtorDocumentOpeningOrder;

  /// S4.6: документ на руках — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Расчёт задолженности'**
  String get intakeDebtorDocumentDebtCalc;

  /// S4.6: документ на руках — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Постановления об отказе'**
  String get intakeDebtorDocumentRefusals;

  /// S4.6: документ на руках — формулировка клиента (группа 1); подпись как у варианта вопроса q7_3 банка, чтобы S7 показывал тот же текст.
  ///
  /// In ru, this message translates to:
  /// **'Жалобы и ответы на них'**
  String get intakeDebtorDocumentComplaints;

  /// S4.6: документ на руках — формулировка клиента (группа 1).
  ///
  /// In ru, this message translates to:
  /// **'Другое'**
  String get intakeDebtorDocumentOther;

  /// S4.6: исключающий вариант в списке документов на руках — снимает остальные отметки, уходит в факты пустым списком. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0025).
  ///
  /// In ru, this message translates to:
  /// **'Ничего нет'**
  String get intakeDebtorDocumentsNone;

  /// S4.5: заголовок шапки шага.
  ///
  /// In ru, this message translates to:
  /// **'Что уже подавалось'**
  String get intakeSubmissionsTitle;

  /// S4.5 · пусто: заголовок пустого состояния.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не подавали?'**
  String get intakeSubmissionsEmptyTitle;

  /// S4.5 · пусто: текст пустого состояния.
  ///
  /// In ru, this message translates to:
  /// **'Если вы уже писали приставу — добавьте подачи. Мы не предложим повторить то же самое, а по отпискам сразу пойдём в жалобу.'**
  String get intakeSubmissionsEmptyText;

  /// S4.5: «Добавить подачу» — выбор документа и форма подачи S4.5b (AG-0019); в пустом состоянии и под списком.
  ///
  /// In ru, this message translates to:
  /// **'Добавить подачу'**
  String get intakeSubmissionsAdd;

  /// S4.5 · пусто: главная кнопка — пройти шаг пустым и перейти к описанию ситуации (S5).
  ///
  /// In ru, this message translates to:
  /// **'Ничего не подавали — к ситуации'**
  String get intakeSubmissionsSkip;

  /// S4.5 · список: липкая кнопка — сохранить шаг и к ситуации S5 (AG-0016, AG-0019); пустой S4.5 — intakeSubmissionsSkip.
  ///
  /// In ru, this message translates to:
  /// **'К описанию ситуации'**
  String get intakeSubmissionsToSituation;

  /// Форма подачи S4.5b: пустая дата подачи (лично) или отправки (почтой). SPEC AG-0019 §5.
  ///
  /// In ru, this message translates to:
  /// **'Без даты не посчитать, сколько ждать ответа'**
  String get intakeErrorSubmittedAtMissing;

  /// Форма подачи S4.5b: дата вручения раньше даты отправки. SPEC AG-0019 §5.
  ///
  /// In ru, this message translates to:
  /// **'Дата вручения не может быть раньше отправки'**
  String get intakeErrorDeliveredBeforeSent;

  /// Форма подачи S4.5b: дата ответа раньше вручения (лично — раньше подачи). SPEC AG-0019 §5.
  ///
  /// In ru, this message translates to:
  /// **'Ответ не может прийти раньше, чем документ вручили'**
  String get intakeErrorResponseBeforeDelivered;

  /// Форма подачи S4.5b: пустая «Дата ответа» при выбранном ответе. Черновик — в SPEC текста нет, ⏳ Q24 (AG-0019).
  ///
  /// In ru, this message translates to:
  /// **'Без даты ответа не посчитать срок жалобы'**
  String get intakeErrorResponseAtMissing;

  /// Форма подачи S4.5b: ответ не выбран. Черновик — ⏳ Q24 (AG-0019).
  ///
  /// In ru, this message translates to:
  /// **'Выберите, что получили в ответ'**
  String get intakeErrorResponseMissing;

  /// Форма подачи S4.5b: у документа по 5.35.1 КоАП или 157 УК отказ без вида (после смены документа). Черновик — ⏳ Q24 (AG-0019).
  ///
  /// In ru, this message translates to:
  /// **'Выберите вид отказа — от него зависит, куда жаловаться'**
  String get intakeErrorRefusalKindMissing;

  /// Форма подачи S4.5b из плана: поле отклонено сервером (422) без текста в field_messages. Черновик — ⏳ Q24 (AG-0022).
  ///
  /// In ru, this message translates to:
  /// **'Проверьте это поле'**
  String get intakeErrorRejected;

  /// Форма подачи S4.5b из плана: дата подачи или отправки раньше дня плана — такая подача не отметится по этому плану (D62). Черновик — ⏳ Q24 (AG-0022, ревью).
  ///
  /// In ru, this message translates to:
  /// **'Дата раньше, чем построен план: отметьте подачу по нему'**
  String get intakeErrorSubmittedBeforePlan;

  /// Форма подачи S4.5b: заголовок шапки; подзаголовок — intakeSubmissionsTitle. SPEC AG-0019 §6.
  ///
  /// In ru, this message translates to:
  /// **'Подача'**
  String get intakeSubmissionFormTitle;

  /// Форма подачи S4.5b: заголовок блока (капс делает SectionCaps). SPEC AG-0019 §6.
  ///
  /// In ru, this message translates to:
  /// **'Документ'**
  String get intakeSubmissionDocumentCaps;

  /// Форма подачи S4.5b: заголовок блока канала. SPEC AG-0019 §6.
  ///
  /// In ru, this message translates to:
  /// **'Как подавали'**
  String get intakeSubmissionChannelCaps;

  /// Форма подачи S4.5b: заголовок блока ответа. SPEC AG-0019 §6.
  ///
  /// In ru, this message translates to:
  /// **'Что получили в ответ'**
  String get intakeSubmissionResponseCaps;

  /// Форма подачи S4.5b: ссылка у документа — выбрать другой документ. SPEC AG-0019 §6.
  ///
  /// In ru, this message translates to:
  /// **'Изменить'**
  String get intakeSubmissionChangeDocument;

  /// Форма подачи S4.5b: вкладка канала — лично, одна дата.
  ///
  /// In ru, this message translates to:
  /// **'Лично под штамп'**
  String get intakeSubmissionChannelInPerson;

  /// Форма подачи S4.5b: вкладка канала — почтой, две даты.
  ///
  /// In ru, this message translates to:
  /// **'Почтой'**
  String get intakeSubmissionChannelPost;

  /// Форма подачи S4.5b, лично: дата подачи — она же дата вручения.
  ///
  /// In ru, this message translates to:
  /// **'Дата подачи'**
  String get intakeSubmissionSubmittedAtLabel;

  /// Форма подачи S4.5b, почтой: дата отправки.
  ///
  /// In ru, this message translates to:
  /// **'Дата отправки'**
  String get intakeSubmissionSentAtLabel;

  /// Форма подачи S4.5b, почтой: дата вручения — от неё считаются сроки.
  ///
  /// In ru, this message translates to:
  /// **'Дата вручения'**
  String get intakeSubmissionDeliveredAtLabel;

  /// Форма подачи S4.5b: дата ответа — при любом ответе, кроме «Ответа пока нет». Было «Дата ответа»: срок жалобы — от вручения копии (`response_at`, D89; SPEC AG-0054 §7). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Дата получения ответа (копии)'**
  String get intakeSubmissionResponseAtLabel;

  /// Форма подачи S4.5b: баннер под датами, почему Госуслуг нет в каналах. SPEC AG-0019 §6.
  ///
  /// In ru, this message translates to:
  /// **'Госуслуги как канал не учитываем: подтверждением считается штамп о приёме или почтовое уведомление.'**
  String get intakeSubmissionChannelBanner;

  /// Форма подачи S4.5b: ответ none.
  ///
  /// In ru, this message translates to:
  /// **'Ответа пока нет'**
  String get intakeSubmissionResponseNone;

  /// Форма подачи S4.5b: ответ formal_reply.
  ///
  /// In ru, this message translates to:
  /// **'Отписка — ответили не по существу'**
  String get intakeSubmissionResponseFormalReply;

  /// Форма подачи S4.5b: ответ refusal у документов, кроме 5.35.1 КоАП и 157 УК.
  ///
  /// In ru, this message translates to:
  /// **'Отказ'**
  String get intakeSubmissionResponseRefusal;

  /// Форма подачи S4.5b: refusal + refusal_kind unmotivated — только 5.35.1 КоАП и 157 УК (D59). Подпись — наша, принята клиентом с «(в рамках ФЗ-229)» (К-29, ответы 16.11, D75).
  ///
  /// In ru, this message translates to:
  /// **'Постановление об отказе в удовлетворении ходатайства (в рамках ФЗ-229)'**
  String get intakeSubmissionResponseUnmotivated;

  /// Форма подачи S4.5b: refusal + refusal_kind motivated — только 5.35.1 КоАП и 157 УК (D59). Подпись — наша, принята клиентом (К-29, ответы 16.11, D75).
  ///
  /// In ru, this message translates to:
  /// **'Определение об отказе в возбуждении дела (по КоАП)'**
  String get intakeSubmissionResponseMotivated;

  /// Форма подачи S4.5b: ответ certificate (ответ клиента 3.7 от 14.10.2026, D67).
  ///
  /// In ru, this message translates to:
  /// **'Справка'**
  String get intakeSubmissionResponseCertificate;

  /// Форма подачи S4.5b: ответ notice (ответ клиента 3.7 от 14.10.2026, D67).
  ///
  /// In ru, this message translates to:
  /// **'Уведомление'**
  String get intakeSubmissionResponseNotice;

  /// Форма подачи S4.5b: ответ fulfilled.
  ///
  /// In ru, this message translates to:
  /// **'Требование выполнено'**
  String get intakeSubmissionResponseFulfilled;

  /// Форма подачи S4.5b-koap: подпись под ответами у документов 5.35.1 КоАП и 157 УК. Урезана до первой фразы: «на немотивированный — по линии ФССП» после К-26 (ответы 16.11) неверно, полный текст — ⏳ Q77 (D75).
  ///
  /// In ru, this message translates to:
  /// **'От вида отказа зависит, куда жаловаться.'**
  String get intakeSubmissionRefusalCaption;

  /// Форма подачи S4.5b: главная кнопка. SPEC AG-0019 §6.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить подачу'**
  String get intakeSubmissionSave;

  /// Форма подачи S4.5b-edit: ссылка под кнопкой — удалить подачу после подтверждения.
  ///
  /// In ru, this message translates to:
  /// **'Удалить подачу'**
  String get intakeSubmissionDelete;

  /// Форма подачи S4.5b-edit: заголовок подтверждения удаления.
  ///
  /// In ru, this message translates to:
  /// **'Удалить подачу?'**
  String get intakeSubmissionDeleteTitle;

  /// Форма подачи S4.5b-edit: текст подтверждения удаления, title — название документа.
  ///
  /// In ru, this message translates to:
  /// **'«{title}» пропадёт из списка. Если план уже построен, его нужно будет обновить.'**
  String intakeSubmissionDeleteText(String title);

  /// Форма подачи S4.5b-edit: главная кнопка подтверждения удаления.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get intakeSubmissionDeleteAction;

  /// Форма подачи S4.5b-edit: ссылка подтверждения удаления — не удалять.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get intakeSubmissionDeleteCancel;

  /// Подача, документа которой нет в текущей версии каталога: вместо названия — id. Черновик — ⏳ Q24 (AG-0019).
  ///
  /// In ru, this message translates to:
  /// **'{templateId} — документа нет в каталоге'**
  String intakeSubmissionNotInCatalog(String templateId);

  /// S4.5a · каталог документов: заголовок шапки. AG-0020 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Какой документ'**
  String get intakeDocumentPickerTitle;

  /// S4.5a · каталог документов: подзаголовок шапки — число уникальных документов в группах каталога. AG-0020 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Каталог · {count, plural, one{{count} документ} few{{count} документа} many{{count} документов} other{{count} документа}}'**
  String intakeDocumentPickerSubtitle(int count);

  /// S4.5a · каталог документов: подсказка поля поиска. AG-0020 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Название документа'**
  String get intakeDocumentPickerSearchHint;

  /// S4.5a · каталог документов: подпись крестика поля поиска для скринридера. В макете текста нет — ⏳ Q24 (AG-0020).
  ///
  /// In ru, this message translates to:
  /// **'Очистить поиск'**
  String get intakeDocumentPickerSearchClear;

  /// S4.5a · каталог документов: пустой поиск — только заголовок, без «своими словами» (Q48, D60). AG-0020 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не нашли'**
  String get intakeDocumentPickerSearchEmpty;

  /// S4.5a · каталог документов: заголовок ошибки загрузки каталога; текст — commonNoConnection или commonSomethingWentWrong. Черновик — ⏳ Q24 (AG-0019).
  ///
  /// In ru, this message translates to:
  /// **'Список документов не загрузился'**
  String get intakeDocumentPickerErrorTitle;

  /// Выбор региона S4.4: заголовок шапки. Макет AG-0024.
  ///
  /// In ru, this message translates to:
  /// **'Регион'**
  String get intakeRegionPickerTitle;

  /// Выбор региона S4.4: подзаголовок шапки — откуда открыт экран. Макет AG-0024.
  ///
  /// In ru, this message translates to:
  /// **'Производство'**
  String get intakeRegionPickerSubtitle;

  /// Выбор региона S4.4: подсказка поля поиска. Макет AG-0024.
  ///
  /// In ru, this message translates to:
  /// **'Название или код'**
  String get intakeRegionPickerSearchHint;

  /// Выбор региона S4.4: подпись крестика поля поиска для скринридера. Черновик, ⏳ Q55 — у клиента формулировки нет (AG-0024).
  ///
  /// In ru, this message translates to:
  /// **'Очистить поиск'**
  String get intakeRegionPickerSearchClear;

  /// Выбор региона S4.4: пустой поиск — заголовок. Макет AG-0024.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не нашлось'**
  String get intakeRegionPickerEmptyTitle;

  /// Выбор региона S4.4: пустой поиск — текст. Макет AG-0024.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте название или введите код региона, например 77.'**
  String get intakeRegionPickerEmptyText;

  /// Выбор региона S4.4: пустой поиск — кнопка сброса запроса. Макет AG-0024.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить поиск'**
  String get intakeRegionPickerEmptyAction;

  /// S4.5 · список: подзаголовок над карточкой подач. s45-list-spec §3.
  ///
  /// In ru, this message translates to:
  /// **'Что уже подавали приставу. Мы не предложим подать то же самое повторно, а по отпискам сразу пойдём в жалобу.'**
  String get intakeSubmissionsListSubtitle;

  /// S4.5 · список: канал и дата подачи в строке. s45-list-spec §3.
  ///
  /// In ru, this message translates to:
  /// **'Подано лично {date}'**
  String intakeSubmissionRowInPerson(String date);

  /// S4.5 · список: канал и дата отправки в строке. s45-list-spec §3.
  ///
  /// In ru, this message translates to:
  /// **'Почтой {date}'**
  String intakeSubmissionRowPost(String date);

  /// S4.5 · пилюля ответа none, тон inProgress; капс делает StatusPill.
  ///
  /// In ru, this message translates to:
  /// **'Ответа нет'**
  String get intakeSubmissionPillNone;

  /// S4.5 · пилюля ответа formal_reply, тон deadEnd.
  ///
  /// In ru, this message translates to:
  /// **'Отписка'**
  String get intakeSubmissionPillFormalReply;

  /// S4.5 · пилюля ответа refusal (и немотивированный отказ), тон deadEnd. Нет в словаре статусов — ⏳ Q23.
  ///
  /// In ru, this message translates to:
  /// **'Отказ'**
  String get intakeSubmissionPillRefusal;

  /// S4.5 · пилюля refusal + refusal_kind motivated, тон deadEnd. Нет в словаре статусов — ⏳ Q23.
  ///
  /// In ru, this message translates to:
  /// **'Определение'**
  String get intakeSubmissionPillMotivated;

  /// S4.5 · пилюля ответа certificate, тон deadEnd (D67). Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Справка'**
  String get intakeSubmissionPillCertificate;

  /// S4.5 · пилюля ответа notice, тон deadEnd (D67). Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Уведомление'**
  String get intakeSubmissionPillNotice;

  /// S4.5 · пилюля ответа fulfilled, тон done. Нет в словаре статусов — ⏳ Q23.
  ///
  /// In ru, this message translates to:
  /// **'Выполнено'**
  String get intakeSubmissionPillFulfilled;

  /// S4.5 · пилюля с датой ответа: «Отписка · 20.06.2024».
  ///
  /// In ru, this message translates to:
  /// **'{label} · {date}'**
  String intakeSubmissionPillWithDate(String label, String date);

  /// S4.5b из S9: заголовок шапки (SPEC AG-0022 §1).
  ///
  /// In ru, this message translates to:
  /// **'Отметить подачу'**
  String get intakeSubmissionMarkTitle;

  /// S4.5b из S9: подзаголовок шапки — шаг плана (SPEC AG-0022 §1). Документа нет ни в одном шаге — подзаголовка нет.
  ///
  /// In ru, this message translates to:
  /// **'Шаг {number} · {title}'**
  String intakeSubmissionMarkSubtitle(int number, String title);

  /// S4.5b из S9: подзаголовок шапки, если документа нет ни в одном шаге плана — как у S9. Черновик — ⏳ Q24 (AG-0022).
  ///
  /// In ru, this message translates to:
  /// **'Документ плана'**
  String get intakeSubmissionMarkSubtitleNoStep;

  /// S4.5b из S9: заголовок секции канала (макет AG-0022, кадр mark-s9); капс делает SectionCaps.
  ///
  /// In ru, this message translates to:
  /// **'Как подали'**
  String get intakeSubmissionMarkChannelCaps;

  /// S4.5b из S9: подпись под названием документа (SPEC AG-0022 §1).
  ///
  /// In ru, this message translates to:
  /// **'Из плана · шаг {number}'**
  String intakeSubmissionFromPlanStep(int number);

  /// S4.5b из S9: подпись под названием документа, когда документа нет ни в одном шаге. Черновик — ⏳ Q24 (AG-0022).
  ///
  /// In ru, this message translates to:
  /// **'Из плана'**
  String get intakeSubmissionFromPlan;

  /// S4.5b: подпись срока working_days от вручения под датой, от которой он считается (SPEC AG-0023 §6.1, D63).
  ///
  /// In ru, this message translates to:
  /// **'{days, plural, one{Ответ ждём до {date} — {days} рабочий день.} few{Ответ ждём до {date} — {days} рабочих дня.} many{Ответ ждём до {date} — {days} рабочих дней.} other{Ответ ждём до {date} — {days} рабочих дня.}}'**
  String intakeSubmissionDueCaption(int days, String date);

  /// S4.5b: подпись срока calendar_days от вручения (157 УК) под датой вручения (SPEC AG-0023 §6.1).
  ///
  /// In ru, this message translates to:
  /// **'{days, plural, one{Решение ждём до {date} — {days} сутки.} few{Решение ждём до {date} — {days} суток.} many{Решение ждём до {date} — {days} суток.} other{Решение ждём до {date} — {days} суток.}}'**
  String intakeSubmissionDecisionDueCaption(int days, String date);

  /// S4.5b-edit: подпись под датой ответа — срок жалобы на отказ в рабочих днях, из трека (SPEC AG-0023 §6.1). «С вручения копии» вместо «с даты отказа» — SPEC AG-0054 §7, наш текст, ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'{days, plural, one{Жалобу — до {date}, {days} рабочий день с вручения копии.} few{Жалобу — до {date}, {days} рабочих дня с вручения копии.} many{Жалобу — до {date}, {days} рабочих дней с вручения копии.} other{Жалобу — до {date}, {days} рабочих дня с вручения копии.}}'**
  String intakeSubmissionAppealDueCaption(int days, String date);

  /// S4.5b-edit: подпись под датой ответа — срок жалобы в суд на определение в сутках, из трека (SPEC AG-0023 §6.1). «С вручения копии» вместо «с даты определения» — SPEC AG-0054 §7, наш текст, ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'{days, plural, one{Жалобу в суд — до {date}, {days} сутки с вручения копии.} few{Жалобу в суд — до {date}, {days} суток с вручения копии.} many{Жалобу в суд — до {date}, {days} суток с вручения копии.} other{Жалобу в суд — до {date}, {days} суток с вручения копии.}}'**
  String intakeSubmissionCourtAppealDueCaption(int days, String date);

  /// S4.5b из «Мои подачи» (новая и правка): подзаголовок шапки «Подача · Мои подачи» (AG-0023).
  ///
  /// In ru, this message translates to:
  /// **'Мои подачи'**
  String get intakeSubmissionFromSubmissions;

  /// S4.5b-edit из «Мои подачи»: текст подтверждения удаления (SPEC AG-0023 §6). title — документ, date — дата подачи дд.мм.гггг.
  ///
  /// In ru, this message translates to:
  /// **'«{title}» от {date} пропадёт из «Мои подачи», срок перестанем считать.'**
  String intakeSubmissionCaseDeleteText(String title, String date);

  /// S4.5b-edit из «Мои подачи»: вторая фраза подтверждения удаления — только если документ-выход подачи в плане (SPEC AG-0023 §6).
  ///
  /// In ru, this message translates to:
  /// **'Жалоба по этому ответу останется в плане, план отметим как устаревший.'**
  String get intakeSubmissionCaseDeleteExitText;

  /// S4.5b-edit из «Мои подачи»: тост — сеть или 5xx при удалении, с «Повторить». Черновик — ⏳ Q24 (AG-0023).
  ///
  /// In ru, this message translates to:
  /// **'Не удалось удалить подачу. Проверьте интернет и повторите'**
  String get intakeSubmissionDeleteFailed;

  /// S4.5b из S9: тост — сеть или 5xx, с «Повторить». Черновик — ⏳ Q24 (AG-0022).
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить подачу. Проверьте интернет и повторите'**
  String get intakeSubmissionSaveFailed;

  /// S4.5b из S9: тост — 422 не по полям формы, без «Повторить». Черновик — ⏳ Q24 (AG-0022).
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить подачу'**
  String get intakeSubmissionRejected;

  /// S4.5b (AG-0026, D65): подпись поля почтового идентификатора — только почтой, под датами; обязателен (ответ клиента 3.8, D67).
  ///
  /// In ru, this message translates to:
  /// **'Почтовый идентификатор'**
  String get intakeSubmissionTrackingNumberLabel;

  /// S4.5b (AG-0026, D67): подсказка под полем почтового идентификатора (helperText) — по фразе клиента из ответа 3.8, без ссылки. Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'14 цифр. Есть в приложении и на сайте «Почта России», даже если квитанция не сохранилась'**
  String get intakeSubmissionTrackingNumberHint;

  /// S4.5b (D67): почтой без идентификатора. Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Укажите почтовый идентификатор'**
  String get intakeErrorTrackingNumberMissing;

  /// S4.5b (AG-0026): идентификатор не пустой и не 14 цифр. Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Нужно 14 цифр'**
  String get intakeErrorTrackingNumberInvalid;

  /// S4.5b (AG-0026, D65): подпись чипов вида документа ответа — при отписке и отказе. Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Вид ответа · необязательно'**
  String get intakeSubmissionDocKindLabel;

  /// S4.5b: response_doc_kind ruling (ответ клиента 10).
  ///
  /// In ru, this message translates to:
  /// **'Постановление'**
  String get intakeSubmissionDocKindRuling;

  /// S4.5b: response_doc_kind other. Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Иной ответ'**
  String get intakeSubmissionDocKindOther;

  /// S4.5b (AG-0026, D65): подпись поля номера документа ответа — при любом ответе, кроме «Ответа пока нет». Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Номер документа · необязательно'**
  String get intakeSubmissionNumberLabel;

  /// S4.5b (AG-0026): плейсхолдер поля номера документа ответа. Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Например, 77001/26/558812'**
  String get intakeSubmissionNumberHint;

  /// S4.5b (AG-0026, D65): подпись поля сути ответа — списком при отписке и отказе, текстом при справке и уведомлении (D67). Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Суть ответа · необязательно'**
  String get intakeSubmissionEssenceLabel;

  /// S4.5b (AG-0026): пустое поле сути ответа. Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Выберите из списка'**
  String get intakeSubmissionEssenceHint;

  /// S4.5b (AG-0026): заголовок листа выбора сути ответа. Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Суть ответа'**
  String get intakeSubmissionEssenceSheetTitle;

  /// S4.5b (AG-0026): подпись крестика у выбранной сути ответа для скринридера.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить суть ответа'**
  String get intakeSubmissionEssenceClear;

  /// S4.5b (AG-0026): крестик листа выбора сути ответа для скринридера.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get intakeSubmissionEssenceClose;

  /// S4.5b: response_essence refuse_debt_calc — список клиента 🔒 (ответ 10).
  ///
  /// In ru, this message translates to:
  /// **'Отказ в расчёте задолженности'**
  String get intakeSubmissionEssenceRefuseDebtCalc;

  /// S4.5b: response_essence refuse_account_arrest — список клиента 🔒 (ответ 10).
  ///
  /// In ru, this message translates to:
  /// **'Отказ в аресте счетов'**
  String get intakeSubmissionEssenceRefuseAccountArrest;

  /// S4.5b: response_essence refuse_special_right_limit — список клиента 🔒 (ответ 10).
  ///
  /// In ru, this message translates to:
  /// **'Отказ в ограничении специального права'**
  String get intakeSubmissionEssenceRefuseSpecialRightLimit;

  /// S4.5b: response_essence refuse_accounting_check — список клиента 🔒 (ответ 10).
  ///
  /// In ru, this message translates to:
  /// **'Отказ в проверке бухгалтерии'**
  String get intakeSubmissionEssenceRefuseAccountingCheck;

  /// S4.5b: response_essence refuse_address_visit — список клиента 🔒 (ответ 10).
  ///
  /// In ru, this message translates to:
  /// **'Отказ в выходе по адресу'**
  String get intakeSubmissionEssenceRefuseAddressVisit;

  /// S4.5b: response_essence refuse_search — список клиента 🔒 (ответ 10).
  ///
  /// In ru, this message translates to:
  /// **'Отказ в розыске'**
  String get intakeSubmissionEssenceRefuseSearch;

  /// S4.5b: response_essence refuse_admin_liability — список клиента 🔒 (ответ 10).
  ///
  /// In ru, this message translates to:
  /// **'Отказ в привлечении к административной ответственности'**
  String get intakeSubmissionEssenceRefuseAdminLiability;

  /// S4.5b: response_essence other — свой текст (ответ 10).
  ///
  /// In ru, this message translates to:
  /// **'Иное'**
  String get intakeSubmissionEssenceOther;

  /// S4.5b (AG-0026): плейсхолдер поля текста сути при «Иное», у справки и уведомления (D67), до 300 символов. Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Своими словами, что ответил пристав'**
  String get intakeSubmissionEssenceTextHint;

  /// S5 (SPEC модуля 04 §3): заголовок шапки.
  ///
  /// In ru, this message translates to:
  /// **'Опишите ситуацию'**
  String get situationTitle;

  /// S5 без дела (гость, дело из анкеты ещё не создано, D51): имя дела в подзаголовке «Дело · …». Согласовано владельцем.
  ///
  /// In ru, this message translates to:
  /// **'Новое дело'**
  String get situationNewCase;

  /// S5 (SPEC модуля 04 §3): подзаголовок шапки — имя дела, как его собрал сервер.
  ///
  /// In ru, this message translates to:
  /// **'Дело · {title}'**
  String situationCaseSubtitle(String title);

  /// S5 (SPEC модуля 04 §7): подсказка над полем.
  ///
  /// In ru, this message translates to:
  /// **'Своими словами: что происходит, что делал пристав, что отвечал. Чем конкретнее, тем точнее план.'**
  String get situationPrompt;

  /// S5 (SPEC модуля 04 §3): подпись слева под полем — к чипсам ниже.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте, если подходит'**
  String get situationHintsLabel;

  /// S5 (SPEC модуля 04 §7): серая подсказка под полем, когда введено 1–39 символов; кнопка выключена.
  ///
  /// In ru, this message translates to:
  /// **'Опишите ситуацию хотя бы парой предложений — иначе план будет общим'**
  String get situationShortText;

  /// S5 (SPEC модуля 04 §3): подпись чипсы. Совпадает с формулировкой для модели `SituationHint.bailiffInactive.phrase` — расхождение ловит тест.
  ///
  /// In ru, this message translates to:
  /// **'Пристав бездействует'**
  String get situationHintBailiffInactive;

  /// S5 (SPEC модуля 04 §3): подпись чипсы. Совпадает с формулировкой для модели `SituationHint.hidesIncome.phrase` — расхождение ловит тест.
  ///
  /// In ru, this message translates to:
  /// **'Скрывает доход'**
  String get situationHintHidesIncome;

  /// S5 (SPEC модуля 04 §3): подпись чипсы. Совпадает с формулировкой для модели `SituationHint.debtorHiding.phrase` — расхождение ловит тест.
  ///
  /// In ru, this message translates to:
  /// **'Должник скрывается'**
  String get situationHintDebtorHiding;

  /// S5 (SPEC модуля 04 §3): подпись чипсы. Совпадает с формулировкой для модели `SituationHint.notInitiated.phrase` — расхождение ловит тест.
  ///
  /// In ru, this message translates to:
  /// **'Не возбуждено'**
  String get situationHintNotInitiated;

  /// S5 (SPEC модуля 04 §3): подпись чипсы. Совпадает с формулировкой для модели `SituationHint.proceedingsClosed.phrase` — расхождение ловит тест.
  ///
  /// In ru, this message translates to:
  /// **'Производство окончено'**
  String get situationHintProceedingsClosed;

  /// S5 (SPEC модуля 04 §3): главная кнопка липкой панели.
  ///
  /// In ru, this message translates to:
  /// **'Разобрать ситуацию'**
  String get situationSubmit;

  /// S5 (SPEC модуля 04 §7): строка приватности под кнопкой, обязательна. Обещание без гарантии до решения ⏳ Q22.
  ///
  /// In ru, this message translates to:
  /// **'Имена и адреса не передаются модели — только суть ситуации'**
  String get situationPrivacy;

  /// S5-guest (SPEC модуля 04 §4, §7): заголовок стены аккаунта.
  ///
  /// In ru, this message translates to:
  /// **'Нужен аккаунт'**
  String get situationWallTitle;

  /// S5-guest (SPEC модуля 04 §7): текст стены аккаунта.
  ///
  /// In ru, this message translates to:
  /// **'Разбор занимает до 20 секунд, а план и документы останутся в деле — к ним вы будете возвращаться месяцами. Регистрация займёт минуту, анкета и описание сохранены.'**
  String get situationWallText;

  /// S5-guest (SPEC модуля 04 §4): главная кнопка стены — на регистрацию S1.2.
  ///
  /// In ru, this message translates to:
  /// **'Создать аккаунт'**
  String get situationWallCreateAccount;

  /// S5-guest: подпись крестика стены для скринридера — закрыть без выбора, остаться на S5 (AG-0016). Черновик — ⏳ дизайнер.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get situationWallClose;

  /// S6 (SPEC модуля 04 §7): подпись под скелетом плана.
  ///
  /// In ru, this message translates to:
  /// **'Обычно до 20 секунд. Можно закрыть экран — результат сохранится.'**
  String get turnCaption;

  /// S6 (SPEC модуля 04 §5): отмена хода внизу экрана — без диалога.
  ///
  /// In ru, this message translates to:
  /// **'Отменить'**
  String get turnCancel;

  /// S6-slow (SPEC модуля 04 §7): заголовок «дольше обычного», порог 45 с.
  ///
  /// In ru, this message translates to:
  /// **'Идёт разбор'**
  String get turnSlowTitle;

  /// S6-slow (SPEC модуля 04 §7): пояснение к «дольше обычного».
  ///
  /// In ru, this message translates to:
  /// **'Связь с сервером медленная. Разбор продолжается — как только план будет готов, придёт уведомление.'**
  String get turnSlowText;

  /// S6-slow (SPEC модуля 04 §5): уйти на дело, ход продолжается. TODO: пуш о готовности — задача пушей.
  ///
  /// In ru, this message translates to:
  /// **'Ждать и получить уведомление'**
  String get turnSlowWait;

  /// S6-slow (SPEC модуля 04 §5): отменить ход и запустить новый с тем же вводом.
  ///
  /// In ru, this message translates to:
  /// **'Повторить сейчас'**
  String get turnSlowRetryNow;

  /// S6-err (SPEC модуля 04 §7): заголовок ошибки хода. Один текст на все причины — ⏳ Q34.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось получить план'**
  String get turnErrorTitle;

  /// S6-err (SPEC модуля 04 §7): пояснение ошибки хода. Один текст на все причины — ⏳ Q34.
  ///
  /// In ru, this message translates to:
  /// **'Сервер не ответил. Проверьте интернет и повторите — анкета и описание сохранены.'**
  String get turnErrorText;

  /// S6-err (SPEC модуля 04 §5): строка внизу экрана ошибки.
  ///
  /// In ru, this message translates to:
  /// **'Анкета и описание сохранены — заполнять заново не придётся'**
  String get turnErrorFooter;

  /// S6-err и экран ошибки S7 (SPEC модуля 04 §5): второй выход с ошибки — на дело S3.
  ///
  /// In ru, this message translates to:
  /// **'Вернуться к делу'**
  String get turnBackToCase;

  /// S7 (SPEC AG-0011 §6): заголовок шапки — номер раунда уточнений; раундов не больше трёх.
  ///
  /// In ru, this message translates to:
  /// **'Уточнение {round} из 3'**
  String questionsTitle(int round);

  /// S7 блока (AG-0037, D74): шапка вместо «Уточнение N из 3», без прогресса раундов; block — название спецблока из банка (макет AG-0035, П2). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'{block} · вопросы'**
  String questionsBlockTitle(String block);

  /// S7 блока (AG-0037, D74): второй выход с экрана ошибки — вопросы открыты поверх S8, «назад» ведёт на план (ревью AG-0037). Текст — как у S9 (`documentBackToPlan`); черновик — ⏳ Q36.
  ///
  /// In ru, this message translates to:
  /// **'Вернуться к плану'**
  String get questionsBackToPlan;

  /// S7 блока (AG-0037, D74): плашка над вопросами, когда часть вопросов блока отброшена — ответ уже есть в фактах дела (макет AG-0035, П2). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Часть ответов уже есть в анкете — эти вопросы пропускаем.'**
  String get questionsBlockSkipped;

  /// S7 блока (D74): ошибка раскрытия «дата» — не дата, такой даты нет или раньше 1900. Дата позже сегодня — `questionsAnswerDateInFuture` (решение 03.12, AG-0054). Текста в макете нет — наш, ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Дата — дд.мм.гггг'**
  String get questionsAnswerDateInvalid;

  /// S7 (SPEC AG-0054 §2, кадр Б3): ошибка раскрытия «дата» позже сегодня — тот же текст, что `intakeErrorDateInFuture` в анкете. Показывается по «Продолжить» (D66).
  ///
  /// In ru, this message translates to:
  /// **'Дата не может быть позже сегодняшней'**
  String get questionsAnswerDateInFuture;

  /// S7 блока (D74): ошибка периода «месяц и год» — не мм.гггг или будущий месяц (макет AG-0035, Д-144: «будущий месяц»). Текста в макете нет — наш, ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Месяц — мм.гггг, не позже текущего'**
  String get questionsAnswerMonthInvalid;

  /// S7 блока (D74): ошибка периода «месяц и год» — «По месяц» раньше «С месяца» (макет AG-0035, Д-144). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Раньше начала периода'**
  String get questionsAnswerMonthBeforeStart;

  /// S7 (SPEC AG-0011 §6): подзаголовок шапки.
  ///
  /// In ru, this message translates to:
  /// **'Ответы уточняют план'**
  String get questionsSubtitle;

  /// S7 (SPEC AG-0011 §6): InfoBanner info над вопросами.
  ///
  /// In ru, this message translates to:
  /// **'Пара вопросов, которых не было в анкете. От ответов зависит набор документов.'**
  String get questionsBanner;

  /// S7 (SPEC AG-0011 §6): липкая кнопка — отправить ответы раунда; активна, когда у каждого вопроса есть ответ или «Не знаю».
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get questionsContinue;

  /// S7: экран ошибки — банк вопросов не загрузился или ни одного вопроса раунда нет в банке. Черновик — ⏳ Q36, дизайнер (AG-0014).
  ///
  /// In ru, this message translates to:
  /// **'Не удалось показать вопросы'**
  String get questionsErrorTitle;

  /// S7: текст экрана ошибки вопросов. Черновик — ⏳ Q36, дизайнер (AG-0014).
  ///
  /// In ru, this message translates to:
  /// **'Проверьте интернет и повторите — ответы, которые вы уже дали, сохранены.'**
  String get questionsErrorText;

  /// S7: ошибка у карточки после «Продолжить» — ответа нет (макет AG-0027, D66). Черновик — ⏳ Q59 К6.
  ///
  /// In ru, this message translates to:
  /// **'Выберите ответ'**
  String get questionsAnswerRequired;

  /// S7: ошибка раскрытия — период не годами: не четыре цифры, позже текущего года, начало позже конца (D66). year — текущий год. Черновик — ⏳ Q59 К6.
  ///
  /// In ru, this message translates to:
  /// **'Годы — четыре цифры, не позже {year}. «С года» — не позже «По год»'**
  String questionsAnswerPeriodInvalid(String year);

  /// S7: ошибка под пустым обязательным полем карточки «поля» — название работодателя (D66). Черновик — ⏳ Q59 К6.
  ///
  /// In ru, this message translates to:
  /// **'Заполните поле или нажмите «Не знаю»'**
  String get questionsAnswerFieldRequired;

  /// S7: ошибка вопроса с «Ничего из этого» — ничего не отмечено (макет AG-0027, D66). Черновик — ⏳ Q59 К6.
  ///
  /// In ru, this message translates to:
  /// **'Отметьте вариант или «Ничего из этого»'**
  String get questionsAnswerNothingSelected;

  /// S7: подпись необязательного поля карточки «поля»; label — подпись из банка вопросов (D66).
  ///
  /// In ru, this message translates to:
  /// **'{label} · необязательно'**
  String questionsFieldOptional(String label);

  /// S8 (AG-0037, D74; AG-0051, D85): заголовок шита спецблоков BlockSheet — его открывает «Добавить (другой) спецблок» (макет AG-0035, П1; SPEC AG-0051 §3). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Что ещё можно сделать'**
  String get planBlocksTitle;

  /// S8 и П9 (AG-0051, D85): кнопка шита спецблоков, когда разделов блоков в плане нет; «+» — иконка add (SPEC AG-0051 §2). Наш текст — укороченная формулировка клиента из чата 24.11, на согласование — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Добавить спецблок'**
  String get planAddBlock;

  /// S8 (AG-0051, D85): кнопка шита спецблоков, когда в плане есть хотя бы один раздел блока; «+» — иконка add (SPEC AG-0051 §2). Текст клиента — чат 24.11 («+ Добавить другой спецблок»).
  ///
  /// In ru, this message translates to:
  /// **'Добавить другой спецблок'**
  String get planAddAnotherBlock;

  /// S8 (AG-0044): подпись шапки раздела спецблока — число шагов раздела; без срока и в архиве — вся подпись (SPEC AG-0044 §2). Наш текст, ушёл клиенту в AG-0041 v3.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} шаг} few{{count} шага} many{{count} шагов} other{{count} шага}}'**
  String planSectionSteps(int count);

  /// S8 (AG-0044): подпись шапки раздела спецблока с шагом к подаче — ближайший «ПОДАТЬ ДО»; steps — planSectionSteps, date — «20 ноября» (SPEC AG-0044 §2). Наш текст, ушёл клиенту в AG-0041 v3.
  ///
  /// In ru, this message translates to:
  /// **'{steps} · подать до {date}'**
  String planSectionSubmitBy(String steps, String date);

  /// S8 (AG-0044): подпись шапки раздела спецблока, где только ожидание, — ближайший «ОТВЕТ ДО»; steps — planSectionSteps, date — «10 декабря» (SPEC AG-0044 §2). Наш текст, ушёл клиенту в AG-0041 v3.
  ///
  /// In ru, this message translates to:
  /// **'{steps} · ответ до {date}'**
  String planSectionReplyBy(String steps, String date);

  /// S8 (AG-0044): подпись шапки раздела спецблока в ошибке — самый ранний прошедший срок неподанного шага (SPEC AG-0044 §2). Наш текст, ушёл клиенту в AG-0041 v3.
  ///
  /// In ru, this message translates to:
  /// **'Срок подачи прошёл {date}'**
  String planSectionOverdue(String date);

  /// S8 (AG-0044): подпись шапки раздела спецблока, где все шаги с документами поданы (SPEC AG-0044 §2). Наш текст, ушёл клиенту в AG-0041 v3.
  ///
  /// In ru, this message translates to:
  /// **'Все шаги выполнены'**
  String get planSectionDone;

  /// S8 (D74): переход из шага в вопросы другого спецблока по go_to_block; block — название блока из банка (макет AG-0035, П4). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Перейти к блоку «{block}»'**
  String planGoToBlock(String block);

  /// S8: название алгоритма `base` в шапке. В макете — только это (SPEC AG-0015 §3); остальные пять — черновики, ⏳ Q39.
  ///
  /// In ru, this message translates to:
  /// **'Пристав бездействует'**
  String get planAlgorithmBase;

  /// S8: название алгоритма `not_opened`. Черновик — ⏳ Q39 (AG-0015).
  ///
  /// In ru, this message translates to:
  /// **'Производство не возбуждено'**
  String get planAlgorithmNotOpened;

  /// S8: название алгоритма `closed_with_debt`. Черновик — ⏳ Q39 (AG-0015).
  ///
  /// In ru, this message translates to:
  /// **'Производство окончено, а долг остался'**
  String get planAlgorithmClosedWithDebt;

  /// S8: название алгоритма `hidden_income`. Черновик — ⏳ Q39 (AG-0015).
  ///
  /// In ru, this message translates to:
  /// **'Должник скрывает доход'**
  String get planAlgorithmHiddenIncome;

  /// S8: название алгоритма `search`. Черновик — ⏳ Q39 (AG-0015).
  ///
  /// In ru, this message translates to:
  /// **'Должника нужно найти'**
  String get planAlgorithmSearch;

  /// S8: название алгоритма `reopen`. Черновик — ⏳ Q39 (AG-0015).
  ///
  /// In ru, this message translates to:
  /// **'Производство нужно возобновить'**
  String get planAlgorithmReopen;

  /// S8: подзаголовок шапки — название дела и дата плана «12 октября» (SPEC AG-0015 §3).
  ///
  /// In ru, this message translates to:
  /// **'{debtor} · план от {date}'**
  String planSubtitle(String debtor, String date);

  /// S8: подпись метрики резюме под числом шагов (SPEC AG-0015 §3).
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{шаг} few{шага} many{шагов} other{шага}}'**
  String planMetricSteps(int count);

  /// S8: подпись метрики резюме под числом документов; на S8-wait число — «—» и подпись «документов» (count = 0).
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{документ} few{документа} many{документов} other{документа}}'**
  String planMetricDocuments(int count);

  /// S8: подпись третьей метрики резюме (SPEC AG-0015 §3).
  ///
  /// In ru, this message translates to:
  /// **'ближайший срок'**
  String get planMetricNearestDeadline;

  /// S8-wait: подпись третьей метрики резюме (SPEC AG-0015 §4).
  ///
  /// In ru, this message translates to:
  /// **'срок ответа'**
  String get planMetricResponseDeadline;

  /// S8: значение метрики, когда числа нет — документов нет, срок не посчитан (SPEC AG-0015 §4, SPEC AG-0005 §5).
  ///
  /// In ru, this message translates to:
  /// **'—'**
  String get planMetricNone;

  /// S8: заголовок слоя предупреждений, капс поднимает виджет (SPEC AG-0015 §3).
  ///
  /// In ru, this message translates to:
  /// **'Предупреждения'**
  String get planWarningsTitle;

  /// S8: заголовок слоя допущений, капс поднимает виджет (SPEC AG-0015 §3).
  ///
  /// In ru, this message translates to:
  /// **'Допущения'**
  String get planAssumptionsTitle;

  /// S8: действие у допущения. Поведение — AG-0017, пока заглушка.
  ///
  /// In ru, this message translates to:
  /// **'Это не так'**
  String get planAssumptionWrong;

  /// S8: капс над шагами «Шаг 1…N», счётчик добавляет SectionCaps; групп СЕЙЧАС · ПОТОМ · ЕСЛИ нет (D73). Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Шаги'**
  String get planStepsCaps;

  /// S8: действие шага `switch_status: not_opened` в слоте action (иконка swap_horiz) — смена статуса дела, когда лист потеряли приставы. Подпись клиента, К-35 в (AG-0048, D84).
  ///
  /// In ru, this message translates to:
  /// **'Изменить статус на «Не возбуждено»'**
  String get planSwitchStatusNotOpened;

  /// S8: кнопка у шага-ветки — правка подачи документа шага `depends_on_step` (S4.5b) или S9 для отметки (отзыв клиента 02.11). Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Пришёл ответ'**
  String get planReplyArrived;

  /// S8 план устарел (D73): плашка над резюме, текст — как на S3 (`casesHubStaleBanner`). Дата — последнее изменение дела. Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Факты изменились {date} — план собран до этого. Пересобрать займёт около 20 секунд.'**
  String planStaleBanner(String date);

  /// S8 план устарел (D73): действие плашки — S5 поверх S8. Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Обновить план'**
  String get planStaleBannerAction;

  /// S8: подсказка о способе подачи в ОСП — над первым шагом с документом линии ФССП (адресат `osp`, `ufssp`, `fssp` или незнакомый; у прокуратуры, ФНС и прочих подсказки нет), в основных шагах и в каждом разделе блока (AG-0044, SPEC §3; D89). В разделе блока с плашкой `submit_hint` в банке — её текст, в плане «Не возбуждено» над заявлением — `planSubmitHintNotOpened`. Сжатый текст инструкции клиента «как направлять ходатайства и жалобы», «Способ отправки». Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'Ходатайства отправляйте почтой 1 классом с описью вложения и почтовым идентификатором или отдавайте в канцелярию ОСП под штамп: срок ответа 13 рабочих дней — со дня штампа. Жалобы в ГУФССП и выше — только почтой.'**
  String get planSubmitHint;

  /// S8 (AG-0054, D89): подсказка о подаче в основных шагах при «Не возбуждено» — над первым документом в ОСП, который не жалоба (заявление о возбуждении с листом): срок возбуждения 6 рабочих дней (3 + 3, ст. 30 ФЗ-229, ответ клиента 27.11 п. 1, чек-лист 3.3) вместо 13. Наш текст по `planSubmitHint` — на просмотр клиенту, ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Заявление с исполнительным листом отправляйте почтой 1 классом с описью вложения и почтовым идентификатором или отдавайте в канцелярию ОСП под штамп: на возбуждение производства — 6 рабочих дней (3 + 3) со дня получения листа ОСП.'**
  String get planSubmitHintNotOpened;

  /// S8 (AG-0044): подсказка о способе подачи в суд — над первым шагом с документом, у которого адресат `court` (иски, заявления и жалобы в суд), в основных шагах и в каждом разделе блока. Текст клиента, К-3 (ответы 16.11), SPEC AG-0044 §3.
  ///
  /// In ru, this message translates to:
  /// **'Подать в канцелярию районного суда лично под штамп, либо через портал ГАС \"Правосудие\" (электронно), либо почтой с описью вложения.'**
  String get planSubmitHintCourt;

  /// S8: пилюля строки документа со статусом `missing`, капс поднимает виджет (SPEC AG-0015 §3.1).
  ///
  /// In ru, this message translates to:
  /// **'Нужны данные'**
  String get planDocMissing;

  /// S8 (SPEC AG-0022 §4): пилюля строки документа, поданного по этому плану, тон done; капс делает StatusPill.
  ///
  /// In ru, this message translates to:
  /// **'Подано'**
  String get planDocSubmitted;

  /// S8-wait: бейдж шага ожидания «ОТВЕТ ДО 12 ОКТЯБРЯ» — капс поднимает виджет (SPEC AG-0015 §4).
  ///
  /// In ru, this message translates to:
  /// **'Ответ до {date}'**
  String planWaitBadge(String date);

  /// S8 (D74): бейдж срока самого взыскателя у шага не `wait` — «ПОДАТЬ ДО 14 НОЯБРЯ», тон primary; капс поднимает SubmitBadge (макет AG-0035, П5).
  ///
  /// In ru, this message translates to:
  /// **'Подать до {date}'**
  String planSubmitBadge(String date);

  /// S8 (D74, D82): заголовок плашки юриста — `lawyer_required` или плашки банка tone `lawyer` без своего заголовка; под ним текст и «Обратиться к юристу» (SPEC AG-0047 §5). Наш текст — ⏳ Q72, К-41.
  ///
  /// In ru, this message translates to:
  /// **'Нужна помощь юриста'**
  String get planNoteLawyerTitle;

  /// S8 (SPEC AG-0054 §1): кнопка шага-отметки (`PlanStep.ask`, D89), когда ответов ещё нет — открывает S7 с вопросами отметки. Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Отметить'**
  String get planStepMarkAction;

  /// S8 (SPEC AG-0054 §1): кнопка шага-отметки, когда ответ есть хотя бы на один показанный вопрос набора. Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Изменить отметку'**
  String get planStepMarkChange;

  /// S8 (SPEC AG-0054 §1): подпись панели ответов на шаге-отметке; капс поднимает виджет. Строки — вопросы и варианты банка. Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Вы отметили'**
  String get planStepMarkCaption;

  /// S8 (SPEC AG-0054 §1): ответ «Да» с датой на шаге-отметке — подпись раскрытия банка и дата ДД.ММ.ГГГГ: «Дата наложения ареста: 14.11.2026». Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'{label}: {date}'**
  String planStepMarkDateAnswer(String label, String date);

  /// S8 (SPEC AG-0054 §3): заголовок плашки «Срок ещё не истёк» (`not_before`, D89); текст плашки — клиента по коду `not_expired_yet`. Дата — «9 декабря». Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Срок по закону — до {date}'**
  String planNotBeforeTitle(String date);

  /// S8 (D74): заголовок чек-листа шага только для чтения; пункты — тексты клиента по `checklist_id` (макет AG-0035, П7). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Что приложить'**
  String get planChecklistTitle;

  /// S8 (D74): разделитель вариантов «или» в шаге; капс поднимает StepAlternatives (макет AG-0035, П7).
  ///
  /// In ru, this message translates to:
  /// **'или'**
  String get planAlternativesOr;

  /// S8 (D74): «Открыть сайт» шага — `fssp_osp_search`, поиск ОСП на сайте ФССП. Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Поиск отдела ФССП'**
  String get planLinkFsspOspSearch;

  /// S8 (D74): «Открыть сайт» шага — `fssp_ip_database`, банк данных исполнительных производств. Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Банк данных ФССП'**
  String get planLinkFsspIpDatabase;

  /// S8 (D74, SPEC AG-0047 §2, §11): «Открыть сайт» шага — `rosim_regional`, общий rosim.gov.ru (сайты ТУ по регионам — ⏳ Q76 (4)); он же в «Открыть сайт {site}» шита инструкции. Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'ТУ Росимущества'**
  String get planLinkRosimRegional;

  /// S8 (D74, SPEC AG-0047 §2, §11): «Открыть сайт» шага — `torgi_gov_lots`, реестр лотов torgi.gov.ru. Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'torgi.gov.ru'**
  String get planLinkTorgiGovLots;

  /// S8 (D74, SPEC AG-0047 §7): «Открыть сайт» шага — `alimony_indexation_calc`, калькулятор индексации алиментов в твёрдой сумме. Подпись клиента «Калькулятор индексации (если алименты в ТДС)» (З 09.11, К-18) — без скобок, условие второй строкой.
  ///
  /// In ru, this message translates to:
  /// **'Калькулятор индексации'**
  String get planLinkAlimonyIndexationCalc;

  /// S8 (SPEC AG-0047 §7): условие второй строкой `SiteRow` у `alimony_indexation_calc` — скобка подписи клиента (З 09.11, К-18).
  ///
  /// In ru, this message translates to:
  /// **'если алименты в ТДС'**
  String get planLinkAlimonyIndexationCalcCondition;

  /// S8 (D74, SPEC AG-0047 §7): «Открыть сайт» шага — `rosstat_salaries`, таблица Росстата по СЗП. Подпись клиента «Таблица СЗП Росстата (если алименты в долях, а должник не работает)» (З 09.11, К-18) — без скобок.
  ///
  /// In ru, this message translates to:
  /// **'Таблица СЗП Росстата'**
  String get planLinkRosstatSalaries;

  /// S8 (SPEC AG-0047 §7): условие второй строкой `SiteRow` у `rosstat_salaries` — скобка подписи клиента (З 09.11, К-18).
  ///
  /// In ru, this message translates to:
  /// **'если алименты в долях, а должник не работает'**
  String get planLinkRosstatSalariesCondition;

  /// S8 (D82, AG-0047): «Открыть сайт» шага — `fssp_wanted_search`, реестр розыска ФССП. Текст — как у ссылки S4.6 `intakeDebtorWantedLink` (⏳ Q55); своего у клиента нет.
  ///
  /// In ru, this message translates to:
  /// **'Проверить в реестре розыска'**
  String get planLinkFsspWantedSearch;

  /// S8 (D74): «Открыть сайт» шага — `penalty_calc`, калькулятор неустойки по алиментам (макет AG-0035, П7).
  ///
  /// In ru, this message translates to:
  /// **'Калькулятор неустойки'**
  String get planLinkPenaltyCalc;

  /// S8 «Действий не требуется» (D74): план `no_action` без шагов — заголовок под зелёной галочкой, ниже суть от модели (макет AG-0035, П9; текст из ТЗ).
  ///
  /// In ru, this message translates to:
  /// **'Действий не требуется'**
  String get planNoActionTitle;

  /// S8: срок шага с посчитанной датой, строкой под телом шага. Черновик — в макете текста нет (AG-0015).
  ///
  /// In ru, this message translates to:
  /// **'до {date}'**
  String planDeadlineDate(String date);

  /// S8: относительный срок в рабочих днях — «13 раб. дней» (анализ AG-0015).
  ///
  /// In ru, this message translates to:
  /// **'{days, plural, one{{days} раб. день} few{{days} раб. дня} many{{days} раб. дней} other{{days} раб. дня}}'**
  String planDeadlineWorkingDays(int days);

  /// S8: относительный срок в сутках — «10 суток» (architecture §6). Черновик (AG-0015).
  ///
  /// In ru, this message translates to:
  /// **'{days, plural, one{{days} сутки} few{{days} суток} many{{days} суток} other{{days} суток}}'**
  String planDeadlineCalendarDays(int days);

  /// S8: относительный срок от вручения — «13 раб. дней с вручения» (анализ AG-0015).
  ///
  /// In ru, this message translates to:
  /// **'{amount} с вручения'**
  String planDeadlineFromDelivery(String amount);

  /// S8: относительный срок от ответа (`from: refusal` — от `response_at`, дня получения копии, D89; SPEC AG-0054 §6). Было «с отказа». Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'{amount} с вручения копии'**
  String planDeadlineFromRefusal(String amount);

  /// S8 (SPEC AG-0054 §6): относительный срок от даты наложения ареста (`from: arrest_imposed`, D89) — «1 месяц с наложения ареста». Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'{amount} с наложения ареста'**
  String planDeadlineFromArrestImposed(String amount);

  /// S8 (SPEC AG-0054 §6): относительный срок от даты оценки (`from: appraisal_done`, D89) — «20 раб. дней с оценки». Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'{amount} с оценки'**
  String planDeadlineFromAppraisalDone(String amount);

  /// S8 (SPEC AG-0054 §6): относительный срок от даты получения определения по КоАП (`from: ruling_received`, D89) — «10 суток с получения определения». Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'{amount} с получения определения'**
  String planDeadlineFromRulingReceived(String amount);

  /// S8 (SPEC AG-0054 §6): относительный срок в месяцах (`kind: months`, ст. 16 ФЗ-229, D89) — «1 месяц». Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'{months, plural, one{{months} месяц} few{{months} месяца} many{{months} месяцев} other{{months} месяца}}'**
  String planDeadlineMonths(int months);

  /// S8: относительный срок возбуждения от получения листа ОСП (`from: writ_received`). Черновик под ⏳ Q55 (AG-0034, D73).
  ///
  /// In ru, this message translates to:
  /// **'{amount} с получения листа'**
  String planDeadlineFromWritReceived(String amount);

  /// S8: кнопка липкой панели. Пока заглушка.
  ///
  /// In ru, this message translates to:
  /// **'Ситуация изменилась'**
  String get planSituationChanged;

  /// S8: главная кнопка липкой панели — архив готовых документов «сейчас» и «потом» (AG-0017, D56).
  ///
  /// In ru, this message translates to:
  /// **'Скачать все'**
  String get planDownloadAll;

  /// S8-wait: подпись под кнопкой (SPEC AG-0015 §6).
  ///
  /// In ru, this message translates to:
  /// **'Скачивать нечего: документы появятся, когда придёт ответ'**
  String get planNothingToDownload;

  /// S8 «Скачать все»: имя архива в системном «Сохранить», дата плана ДД.ММ.ГГГГ. ФИО нет — ПДн (AG-0017, D56).
  ///
  /// In ru, this message translates to:
  /// **'Документы по алиментам {date}.zip'**
  String planArchiveName(String date);

  /// S8: заголовок sheet неполного комплекта — сколько документов готово из всех «сейчас» и «потом» (макет AG-0017, кадр 2). ⏳ продукт.
  ///
  /// In ru, this message translates to:
  /// **'Готово {ready} из {total}'**
  String planDownloadSheetTitle(int ready, int total);

  /// S8: пояснение sheet неполного комплекта (макет AG-0017, кадр 2; число цифрой). ⏳ продукт.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} документ не войдёт в архив: для него не хватает данных.} few{{count} документа не войдут в архив: для них не хватает данных.} many{{count} документов не войдут в архив: для них не хватает данных.} other{{count} документа не войдут в архив: для них не хватает данных.}}'**
  String planDownloadSheetMessage(int count);

  /// S8: капс-заголовок списка «НУЖНЫ ДАННЫЕ» в sheet неполного комплекта (макет AG-0017, кадр 2).
  ///
  /// In ru, this message translates to:
  /// **'Не войдут в архив'**
  String get planDownloadSheetCaps;

  /// S8: главная кнопка sheet неполного комплекта — архив без «нужны данные» (макет AG-0017, кадр 2).
  ///
  /// In ru, this message translates to:
  /// **'Скачать готовые'**
  String get planDownloadReady;

  /// S8: вторая кнопка sheet неполного комплекта — S9 первого документа с «нужны данные» (макет AG-0017, кадр 2).
  ///
  /// In ru, this message translates to:
  /// **'Дозаполнить'**
  String get planDownloadFillIn;

  /// S8: тост — архив сохранён, собрались все документы (SPEC AG-0017 §2). ⏳ продукт.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Скачан {count} документ} few{Скачано {count} документа} many{Скачано {count} документов} other{Скачано {count} документа}}'**
  String planDownloadDone(int count);

  /// S8: тост — архив сохранён, но часть документов не собралась; называет первый (SPEC AG-0017 §3). ⏳ продукт.
  ///
  /// In ru, this message translates to:
  /// **'Скачано {saved} из {attempted}. «{title}» не собрался — откройте его и повторите'**
  String planDownloadPartial(int saved, int attempted, String title);

  /// S8: тост — не собрался ни один документ или архив не сохранился (SPEC AG-0017 §3). ⏳ продукт.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось собрать документы. Проверьте интернет и повторите'**
  String get planDownloadFailed;

  /// S8: действие тоста — к документу, который не собрался или которому не хватает данных (S9).
  ///
  /// In ru, this message translates to:
  /// **'Открыть'**
  String get planDownloadOpen;

  /// S8: тост — один документ сохранён (иконка download в строке). ⏳ продукт, макета нет (AG-0017).
  ///
  /// In ru, this message translates to:
  /// **'Документ скачан'**
  String get planDocumentDownloaded;

  /// S8: тост — бэкенд ответил missing_fields на документ, который S8 считал готовым. ⏳ продукт (AG-0017).
  ///
  /// In ru, this message translates to:
  /// **'Для документа не хватает данных'**
  String get planDocumentMissingFields;

  /// S8: тост — один документ не скачался: сеть, сервер. ⏳ продукт (AG-0017).
  ///
  /// In ru, this message translates to:
  /// **'Не удалось скачать документ. Проверьте интернет и повторите'**
  String get planDocumentDownloadFailed;

  /// S8-stop: заголовок шапки (SPEC AG-0015 §5).
  ///
  /// In ru, this message translates to:
  /// **'Разбор остановлен'**
  String get planStopTitle;

  /// S8-stop: подзаголовок шапки — название дела и дата окончания хода (SPEC AG-0015 §5).
  ///
  /// In ru, this message translates to:
  /// **'{debtor} · {date}'**
  String planStopSubtitle(String debtor, String date);

  /// S8-stop: заголовок AlertCard (SPEC AG-0015 §6).
  ///
  /// In ru, this message translates to:
  /// **'Здесь нужен юрист'**
  String get planStopAlertTitle;

  /// S8-stop — главная кнопка AlertCard, и `LawyerButton` в плашке юриста шага (SPEC AG-0047 §5): открывает шит с контактами юриста клиента (Q40 ✅, К-7). Текст клиента — правило 5 «Административного иска».
  ///
  /// In ru, this message translates to:
  /// **'Обратиться к юристу'**
  String get planStopFindLawyer;

  /// S8 (SPEC AG-0047 §5): заголовок шита с контактами юриста — один шит на плашку юриста и S8-stop. Текст клиента — правило 5.
  ///
  /// In ru, this message translates to:
  /// **'Обратиться к юристу'**
  String get planLawyerSheetTitle;

  /// S8, шит юриста: строка контакта — мессенджер; под ним — @pravogolik (К-7). Название сервиса; и подстановка в «Не удалось открыть {messenger}».
  ///
  /// In ru, this message translates to:
  /// **'Telegram'**
  String get planLawyerTelegram;

  /// S8, шит юриста: строка контакта — мессенджер; под ним — номер клиента (К-7). Название сервиса; и подстановка в «Не удалось открыть {messenger}».
  ///
  /// In ru, this message translates to:
  /// **'Max'**
  String get planLawyerMax;

  /// S8, шит юриста: главная кнопка primaryGlow — чат @pravogolik (SPEC AG-0047 §5). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'Написать в Telegram'**
  String get planLawyerWriteTelegram;

  /// S8, шит юриста: вторая кнопка secondary — чат Max по номеру (SPEC AG-0047 §5). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'Написать в Max'**
  String get planLawyerWriteMax;

  /// S8, шит юриста: тост neutral с `error` — мессенджер не открылся, шит остаётся открытым (SPEC AG-0047 §5). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть {messenger}'**
  String planLawyerOpenFailed(String messenger);

  /// S8 (SPEC AG-0047 §3): заголовок шита пошаговой инструкции клиента; подзаголовок — `subtitle` инструкции из банка («В ТУ Росимущества вашего региона»). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'Как подать обращение'**
  String get planHowToSheetTitle;

  /// S8, шит инструкции: кнопка внизу — сайт инструкции; {site} — подпись сайта шага («ТУ Росимущества» → «Открыть сайт ТУ Росимущества», SPEC AG-0047 §3). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'Открыть сайт {site}'**
  String planHowToOpenSite(String site);

  /// S8, шит инструкции: кнопка цитаты `CopyQuote` (SPEC AG-0047 §3). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'Скопировать'**
  String get planQuoteCopy;

  /// S8, шит инструкции: кнопка цитаты на 2 секунды после копирования, с галочкой (SPEC AG-0047 §3). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'Скопировано'**
  String get planQuoteCopied;

  /// S8, шит инструкции: тост после «Скопировать» (SPEC AG-0047 §3). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'Текст скопирован'**
  String get planQuoteCopiedToast;

  /// S8 (SPEC AG-0047 §4): заголовок `GuideFileRow` — PDF клиента по ссылке `admin_claim_guide`; обычное, скачивается и ошибка. Текст клиента — правило 4 «Административного иска» (⏳ Q76 (2)).
  ///
  /// In ru, this message translates to:
  /// **'Скачать инструкцию по иску (PDF)'**
  String get planGuideTitle;

  /// S8, `GuideFileRow`: заголовок, когда файл скачан и лежит на устройстве (SPEC AG-0047 §4). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'Инструкция по иску (PDF)'**
  String get planGuideTitleDownloaded;

  /// S8, `GuideFileRow`: вторая строка обычного состояния, размер известен — «1,2 МБ» (SPEC AG-0047 §4). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'PDF · {size} · для вас, в суд не подаётся'**
  String planGuideCaption(String size);

  /// S8, `GuideFileRow`: вторая строка обычного состояния, размер неизвестен (SPEC AG-0047 §4). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'PDF · для вас, в суд не подаётся'**
  String get planGuideCaptionNoSize;

  /// S8, `GuideFileRow`: вторая строка, пока файл скачивается; строка не нажимается (SPEC AG-0047 §4). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'Скачивается…'**
  String get planGuideDownloading;

  /// S8, `GuideFileRow`: вторая строка — файл на устройстве (SPEC AG-0047 §4). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'Скачано · {size}'**
  String planGuideDownloaded(String size);

  /// S8, `GuideFileRow`: действие справа у скачанного файла — системный просмотр PDF (SPEC AG-0047 §4). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'Открыть'**
  String get planGuideOpen;

  /// S8, `GuideFileRow`: вторая строка `error` — файл не скачался; справа «Повторить» (`commonRetry`, SPEC AG-0047 §4). Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'Не скачалось. Проверьте интернет'**
  String get planGuideFailed;

  /// S8 (SPEC AG-0047 §6): единственная кнопка `AlertCard` neutral «Досудебный этап не пройден» — прокрутка к первому шагу жалоб основного плана. Текст клиента — К-10. Заголовок и текст предупреждения — из банка (`pretrial_not_passed`).
  ///
  /// In ru, this message translates to:
  /// **'Сначала подать жалобы'**
  String get planPretrialFirstComplaints;

  /// S8 (SPEC AG-0047 §6): пилюля error в слоте бейджа шага вместо «ПОДАТЬ ДО» — срок шага с `overdue_documents` прошёл; капс поднимает пилюля. Наш текст — К-41.
  ///
  /// In ru, this message translates to:
  /// **'Срок подачи прошёл'**
  String get planDeadlineOverdue;

  /// S8 (SPEC AG-0054 §6): пилюля error иска с прошедшим сроком, когда срок шага — в рабочих днях; число — из `deadline` шага. Текст клиента — ответ 10 от 27.11 «Срок подачи прошёл (10 рабочих дней)»; капс поднимает пилюля. Срок не в рабочих днях — `planDeadlineOverdue`.
  ///
  /// In ru, this message translates to:
  /// **'{days, plural, one{Срок подачи прошёл ({days} рабочий день)} few{Срок подачи прошёл ({days} рабочих дня)} many{Срок подачи прошёл ({days} рабочих дней)} other{Срок подачи прошёл ({days} рабочих дня)}}'**
  String planDeadlineOverdueDays(int days);

  /// S8 (SPEC AG-0047 §6): подпись под строкой документа из `overdue_documents` — ходатайство о восстановлении срока, показывается только при прошедшем сроке. Наш текст по смыслу правила 2 клиента — К-41.
  ///
  /// In ru, this message translates to:
  /// **'10 рабочих дней с последнего отказа прошли. Укажите уважительную причину и приложите доказательства'**
  String get planOverdueDocumentCaption;

  /// Размер файла в мегабайтах — «1,2 МБ» (SPEC AG-0047 §4); число форматирует `AppFileSize`.
  ///
  /// In ru, this message translates to:
  /// **'{size} МБ'**
  String commonFileSizeMb(String size);

  /// S8-stop: действие AlertCard — S5 с прошлым текстом ситуации (SPEC AG-0015 §2).
  ///
  /// In ru, this message translates to:
  /// **'Изменить ответ'**
  String get planStopEditAnswer;

  /// S8-stop: заголовок карточки, капс поднимает виджет (SPEC AG-0015 §5).
  ///
  /// In ru, this message translates to:
  /// **'Почему останавливаемся'**
  String get planStopWhyTitle;

  /// S8-stop: заголовок карточки, капс поднимает виджет (SPEC AG-0015 §5).
  ///
  /// In ru, this message translates to:
  /// **'Что можно сделать сейчас'**
  String get planStopCanDoTitle;

  /// S8-stop `abroad`: причина в AlertCard (SPEC AG-0015 §6).
  ///
  /// In ru, this message translates to:
  /// **'Должник за границей — приставы не помогут. Приложение не сможет собрать документы для этого случая.'**
  String get planStopReasonAbroad;

  /// S8-stop `abroad`: «Почему останавливаемся». ⏳ черновик — Q38 (AG-0015)
  ///
  /// In ru, this message translates to:
  /// **'Вы указали, что должник живёт или работает за границей. Для взыскания за рубежом нужны другие правила, в приложении их нет.'**
  String get planStopWhyAbroad;

  /// S8-stop `abroad`: строка «Что можно сделать сейчас». ⏳ черновик — Q38 (AG-0015)
  ///
  /// In ru, this message translates to:
  /// **'Сохраните исполнительный документ и копии поданных заявлений'**
  String get planStopCanDoAbroad1;

  /// S8-stop `abroad`: строка «Что можно сделать сейчас». ⏳ черновик — Q38 (AG-0015)
  ///
  /// In ru, this message translates to:
  /// **'Запишите, что известно о стране и работе должника'**
  String get planStopCanDoAbroad2;

  /// S8-stop `out_of_scope` и незнакомый `reason_code`: причина в AlertCard. ⏳ черновик — Q38 (AG-0015)
  ///
  /// In ru, this message translates to:
  /// **'Ситуация не подходит под алгоритмы приложения. Собрать документы для неё мы не сможем.'**
  String get planStopReasonOutOfScope;

  /// S8-stop `out_of_scope`: «Почему останавливаемся». ⏳ черновик — Q38 (AG-0015)
  ///
  /// In ru, this message translates to:
  /// **'То, что вы описали, не совпадает ни с одним сценарием приложения. Любой план здесь был бы догадкой.'**
  String get planStopWhyOutOfScope;

  /// S8-stop `out_of_scope`: строка «Что можно сделать сейчас». ⏳ черновик — Q38 (AG-0015)
  ///
  /// In ru, this message translates to:
  /// **'Проверьте ответы: возможно, где-то закралась ошибка'**
  String get planStopCanDoOutOfScope1;

  /// S8-stop `out_of_scope`: строка «Что можно сделать сейчас». ⏳ черновик — Q38 (AG-0015)
  ///
  /// In ru, this message translates to:
  /// **'Сохраните исполнительный документ и переписку с приставом'**
  String get planStopCanDoOutOfScope2;

  /// S8-stop `appeal_cassation`: причина в AlertCard. ⏳ черновик — Q38 (AG-0015)
  ///
  /// In ru, this message translates to:
  /// **'Нужно обжаловать решение суда — приложение с этим не работает.'**
  String get planStopReasonAppealCassation;

  /// S8-stop `appeal_cassation`: «Почему останавливаемся». ⏳ черновик — Q38 (AG-0015)
  ///
  /// In ru, this message translates to:
  /// **'Вы хотите оспорить решение суда. Это судебный процесс, а не работа с приставом.'**
  String get planStopWhyAppealCassation;

  /// S8-stop `appeal_cassation`: строка «Что можно сделать сейчас». ⏳ черновик — Q38 (AG-0015)
  ///
  /// In ru, this message translates to:
  /// **'Сохраните копию решения суда и отметьте, когда вы его получили'**
  String get planStopCanDoAppealCassation1;

  /// S8: подзаголовок шапки при незнакомом алгоритме — заголовком встаёт название дела (AG-0015). Черновик.
  ///
  /// In ru, this message translates to:
  /// **'План от {date}'**
  String planSubtitleNoAlgorithm(String date);

  /// S9 (SPEC AG-0021 §2): заголовок шапки.
  ///
  /// In ru, this message translates to:
  /// **'Документ'**
  String get documentTitle;

  /// S9 (SPEC AG-0021 §2): подзаголовок шапки — номер и название шага плана.
  ///
  /// In ru, this message translates to:
  /// **'Шаг {number} · {title}'**
  String documentSubtitle(int number, String title);

  /// S9 (SPEC AG-0021): подзаголовок шапки, если документа нет ни в одном шаге плана. ⏳ продукт.
  ///
  /// In ru, this message translates to:
  /// **'Документ плана'**
  String get documentSubtitleNoStep;

  /// S9 (SPEC AG-0021 §1): пилюля — N обязательных полей, которых не хватило шаблону.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Нужны данные · {count} поле} few{Нужны данные · {count} поля} many{Нужны данные · {count} полей} other{Нужны данные · {count} поля}}'**
  String documentPillMissing(int count);

  /// S9 (SPEC AG-0021 §1): пилюля собранного документа.
  ///
  /// In ru, this message translates to:
  /// **'Готов к подаче'**
  String get documentPillReady;

  /// S9 (SPEC AG-0021 §1): пилюля документа без шаблона.
  ///
  /// In ru, this message translates to:
  /// **'Шаблон готовится'**
  String get documentPillWait;

  /// S9 (SPEC AG-0021 §3): строка паспорта.
  ///
  /// In ru, this message translates to:
  /// **'Зачем'**
  String get documentPassportPurpose;

  /// S9 (SPEC AG-0021 §3): строка паспорта.
  ///
  /// In ru, this message translates to:
  /// **'Адресат'**
  String get documentPassportAddressee;

  /// S9 (SPEC AG-0021 §3): строка паспорта.
  ///
  /// In ru, this message translates to:
  /// **'Как подать'**
  String get documentPassportHowToSubmit;

  /// S9 (SPEC AG-0021 §3): строка паспорта, значение — бейдж срока.
  ///
  /// In ru, this message translates to:
  /// **'Срок ответа'**
  String get documentPassportResponseTerm;

  /// S9-submitted (макет AG-0022 #mkafter): пилюля над названием, дата подачи ДД.ММ.ГГГГ; капс делает StatusPill.
  ///
  /// In ru, this message translates to:
  /// **'Подано {date}'**
  String documentPillSubmitted(String date);

  /// S9-submitted (макет AG-0022 #mkafter): строка паспорта — канал и дата подачи.
  ///
  /// In ru, this message translates to:
  /// **'Подано'**
  String get documentPassportSubmitted;

  /// S9-submitted: значение строки «Подано» — лично под штамп.
  ///
  /// In ru, this message translates to:
  /// **'Лично, {date}'**
  String documentSubmittedInPerson(String date);

  /// S9-submitted: значение строки «Подано» — почтой, дата отправки. Формулировка не из макета — ⏳ Q24 (AG-0022).
  ///
  /// In ru, this message translates to:
  /// **'Почтой, {date}'**
  String documentSubmittedPost(String date);

  /// S9-submitted (макет AG-0022 #mkafter): строка паспорта, значение — бейдж даты; вместо «Срок ответа».
  ///
  /// In ru, this message translates to:
  /// **'Ответ до'**
  String get documentPassportResponseDue;

  /// S9-ready (SPEC AG-0021 §5): плашка с действием «Отметить»; число — срок шага working_days от вручения.
  ///
  /// In ru, this message translates to:
  /// **'{days, plural, one{После подачи отметьте дату — с неё пойдёт отсчёт {days} рабочего дня.} few{После подачи отметьте дату — с неё пойдёт отсчёт {days} рабочих дней.} many{После подачи отметьте дату — с неё пойдёт отсчёт {days} рабочих дней.} other{После подачи отметьте дату — с неё пойдёт отсчёт {days} рабочего дня.}}'**
  String documentMarkBanner(int days);

  /// S9-ready: плашка «Отметить», когда у шага нет срока в рабочих днях от вручения. Черновик — ⏳ Q24 (AG-0022).
  ///
  /// In ru, this message translates to:
  /// **'После подачи отметьте дату — с неё пойдёт отсчёт срока ответа.'**
  String get documentMarkBannerNoDays;

  /// S9-ready (SPEC AG-0021 §5): действие плашки — форма отметки подачи.
  ///
  /// In ru, this message translates to:
  /// **'Отметить'**
  String get documentMark;

  /// S9-submitted (макет AG-0022 #mkafter): ссылка — новая подача того же документа.
  ///
  /// In ru, this message translates to:
  /// **'Отметить ещё раз'**
  String get documentMarkAgain;

  /// S9 после отметки подачи (SPEC AG-0022 §5): тост, дата — «28 октября».
  ///
  /// In ru, this message translates to:
  /// **'Подача отмечена. Ответ ждём до {date}'**
  String documentMarkedToast(String date);

  /// S9 после отметки подачи, срок не посчитан (нет срока шага, сутки, от отказа). Черновик — ⏳ Q24 (AG-0022).
  ///
  /// In ru, this message translates to:
  /// **'Подача отмечена.'**
  String get documentMarkedToastNoDate;

  /// S9 (SPEC AG-0021 §3): строка паспорта на S9-wait вместо срока ответа.
  ///
  /// In ru, this message translates to:
  /// **'Когда подавать'**
  String get documentPassportWhenToSubmit;

  /// S9 (SPEC AG-0021 §3): адресат — пристав и ОСП из фактов дела.
  ///
  /// In ru, this message translates to:
  /// **'Пристав {name}, {osp}'**
  String documentAddresseeBailiff(String name, String osp);

  /// S9 (SPEC AG-0021 §3): адресат — пристав без ОСП.
  ///
  /// In ru, this message translates to:
  /// **'Пристав {name}'**
  String documentAddresseeBailiffOnly(String name);

  /// S9 (SPEC AG-0021): заголовок полей без группы шаблона.
  ///
  /// In ru, this message translates to:
  /// **'Дозаполните'**
  String get documentFillCaps;

  /// S9 (SPEC AG-0021 §5): подпись необязательного поля; label — подпись из шаблона.
  ///
  /// In ru, this message translates to:
  /// **'{label} · необязательно'**
  String documentFieldOptional(String label);

  /// S9 (SPEC AG-0021 §5): подпись под необязательным полем с условным абзацем; paragraph — из шаблона.
  ///
  /// In ru, this message translates to:
  /// **'Если оставить пустым, абзац {paragraph} не войдёт в документ.'**
  String documentFieldParagraph(String paragraph);

  /// S9 (SPEC AG-0021 §5): пустое обязательное поле.
  ///
  /// In ru, this message translates to:
  /// **'Без этого поля документ не сформировать'**
  String get documentFieldEmpty;

  /// S9 (SPEC AG-0021): дата не по маске или несуществующая — как в анкете.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте дату: такой нет'**
  String get documentFieldBadDate;

  /// S9 (SPEC AG-0021): число с буквами или знаками. ⏳ продукт.
  ///
  /// In ru, this message translates to:
  /// **'Введите только цифры'**
  String get documentFieldBadNumber;

  /// S9 (SPEC AG-0021 §6): 422 без текста от бэкенда. ⏳ продукт.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте это поле'**
  String get documentFieldRejected;

  /// S9 (SPEC AG-0021 §7): плашка реквизитов взыскателя (S9-pii). ⏳ ответ клиента 15.
  ///
  /// In ru, this message translates to:
  /// **'Данные попадут только в этот документ и не сохраняются в приложении.'**
  String get documentPiiBanner;

  /// S9 (AG-0026, D65): плашка над группой полей ГУФССП (notice ufssp_instruction) — сокращённая инструкция клиента (ответ 3); одобрена клиентом (ответ 3.2 от 14.10.2026, D67).
  ///
  /// In ru, this message translates to:
  /// **'Адрес и руководитель ГУФССП — не те, что у ОСП. Сайт ГУФССП региона (адрес оканчивается на fssp.gov.ru): меню → «Руководство» → «Руководство Главного управления». Адрес — меню → «Контакты» → «Перейти к разделу».'**
  String get documentUfsspBanner;

  /// S9 (AG-0026): действие плашки ГУФССП — сайт ГУФССП региона из анкеты во внешнем браузере. Черновик ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Открыть сайт'**
  String get documentUfsspOpenSite;

  /// S9 (AG-0026, D65): плашка lock над группой полей с notice document_only — новые обстоятельства о должнике; в факты и модель не попадают (ответ 11). Черновик ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Попадёт только в этот документ.'**
  String get documentOnlyBanner;

  /// S9 (SPEC AG-0021 §7): S9-wait.
  ///
  /// In ru, this message translates to:
  /// **'Шаблона пока нет'**
  String get documentWaitTitle;

  /// S9 (SPEC AG-0021 §7): S9-wait — без числа документов. ⏳ продукт.
  ///
  /// In ru, this message translates to:
  /// **'Документ входит в план, но его шаблон ещё проверяет юрист.'**
  String get documentWaitText;

  /// S9 (SPEC AG-0021 §4): главная кнопка дозаполнения.
  ///
  /// In ru, this message translates to:
  /// **'Сформировать документ'**
  String get documentBuild;

  /// S9 (SPEC AG-0021 §4): S9-ready.
  ///
  /// In ru, this message translates to:
  /// **'Поделиться'**
  String get documentShare;

  /// S9 (SPEC AG-0021 §4): S9-ready.
  ///
  /// In ru, this message translates to:
  /// **'Скачать .docx'**
  String get documentDownload;

  /// S9 (SPEC AG-0021 §6): тост сборки.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось собрать документ. Проверьте интернет и повторите'**
  String get documentBuildFailed;

  /// S9 (SPEC AG-0021 §6): тост скачивания и «Поделиться».
  ///
  /// In ru, this message translates to:
  /// **'Файл не сохранился. Повторите или выберите «Поделиться»'**
  String get documentFileFailed;

  /// S9 (SPEC AG-0021): ошибка открытия. ⏳ продукт.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть документ'**
  String get documentLoadErrorTitle;

  /// S9 (SPEC AG-0021): ошибка открытия с повтором. ⏳ продукт.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте интернет и повторите'**
  String get documentLoadErrorText;

  /// S9 (SPEC AG-0021): дела или шаблона нет (404), повтора нет. ⏳ продукт.
  ///
  /// In ru, this message translates to:
  /// **'Документ больше недоступен'**
  String get documentLoadErrorGoneText;

  /// S9 (SPEC AG-0021): кнопка на ошибке открытия. ⏳ продукт.
  ///
  /// In ru, this message translates to:
  /// **'Вернуться к плану'**
  String get documentBackToPlan;

  /// «Мои подачи» (AG-0023): заголовок шапки, строка входа на S8 и S9-submitted.
  ///
  /// In ru, this message translates to:
  /// **'Мои подачи'**
  String get submissionsTitle;

  /// «Мои подачи» (AG-0023): вкладка без счётчика (0).
  ///
  /// In ru, this message translates to:
  /// **'Активные'**
  String get submissionsTabActive;

  /// «Мои подачи» (AG-0023): вкладка со счётчиком.
  ///
  /// In ru, this message translates to:
  /// **'Активные {count}'**
  String submissionsTabActiveCount(int count);

  /// «Мои подачи» (AG-0023): вкладка без счётчика (0).
  ///
  /// In ru, this message translates to:
  /// **'С ответом'**
  String get submissionsTabAnswered;

  /// «Мои подачи» (AG-0023): вкладка со счётчиком.
  ///
  /// In ru, this message translates to:
  /// **'С ответом {count}'**
  String submissionsTabAnsweredCount(int count);

  /// «Мои подачи» (AG-0023): вкладка «Все» — без счётчика.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get submissionsTabAll;

  /// «Мои подачи» (AG-0023): липкая кнопка и действие пустого состояния.
  ///
  /// In ru, this message translates to:
  /// **'Отметить подачу'**
  String get submissionsMark;

  /// «Мои подачи» (AG-0023): нет подач — заголовок EmptyState.
  ///
  /// In ru, this message translates to:
  /// **'Подач пока нет'**
  String get submissionsEmptyTitle;

  /// «Мои подачи» (AG-0023): нет подач — текст EmptyState.
  ///
  /// In ru, this message translates to:
  /// **'Подали документ из плана — отметьте дату. С неё начнём считать срок ответа пристава.'**
  String get submissionsEmptyText;

  /// «Мои подачи» (AG-0023): пустая вкладка «Активные».
  ///
  /// In ru, this message translates to:
  /// **'Сейчас ничего не ждём. Ответы — во вкладке «С ответом».'**
  String get submissionsEmptyActive;

  /// «Мои подачи» (AG-0023): пустая вкладка «С ответом».
  ///
  /// In ru, this message translates to:
  /// **'Ответов пока нет. Когда пристав ответит, нажмите на подачу и отметьте ответ.'**
  String get submissionsEmptyAnswered;

  /// «Мои подачи» (AG-0023): нет сети, кэша нет — заголовок.
  ///
  /// In ru, this message translates to:
  /// **'Нет связи'**
  String get submissionsOfflineTitle;

  /// «Мои подачи» (AG-0023): нет сети — текст.
  ///
  /// In ru, this message translates to:
  /// **'Подачи загрузятся, когда интернет вернётся.'**
  String get submissionsOfflineText;

  /// «Мои подачи» (AG-0023): 5xx — заголовок.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить подачи'**
  String get submissionsServerTitle;

  /// «Мои подачи» (AG-0023): 5xx — текст.
  ///
  /// In ru, this message translates to:
  /// **'Попробуйте ещё раз через минуту.'**
  String get submissionsServerText;

  /// «Мои подачи» (AG-0023): 404 — заголовок.
  ///
  /// In ru, this message translates to:
  /// **'Дело не найдено'**
  String get submissionsNotFoundTitle;

  /// «Мои подачи» (AG-0023): 404 — текст.
  ///
  /// In ru, this message translates to:
  /// **'Его удалили или открыли по старой ссылке.'**
  String get submissionsNotFoundText;

  /// «Мои подачи» (AG-0023): 404 — действие, ведёт на S2.
  ///
  /// In ru, this message translates to:
  /// **'К списку дел'**
  String get submissionsNotFoundAction;

  /// «Мои подачи» (AG-0023): тост после удаления подачи.
  ///
  /// In ru, this message translates to:
  /// **'Подача удалена'**
  String get submissionsDeletedToast;

  /// «Мои подачи» (AG-0023): тост — 404 на правке или удалении. Черновик — ⏳ Q24 (AG-0023).
  ///
  /// In ru, this message translates to:
  /// **'Этой подачи уже нет — список обновили'**
  String get submissionsGoneToast;

  /// «Мои подачи» (AG-0023): подзаголовок карточки — лично.
  ///
  /// In ru, this message translates to:
  /// **'Подано лично {date}'**
  String submissionsSubmittedInPerson(String date);

  /// «Мои подачи» (AG-0023): подзаголовок карточки — почтой, вручено.
  ///
  /// In ru, this message translates to:
  /// **'Почтой {date}'**
  String submissionsSubmittedByPost(String date);

  /// «Мои подачи» (AG-0023): подзаголовок карточки — почтой, в пути.
  ///
  /// In ru, this message translates to:
  /// **'Почтой · отправлено {date}'**
  String submissionsSentByPost(String date);

  /// «Мои подачи» (AG-0023): подзаголовок карточки с ответом: «Подано лично D · ответ D».
  ///
  /// In ru, this message translates to:
  /// **'{submitted} · {answer}'**
  String submissionsSubtitleWithAnswer(String submitted, String answer);

  /// «Мои подачи» (AG-0023): ответ в подзаголовке.
  ///
  /// In ru, this message translates to:
  /// **'ответ {date}'**
  String submissionsAnswerReply(String date);

  /// «Мои подачи» (D67): справка в подзаголовке. Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'справка {date}'**
  String submissionsAnswerCertificate(String date);

  /// «Мои подачи» (D67): уведомление в подзаголовке. Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'уведомление {date}'**
  String submissionsAnswerNotice(String date);

  /// «Мои подачи» (AG-0023): отказ в подзаголовке.
  ///
  /// In ru, this message translates to:
  /// **'отказ {date}'**
  String submissionsAnswerRefusal(String date);

  /// «Мои подачи» (AG-0023): мотивированное определение (5.35.1 КоАП) в подзаголовке.
  ///
  /// In ru, this message translates to:
  /// **'определение {date}'**
  String submissionsAnswerDecision(String date);

  /// «Мои подачи» (AG-0023): отказ в возбуждении УД (157 УК) в подзаголовке.
  ///
  /// In ru, this message translates to:
  /// **'постановление {date}'**
  String submissionsAnswerResolution(String date);

  /// «Мои подачи» (AG-0023): статус карточки (капс поднимает кит).
  ///
  /// In ru, this message translates to:
  /// **'Ждём'**
  String get submissionsStatusWaiting;

  /// «Мои подачи» (AG-0023): статус карточки (капс поднимает кит).
  ///
  /// In ru, this message translates to:
  /// **'Проверка'**
  String get submissionsStatusCheck;

  /// «Мои подачи» (AG-0023): статус карточки (капс поднимает кит).
  ///
  /// In ru, this message translates to:
  /// **'Срок вышел'**
  String get submissionsStatusOverdue;

  /// «Мои подачи» (AG-0023): статус карточки (капс поднимает кит).
  ///
  /// In ru, this message translates to:
  /// **'В пути'**
  String get submissionsStatusInTransit;

  /// «Мои подачи» (AG-0023): статус карточки (капс поднимает кит).
  ///
  /// In ru, this message translates to:
  /// **'Отказ'**
  String get submissionsStatusRefusal;

  /// «Мои подачи» (AG-0023): статус карточки (капс поднимает кит).
  ///
  /// In ru, this message translates to:
  /// **'Определение'**
  String get submissionsStatusDecision;

  /// «Мои подачи» (AG-0023): статус карточки (капс поднимает кит).
  ///
  /// In ru, this message translates to:
  /// **'Отписка'**
  String get submissionsStatusFormalReply;

  /// «Мои подачи» (D67): статус карточки справки, тон как у отписки (капс поднимает кит). Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Справка'**
  String get submissionsStatusCertificate;

  /// «Мои подачи» (D67): статус карточки уведомления, тон как у отписки (капс поднимает кит). Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Уведомление'**
  String get submissionsStatusNotice;

  /// «Мои подачи» (AG-0023): статус карточки (капс поднимает кит).
  ///
  /// In ru, this message translates to:
  /// **'Выполнено'**
  String get submissionsStatusFulfilled;

  /// «Мои подачи» (AG-0023): статус карточки (капс поднимает кит).
  ///
  /// In ru, this message translates to:
  /// **'Направлено'**
  String get submissionsStatusSent;

  /// «Мои подачи» (AG-0023): мета под прогрессом — рабочие дни.
  ///
  /// In ru, this message translates to:
  /// **'{total, plural, one{{elapsed} из {total} рабочего дня} few{{elapsed} из {total} рабочих дней} many{{elapsed} из {total} рабочих дней} other{{elapsed} из {total} рабочих дней}}'**
  String submissionsElapsedWorkingDays(int elapsed, int total);

  /// «Мои подачи» (AG-0023): мета под прогрессом — сутки.
  ///
  /// In ru, this message translates to:
  /// **'{elapsed} из {total} суток'**
  String submissionsElapsedCalendarDays(int elapsed, int total);

  /// «Мои подачи» (AG-0023): мета справа — ждём ответа.
  ///
  /// In ru, this message translates to:
  /// **'ответ до {date}'**
  String submissionsResponseDue(String date);

  /// «Мои подачи» (AG-0023): мета справа — проверка 157 УК.
  ///
  /// In ru, this message translates to:
  /// **'решение до {date}'**
  String submissionsDecisionDue(String date);

  /// «Мои подачи» (AG-0023): мета справа — срок вышел.
  ///
  /// In ru, this message translates to:
  /// **'ответ был нужен до {date}'**
  String submissionsResponseOverdue(String date);

  /// «Мои подачи» (AG-0023): мета справа — срок проверки 157 УК вышел.
  ///
  /// In ru, this message translates to:
  /// **'решение было нужно до {date}'**
  String submissionsDecisionOverdue(String date);

  /// «Мои подачи» (AG-0023): мета справа — идёт срок жалобы на отказ.
  ///
  /// In ru, this message translates to:
  /// **'жалобу — до {date}'**
  String submissionsAppealDue(String date);

  /// «Мои подачи» (AG-0023): мета справа — идёт срок жалобы на определение.
  ///
  /// In ru, this message translates to:
  /// **'жалобу в суд — до {date}'**
  String submissionsCourtAppealDue(String date);

  /// «Мои подачи» (SPEC AG-0054 §4): подпись карточки «Ждём» у трека без срока — прокуратура, Минюст, Росимущество, уполномоченный (ответ 1 от 27.11); `term` — `response_term` каталога («до 30 дней»). Наш текст — ⏳ Q72.
  ///
  /// In ru, this message translates to:
  /// **'Срок ответа — {term}'**
  String submissionsResponseTerm(String term);

  /// «Мои подачи» (AG-0023): подпись карточки «Проверка» 157 УК.
  ///
  /// In ru, this message translates to:
  /// **'Обычно 3 суток. Могут продлить до 10, прокурор — до 30.'**
  String get submissionsCheckNote;

  /// «Мои подачи» (AG-0023): подпись карточки «В пути».
  ///
  /// In ru, this message translates to:
  /// **'Вручения ещё не было — срок не идёт.'**
  String get submissionsInTransitNote;

  /// «Мои подачи» (AG-0023): подпись карточки «Направлено».
  ///
  /// In ru, this message translates to:
  /// **'Сроки не отслеживаем — просто направляем.'**
  String get submissionsSentNote;

  /// «Мои подачи» (AG-0023): подпись карточки — срок жалобы истёк.
  ///
  /// In ru, this message translates to:
  /// **'Срок жалобы истёк {date}'**
  String submissionsAppealExpired(String date);

  /// «Мои подачи» (AG-0023): строка-выход «Срок вышел».
  ///
  /// In ru, this message translates to:
  /// **'Ответа нет в срок — основание для жалобы начальнику ОСП.'**
  String get submissionsExitOverdue;

  /// «Мои подачи» (AG-0023): строка-выход «Срок вышел» по 157 УК.
  ///
  /// In ru, this message translates to:
  /// **'Постановления нет в срок — основание для жалобы прокурору.'**
  String get submissionsExitOverdueDecision;

  /// «Мои подачи» (AG-0023): строка-выход «Отписка».
  ///
  /// In ru, this message translates to:
  /// **'Отписка — основание для жалобы начальнику ОСП.'**
  String get submissionsExitFormalReply;

  /// «Мои подачи» (D67): строка-выход «Справка» — дальше жалоба начальнику ОСП, как при отписке (ответ клиента 3.7). Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Справка — основание для жалобы начальнику ОСП.'**
  String get submissionsExitCertificate;

  /// «Мои подачи» (D67): строка-выход «Уведомление» — дальше жалоба начальнику ОСП, как при отписке (ответ клиента 3.7). Черновик — ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Уведомление — основание для жалобы начальнику ОСП.'**
  String get submissionsExitNotice;

  /// «Мои подачи» (AG-0023): строка-выход «Отказ».
  ///
  /// In ru, this message translates to:
  /// **'{days, plural, one{Жалоба на отказ — в течение {days} рабочего дня.} few{Жалоба на отказ — в течение {days} рабочих дней.} many{Жалоба на отказ — в течение {days} рабочих дней.} other{Жалоба на отказ — в течение {days} рабочих дней.}}'**
  String submissionsExitRefusal(int days);

  /// «Мои подачи» (AG-0023): строка-выход — определение по КоАП и постановление в рамках ФЗ-229 по 5.35.1 КоАП. У постановления это путь 1 из двух (К-26, ответы 16.11): второй — адм. иск, текст — ⏳ Q77 (D75).
  ///
  /// In ru, this message translates to:
  /// **'Жалоба в районный суд. Срок в сутках, выходные считаются.'**
  String get submissionsExitMotivated;

  /// «Мои подачи» (AG-0023): строка-выход — отказ в возбуждении УД по 157 УК.
  ///
  /// In ru, this message translates to:
  /// **'Обжаловать можно в любое время — прокурору или в суд.'**
  String get submissionsExitResolution;

  /// «Мои подачи» (AG-0023): строка-выход, когда документ-выход в плане; без него — текст как есть (SPEC §3.2).
  ///
  /// In ru, this message translates to:
  /// **'{text} Документ добавлен в план.'**
  String submissionsExitInPlan(String text);

  /// «Мои подачи» (AG-0023): кнопка карточки «Срок вышел».
  ///
  /// In ru, this message translates to:
  /// **'Открыть жалобу'**
  String get submissionsOpenComplaint;

  /// «Мои подачи» (AG-0023): действие строки-выхода.
  ///
  /// In ru, this message translates to:
  /// **'Открыть'**
  String get submissionsOpenExit;

  /// «Мои подачи» (AG-0023): ссылка карточки «Срок вышел».
  ///
  /// In ru, this message translates to:
  /// **'Ответ пришёл — отметить'**
  String get submissionsResponseArrived;

  /// «Мои подачи» (AG-0023): ссылка карточки «В пути».
  ///
  /// In ru, this message translates to:
  /// **'Добавить дату вручения'**
  String get submissionsAddDelivery;

  /// S8, строка «Мои подачи» (AG-0023 SPEC §1): подпись, когда у подачи вышел срок ответа — строка в ошибке.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Срок ответа вышел · {count} подача} few{Срок ответа вышел · {count} подачи} many{Срок ответа вышел · {count} подач} other{Срок ответа вышел · {count} подачи}}'**
  String planSubmissionsOverdue(int count);

  /// S8, строка «Мои подачи» (AG-0023 SPEC §1): подпись без ближайшего срока (письма в пути).
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} ждёт ответа} few{{count} ждут ответа} many{{count} ждут ответа} other{{count} ждут ответа}}'**
  String planSubmissionsWaiting(int count);

  /// S8, строка «Мои подачи» (AG-0023 SPEC §1): подпись — ближайший срок ответа.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} ждёт ответа · ближайший {date}} few{{count} ждут ответа · ближайший {date}} many{{count} ждут ответа · ближайший {date}} other{{count} ждут ответа · ближайший {date}}}'**
  String planSubmissionsWaitingNearest(int count, String date);

  /// S8, строка «Мои подачи» (AG-0023 SPEC §1): подпись — ближе всех срок жалобы.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} ждёт ответа · жалоба до {date}} few{{count} ждут ответа · жалоба до {date}} many{{count} ждут ответа · жалоба до {date}} other{{count} ждут ответа · жалоба до {date}}}'**
  String planSubmissionsWaitingAppeal(int count, String date);

  /// S8, строка «Мои подачи» (AG-0023 SPEC §1): подпись — ответа никто не ждёт, идёт срок жалобы. Черновик — ⏳ Q24 (AG-0023).
  ///
  /// In ru, this message translates to:
  /// **'Жалоба до {date}'**
  String planSubmissionsAppeal(String date);

  /// S9-ready: плашка «Отметить» — срок шага в сутках от вручения (SPEC AG-0023 §6.1).
  ///
  /// In ru, this message translates to:
  /// **'После подачи отметьте дату — с неё пойдёт отсчёт {days} суток.'**
  String documentMarkBannerCalendar(int days);

  /// S9-ready: плашка «Отметить» — у шага нет срока (SPEC AG-0023 §6.1).
  ///
  /// In ru, this message translates to:
  /// **'После подачи отметьте дату — сохраним подачу в «Мои подачи».'**
  String get documentMarkBannerNoDeadline;

  /// S9 после отметки: тост — срок в сутках, 157 УК (SPEC AG-0023 §6.1).
  ///
  /// In ru, this message translates to:
  /// **'Подача отмечена. Решение ждём до {date}'**
  String documentMarkedToastDecision(String date);

  /// S9-submitted: плашка входа в «Мои подачи» (AG-0022 #mkafter, AG-0023).
  ///
  /// In ru, this message translates to:
  /// **'Срок и ответ пристава отслеживаем в «Мои подачи».'**
  String get documentSubmissionsBanner;

  /// S9-submitted: действие плашки «Мои подачи».
  ///
  /// In ru, this message translates to:
  /// **'Открыть'**
  String get documentSubmissionsOpen;

  /// S2 (AG-0029): заголовок корневого экрана.
  ///
  /// In ru, this message translates to:
  /// **'Мои дела'**
  String get casesTitle;

  /// S2 (AG-0029): капс над карточкой «Сейчас». В sentence case — капсом его делает SectionCaps.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас'**
  String get casesNowCaps;

  /// S2 (AG-0029): капс над списком дел, счётчик добавляет SectionCaps — «ДЕЛА · 3».
  ///
  /// In ru, this message translates to:
  /// **'Дела'**
  String get casesListCaps;

  /// S2 (AG-0029): кнопка в нижней панели.
  ///
  /// In ru, this message translates to:
  /// **'Новое дело'**
  String get casesNewCase;

  /// S2 (AG-0029): заголовок карточки анкеты, по которой дело ещё не создано.
  ///
  /// In ru, this message translates to:
  /// **'Новое дело'**
  String get casesDraftTitle;

  /// S2 пусто (AG-0029, «02 Дела»): заголовок.
  ///
  /// In ru, this message translates to:
  /// **'Пока нет ни одного дела'**
  String get casesEmptyTitle;

  /// S2 пусто (AG-0029, «02 Дела»): текст.
  ///
  /// In ru, this message translates to:
  /// **'Заведите дело: короткая анкета, описание ситуации — и через минуту у вас план с документами.'**
  String get casesEmptyText;

  /// S2 пусто (AG-0029, «02 Дела»): действие, ведёт в анкету.
  ///
  /// In ru, this message translates to:
  /// **'Завести первое дело'**
  String get casesEmptyAction;

  /// S2 пусто (AG-0029): заголовок карточки. В sentence case — капсом его делает карточка.
  ///
  /// In ru, this message translates to:
  /// **'Что понадобится'**
  String get casesRequirementsTitle;

  /// S2 пусто (AG-0029): строка карточки «Что понадобится».
  ///
  /// In ru, this message translates to:
  /// **'Исполнительный лист или судебный приказ'**
  String get casesRequirementWrit;

  /// S2 пусто (AG-0029): строка карточки «Что понадобится».
  ///
  /// In ru, this message translates to:
  /// **'ФИО и дата рождения должника'**
  String get casesRequirementDebtor;

  /// S2 пусто (AG-0029): строка карточки «Что понадобится».
  ///
  /// In ru, this message translates to:
  /// **'Номер производства, если возбуждено'**
  String get casesRequirementCase;

  /// S2 (AG-0031, Д-104): нет сети, кэша нет — заголовок `EmptyState offline`. SPEC AG-0031 §5.
  ///
  /// In ru, this message translates to:
  /// **'Нет соединения'**
  String get casesOfflineTitle;

  /// S2 (AG-0031, Д-104): нет сети, кэша нет — текст. SPEC AG-0031 §5.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте интернет и повторите.'**
  String get casesOfflineText;

  /// S2 (AG-0031): 5xx, кэша нет — заголовок `EmptyState offline`. SPEC AG-0031 §5.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить дела'**
  String get casesServerTitle;

  /// S2 (AG-0031): 5xx, кэша нет — текст. SPEC AG-0031 §5.
  ///
  /// In ru, this message translates to:
  /// **'Попробуйте ещё раз через минуту.'**
  String get casesServerText;

  /// S2 (AG-0031, Д-104): нет сети, список из кэша — `Toast neutral wifi_off` с «Повторить». ANSWERS AG-0031.
  ///
  /// In ru, this message translates to:
  /// **'Нет связи — показываем последнее сохранённое'**
  String get casesStaleOfflineToast;

  /// S2 (AG-0031): 5xx, список из кэша — `Toast error` с «Повторить». SPEC AG-0031 §5–6.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось обновить дела'**
  String get casesStaleServerToast;

  /// S2 (AG-0029): «Новое дело» — законченную анкету не удалось дослать (сервер, хранилище). Нет сети — commonNoConnection. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось начать новое дело. Попробуйте ещё раз'**
  String get casesStartFailedToast;

  /// S2, S3 (AG-0029): две части подписи через точку.
  ///
  /// In ru, this message translates to:
  /// **'{first} · {second}'**
  String casesJoin(String first, String second);

  /// Пилюля карточки дела (AG-0030, Д-93): идёт ход модели.
  ///
  /// In ru, this message translates to:
  /// **'Идёт разбор'**
  String get casesPillProcessing;

  /// Пилюля карточки дела (AG-0029, start-2b): срок ответа вышел.
  ///
  /// In ru, this message translates to:
  /// **'Срок вышел'**
  String get casesPillOverdue;

  /// Пилюля карточки дела (AG-0029, start-2a).
  ///
  /// In ru, this message translates to:
  /// **'Нужны данные'**
  String get casesPillMissingData;

  /// Пилюля карточки дела (AG-0030 SPEC §1 #5): документы готовы, не поданы.
  ///
  /// In ru, this message translates to:
  /// **'К подаче'**
  String get casesPillReady;

  /// Пилюля карточки дела (AG-0029, S3 «план устарел»).
  ///
  /// In ru, this message translates to:
  /// **'План устарел'**
  String get casesPillStale;

  /// Пилюля карточки дела (AG-0029, start-2d).
  ///
  /// In ru, this message translates to:
  /// **'Черновик'**
  String get casesPillDraft;

  /// «Сейчас» (AG-0029, start-2b): срок ответа вышел — заголовок. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Подайте жалобу начальнику ОСП'**
  String get casesNowOverdueTitle;

  /// Пилюля карточки дела (AG-0030 SPEC §1 #2): ответ-выход — отказ, в том числе по 157 УК и с истёкшим сроком жалобы.
  ///
  /// In ru, this message translates to:
  /// **'Отказ'**
  String get casesPillRefusal;

  /// Пилюля карточки дела (AG-0030 SPEC §1 #2, Д-96 а): мотивированное определение.
  ///
  /// In ru, this message translates to:
  /// **'Определение'**
  String get casesPillRuling;

  /// Пилюля карточки дела (AG-0030 SPEC §1 #2, Д-96 б): отписка, справка, уведомление.
  ///
  /// In ru, this message translates to:
  /// **'Отписка'**
  String get casesPillFormalReply;

  /// Пилюля карточки дела (AG-0030 SPEC §1 #3): последний ход — stop.
  ///
  /// In ru, this message translates to:
  /// **'Нужен юрист'**
  String get casesPillLawyer;

  /// Пилюля карточки дела (AG-0030 SPEC §1 #7): WaitBadge — ждём ответа по подачам.
  ///
  /// In ru, this message translates to:
  /// **'Ждём ответ'**
  String get casesPillWaiting;

  /// Карточка дела (AG-0030 SPEC §2.1): дело перенесено из гостевого режима, до первого открытия. Капс рисует карточка.
  ///
  /// In ru, this message translates to:
  /// **'Последнее изменённое'**
  String get casesGuestMark;

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5): срок вышел.
  ///
  /// In ru, this message translates to:
  /// **'ответа нет с {date}'**
  String casesLineOverdue(String date);

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5): срок вышел, даты нет. Текст AG-0029 (шит) — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'срок ответа вышел'**
  String get casesLineOverdueNoDate;

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5): отказ, срок жалобы идёт; мета полной карточки у отказа и определения (Д-96 а).
  ///
  /// In ru, this message translates to:
  /// **'жалобу до {date}'**
  String casesLineAppeal(String date);

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5, Д-96 а): определение.
  ///
  /// In ru, this message translates to:
  /// **'жалобу в суд до {date}'**
  String casesLineRuling(String date);

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5): отписка, справка, уведомление — жалоба в плане.
  ///
  /// In ru, this message translates to:
  /// **'жалоба добавлена в план'**
  String get casesLineFormalReplyInPlan;

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5, Д-96 г): отписка, справка, уведомление — жалобы нет в плане.
  ///
  /// In ru, this message translates to:
  /// **'можно обжаловать'**
  String get casesLineFormalReplyNotInPlan;

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5, Д-96 в): отказ по 157 УК. ⚖ сверить с клиентом, ⏳ Q60 К-5.
  ///
  /// In ru, this message translates to:
  /// **'жалоба без срока'**
  String get casesLineAppealNoDeadline;

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5, Д-97): срок жалобы истёк. ⚖ ⏳ Q60 К-5.
  ///
  /// In ru, this message translates to:
  /// **'срок жалобы истёк {date}'**
  String casesLineAppealExpired(String date);

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5): stop.
  ///
  /// In ru, this message translates to:
  /// **'дальше нужен юрист'**
  String get casesLineStop;

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5, Д-99): нужны данные.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} документ ждёт данных} few{{count} документа ждут данных} many{{count} документов ждут данных} other{{count} документа ждут данных}}'**
  String casesLineMissing(int count);

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5): нужны данные, числа нет. Текст AG-0029 — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'документы ждут данных'**
  String get casesLineMissingNoCount;

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5, Д-99): к подаче.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} документ не подан} few{{count} документа не поданы} many{{count} документов не поданы} other{{count} документа не поданы}}'**
  String casesLineReady(int count);

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5): к подаче, числа нет. Черновик по SPEC §5, ⏳ Q63.
  ///
  /// In ru, this message translates to:
  /// **'документы не поданы'**
  String get casesLineReadyNoCount;

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5): план устарел.
  ///
  /// In ru, this message translates to:
  /// **'факты изменились {date}'**
  String casesLineStale(String date);

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5, Д-93): идёт разбор.
  ///
  /// In ru, this message translates to:
  /// **'собираем план'**
  String get casesLineAnalyzing;

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5): ждём ответ — ближайший срок; мета полной карточки.
  ///
  /// In ru, this message translates to:
  /// **'ответ до {date}'**
  String casesLineAwaiting(String date);

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5, Д-101): ждём ответ, все подачи в пути; count — подачи в ожидании.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, =1{письмо в пути · срок не идёт} other{письма в пути · срок не идёт}}'**
  String casesLineInTransit(int count);

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5): черновик, анкета на устройстве.
  ///
  /// In ru, this message translates to:
  /// **'анкета {step} из {total} · плана нет'**
  String casesLineDraftStep(int step, int total);

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5, Д-98): черновик без анкеты на этом устройстве.
  ///
  /// In ru, this message translates to:
  /// **'анкета на другом устройстве · плана нет'**
  String get casesLineDraftElsewhere;

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5): анкета закончена, плана и хода нет. Черновик, ⏳ Q63 Д-102.
  ///
  /// In ru, this message translates to:
  /// **'плана нет'**
  String get casesLineDraftNoPlan;

  /// Подпись карточки дела после «{должник} ·» (AG-0030 SPEC §5 §2, Д-94): полная карточка ждём ответ и выход — «{должник} · N подач».
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} подача} few{{count} подачи} many{{count} подач} other{{count} подачи}}'**
  String casesLineSubmissions(int count);

  /// Пилюля-счётчик карточки дела (AG-0030 SPEC §2, Д-95), капс рисует пилюля: выходы без поданной жалобы.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} жалоба} few{{count} жалобы} many{{count} жалоб} other{{count} жалобы}}'**
  String casesCounterAppeals(int count);

  /// Пилюля-счётчик карточки дела (AG-0030 SPEC §2, Д-95), капс рисует пилюля: документы ждут данных.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} ждёт данных} few{{count} ждут данных} many{{count} ждут данных} other{{count} ждут данных}}'**
  String casesCounterMissing(int count);

  /// Пилюля-счётчик карточки дела (AG-0030 SPEC §2, Д-95), капс рисует пилюля: готовые документы не поданы.
  ///
  /// In ru, this message translates to:
  /// **'{count} к подаче'**
  String casesCounterReady(int count);

  /// Пилюля-счётчик карточки дела (AG-0030 SPEC §2, Д-95), капс рисует пилюля: подачи ждут ответа.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} ждёт ответа} few{{count} ждут ответа} many{{count} ждут ответа} other{{count} ждут ответа}}'**
  String casesCounterAwaiting(int count);

  /// «Сейчас» (AG-0030 SPEC §5): срок вышел — текст. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Пристав не ответил в срок — срок вышел {date}.'**
  String casesNowOverdueText(String date);

  /// «Сейчас» (AG-0030 SPEC §5): срок вышел, даты нет — текст. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Пристав не ответил в срок.'**
  String get casesNowOverdueTextNoDate;

  /// «Сейчас» (AG-0030 SPEC §5): отказ, срок жалобы идёт — заголовок. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Подайте жалобу на отказ до {date}'**
  String casesNowRefusalTitle(String date);

  /// «Сейчас» (AG-0030 SPEC §5): отказ — текст. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Пришёл отказ. Жалоба на отказ — в течение 10 рабочих дней.'**
  String get casesNowRefusalText;

  /// «Сейчас» (AG-0030 SPEC §5, Д-96 а): определение — заголовок. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Подайте жалобу в суд до {date}'**
  String casesNowRulingTitle(String date);

  /// «Сейчас» (AG-0030 SPEC §5, Д-96 а): определение — текст. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Пришло определение. Срок в сутках, выходные считаются.'**
  String get casesNowRulingText;

  /// «Сейчас» (AG-0030 SPEC §5, Д-96 в): отписка, справка, уведомление — заголовок. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Подайте жалобу начальнику ОСП'**
  String get casesNowFormalReplyTitle;

  /// «Сейчас» (AG-0030 SPEC §5, Д-96 в): отписка — текст. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Пришла отписка — это основание для жалобы.'**
  String get casesNowFormalReplyText;

  /// «Сейчас» (AG-0030 SPEC §5, Д-96 в): отказ по 157 УК без срока — заголовок. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Обжалуйте отказ'**
  String get casesNowNoDeadlineTitle;

  /// «Сейчас» (AG-0030 SPEC §5, Д-96 в): отказ по 157 УК — текст. ⚖ сверить с клиентом, ⏳ Q60 К-5. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Пришёл отказ. Обжаловать можно в любое время — прокурору или в суд.'**
  String get casesNowNoDeadlineText;

  /// «Сейчас» (AG-0030 SPEC §5, Д-97): срок жалобы истёк — заголовок. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Подайте жалобу и попросите восстановить срок'**
  String get casesNowExpiredTitle;

  /// «Сейчас» (AG-0030 SPEC §5, Д-97): срок жалобы истёк — текст. ⚖ сверить с клиентом, ⏳ Q60 К-5. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Срок жалобы истёк {date}. Жалобу всё ещё можно подать — вместе с просьбой восстановить срок.'**
  String casesNowExpiredText(String date);

  /// «Сейчас» (AG-0030 SPEC §5, Д-96 г): выход есть в плане — последняя фраза текста.
  ///
  /// In ru, this message translates to:
  /// **'Документ добавлен в план.'**
  String get casesNowInPlan;

  /// «Сейчас» (AG-0030 SPEC §5): stop — заголовок. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Обратитесь к юристу'**
  String get casesNowLawyerTitle;

  /// «Сейчас» (AG-0030 SPEC §5): stop — текст. Текст AG-0045 SPEC §4 (D78), «наш текст» — ⏳ Q80.
  ///
  /// In ru, this message translates to:
  /// **'Ситуация выходит за рамки плана. Покажем, к кому обратиться.'**
  String get casesNowLawyerText;

  /// «Сейчас» (AG-0030 SPEC §5, Д-99): нужны данные — вторая фраза, при 0 опускается.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} документ уже готов.} few{{count} документа уже готовы.} many{{count} документов уже готовы.} other{{count} документа уже готовы.}}'**
  String casesNowMissingReady(int count);

  /// «Сейчас» (AG-0030 SPEC §5, Д-99): к подаче — заголовок.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Подайте {count} готовый документ} few{Подайте {count} готовых документа} many{Подайте {count} готовых документов} other{Подайте {count} готовых документа}}'**
  String casesNowSubmitTitle(int count);

  /// «Сейчас» (AG-0030 SPEC §5): к подаче — текст. AG-0045 (D78): дело — строкой NowCard.caseLabel, не в тексте.
  ///
  /// In ru, this message translates to:
  /// **'Скачайте, подайте и отметьте дату — с неё начнём считать срок.'**
  String get casesNowSubmitText;

  /// «Сейчас» (AG-0030 SPEC §5): план устарел — заголовок.
  ///
  /// In ru, this message translates to:
  /// **'Обновите план'**
  String get casesNowUpdateTitle;

  /// «Сейчас» (AG-0030 SPEC §5): план устарел — текст. AG-0045 (D78): дело — строкой NowCard.caseLabel, не в тексте.
  ///
  /// In ru, this message translates to:
  /// **'Факты изменились {date} — план собран до этого. Пересобрать займёт около 20 секунд.'**
  String casesNowUpdateText(String date);

  /// «Сейчас» (AG-0029, start-2a): документы ждут данных — заголовок. В макете — «…и подайте комплекс»: зависит от плана.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Дозаполните {count} документ} few{Дозаполните {count} документа} many{Дозаполните {count} документов} other{Дозаполните {count} документа}}'**
  String casesNowMissingTitle(int count);

  /// «Сейчас» (AG-0029): документы ждут данных, число неизвестно — заголовок. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'Дозаполните документы'**
  String get casesNowMissingTitleNoCount;

  /// «Сейчас» (AG-0029): документы готовы, число неизвестно — заголовок. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'Документы готовы к подаче'**
  String get casesNowReadyTitleNoCount;

  /// «Сейчас» (AG-0029, start-2b): строка под кнопкой, открывает шит.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Ещё {count} дело требует действия} few{Ещё {count} дела требуют действия} many{Ещё {count} дел требуют действия} other{Ещё {count} дела требуют действия}}'**
  String casesNowMore(int count);

  /// «Сейчас» и шит (AG-0029): кнопка — S9 жалобы.
  ///
  /// In ru, this message translates to:
  /// **'Открыть жалобу'**
  String get casesActionComplaint;

  /// «Сейчас» и шит (AG-0029, SPEC §3 п. 3): кнопка — S8 stop.
  ///
  /// In ru, this message translates to:
  /// **'Что делать дальше'**
  String get casesActionStop;

  /// «Сейчас» и шит (AG-0029): кнопка — S8.
  ///
  /// In ru, this message translates to:
  /// **'Дозаполнить'**
  String get casesActionFillIn;

  /// «Сейчас» и шит (AG-0029, SPEC §3 п. 5): кнопка — S8.
  ///
  /// In ru, this message translates to:
  /// **'Скачать'**
  String get casesActionDownload;

  /// «Сейчас» и шит (AG-0029, SPEC §3 п. 6): кнопка — S5.
  ///
  /// In ru, this message translates to:
  /// **'Обновить план'**
  String get casesActionUpdatePlan;

  /// Шит «Ещё N дел» (AG-0029, start-2c): заголовок.
  ///
  /// In ru, this message translates to:
  /// **'Требуют действия · {count}'**
  String casesSheetTitle(int count);

  /// S3 (AG-0029, «02 Дела»): подзаголовок шапки — дата плана.
  ///
  /// In ru, this message translates to:
  /// **'план от {date}'**
  String casesHubSubtitlePlan(String date);

  /// S3 (AG-0029, «02 Дела»): подзаголовок шапки — плана нет.
  ///
  /// In ru, this message translates to:
  /// **'черновик'**
  String get casesHubSubtitleDraft;

  /// S3 (AG-0029): подзаголовок шапки — stop. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'разбор остановлен'**
  String get casesHubSubtitleStop;

  /// S3 (AG-0029): сводка — ФИО должника нет. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'Должник не указан'**
  String get casesHubDebtorUnknown;

  /// S3 (AG-0029, «02 Дела»): сводка — дата рождения должника.
  ///
  /// In ru, this message translates to:
  /// **'род. {date}'**
  String casesHubDebtorBorn(String date);

  /// S3 (AG-0029): сумма в рублях, цифры с пробелами.
  ///
  /// In ru, this message translates to:
  /// **'{amount} ₽'**
  String casesRubles(String amount);

  /// S3 (AG-0029, «02 Дела»): подпись суммы долга с датой расчёта.
  ///
  /// In ru, this message translates to:
  /// **'долг на {date}'**
  String casesHubDebtAt(String date);

  /// S3 (AG-0029): подпись суммы долга без даты. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'долг'**
  String get casesHubDebt;

  /// S3 черновик (AG-0029, «02 Дела»): подпись «—» вместо суммы.
  ///
  /// In ru, this message translates to:
  /// **'долг не рассчитан'**
  String get casesHubDebtUnknown;

  /// S3 (AG-0029, «02 Дела»): номер производства.
  ///
  /// In ru, this message translates to:
  /// **'№ {number}'**
  String casesHubIpNumber(String number);

  /// S3 (AG-0029, «02 Дела»): исполнительный документ с датой.
  ///
  /// In ru, this message translates to:
  /// **'{type} от {date}'**
  String casesHubWritFrom(String type, String date);

  /// S3 (AG-0029, «02 Дела»): статус производства.
  ///
  /// In ru, this message translates to:
  /// **'ИП возбуждено'**
  String get casesEnforcementActive;

  /// S3 (AG-0029, «02 Дела»): статус производства.
  ///
  /// In ru, this message translates to:
  /// **'ИП не возбуждено'**
  String get casesEnforcementNotOpened;

  /// S3 (AG-0029): статус производства. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'ИП окончено'**
  String get casesEnforcementClosed;

  /// S3 (AG-0029): статус производства — «не знаю» или не заполнен. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'Статус ИП неизвестен'**
  String get casesEnforcementUnknown;

  /// S3 (AG-0029): вид исполнительного документа (лист → court_decision, Q28).
  ///
  /// In ru, this message translates to:
  /// **'Исполнительный лист'**
  String get casesWritList;

  /// S3 (AG-0029): вид исполнительного документа.
  ///
  /// In ru, this message translates to:
  /// **'Судебный приказ'**
  String get casesWritOrder;

  /// S3 (AG-0029, «02 Дела»): капс секции.
  ///
  /// In ru, this message translates to:
  /// **'Текущий план'**
  String get casesHubPlanCaps;

  /// S3 (AG-0029): подпись числа шагов в метрике.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{шаг} few{шага} many{шагов} other{шага}}'**
  String casesHubSteps(int count);

  /// S3 (AG-0029): подпись числа документов в метрике.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{документ} few{документа} many{документов} other{документа}}'**
  String casesHubDocuments(int count);

  /// S3 (AG-0029, «02 Дела»): подпись метрики.
  ///
  /// In ru, this message translates to:
  /// **'ближайший срок'**
  String get casesHubNearest;

  /// S3 (AG-0029, «02 Дела»): строка-переход на S8.
  ///
  /// In ru, this message translates to:
  /// **'Открыть план'**
  String get casesHubOpenPlan;

  /// S3 (AG-0029, «02 Дела»): мета строки «Открыть план».
  ///
  /// In ru, this message translates to:
  /// **'версия {version} · {date}'**
  String casesHubPlanMeta(int version, String date);

  /// S3 план устарел (AG-0029, «02 Дела»): строка-переход на S8.
  ///
  /// In ru, this message translates to:
  /// **'Открыть прежний план'**
  String get casesHubOpenOldPlan;

  /// S3 план устарел (AG-0029): мета строки.
  ///
  /// In ru, this message translates to:
  /// **'версия {version}'**
  String casesHubPlanVersion(int version);

  /// S3 план устарел (AG-0029, «02 Дела»): плашка. Дата — последнее изменение дела.
  ///
  /// In ru, this message translates to:
  /// **'Факты изменились {date} — план собран до этого. Пересобрать займёт около 20 секунд.'**
  String casesHubStaleBanner(String date);

  /// S3 план устарел (AG-0029): действие плашки — S5.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get casesHubStaleBannerAction;

  /// S3 (AG-0029): капс секции, счётчик добавляет SectionCaps.
  ///
  /// In ru, this message translates to:
  /// **'Документы'**
  String get casesHubDocumentsCaps;

  /// S3 (AG-0029, «02 Дела»): счётчик документов.
  ///
  /// In ru, this message translates to:
  /// **'готовы'**
  String get casesHubReady;

  /// S3 (AG-0029, «02 Дела»): счётчик документов.
  ///
  /// In ru, this message translates to:
  /// **'нужны данные'**
  String get casesHubMissing;

  /// S3 (AG-0029): строка-переход на S8 (S3.D нет, Д-87).
  ///
  /// In ru, this message translates to:
  /// **'Все документы'**
  String get casesHubAllDocuments;

  /// S3 черновик (AG-0029, «02 Дела»): карточка-призыв.
  ///
  /// In ru, this message translates to:
  /// **'Плана пока нет'**
  String get casesHubNoPlanTitle;

  /// S3 черновик (AG-0029, «02 Дела»): текст карточки-призыва.
  ///
  /// In ru, this message translates to:
  /// **'Опишите, что происходит, — через минуту будет план с документами.'**
  String get casesHubNoPlanText;

  /// S3 stop (AG-0029): карточка-призыв. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'Разбор остановлен'**
  String get casesHubStopTitle;

  /// S3 stop (AG-0029): текст карточки-призыва. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'План по этой ситуации не собран. Посмотрите, что делать дальше.'**
  String get casesHubStopText;

  /// S3 план есть (AG-0029, «02 Дела»): главная кнопка — S5.
  ///
  /// In ru, this message translates to:
  /// **'Ситуация изменилась'**
  String get casesHubSituationChanged;

  /// S3 план есть (AG-0029, «02 Дела»): подсказка под главной кнопкой.
  ///
  /// In ru, this message translates to:
  /// **'Расскажите, что изменилось — план пересоберём под новые факты'**
  String get casesHubSituationCaption;

  /// S3 черновик (AG-0029, «02 Дела»): главная кнопка — S5.
  ///
  /// In ru, this message translates to:
  /// **'Описать ситуацию'**
  String get casesHubDescribe;

  /// S3 план устарел (AG-0029, «02 Дела»): главная кнопка — S5.
  ///
  /// In ru, this message translates to:
  /// **'Обновить план'**
  String get casesHubUpdatePlan;

  /// S3 stop (AG-0029): главная кнопка — S8 stop.
  ///
  /// In ru, this message translates to:
  /// **'Что делать дальше'**
  String get casesHubWhatNext;

  /// S3 (AG-0029, «02 Дела»): капс секции.
  ///
  /// In ru, this message translates to:
  /// **'Факты дела'**
  String get casesHubFactsCaps;

  /// S3 (AG-0029, «02 Дела»): секция фактов.
  ///
  /// In ru, this message translates to:
  /// **'Стороны'**
  String get casesFactParties;

  /// S3 (AG-0029): сводка секции «Стороны». В макете — «Вы — взыскатель · должник …». Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'должник {name}'**
  String casesFactPartiesSummary(String name);

  /// S3 (AG-0029): ключ строки фактов.
  ///
  /// In ru, this message translates to:
  /// **'Взыскатель'**
  String get casesFactCreditor;

  /// S3 (AG-0029): ключ строки фактов.
  ///
  /// In ru, this message translates to:
  /// **'Должник'**
  String get casesFactDebtor;

  /// S3 (AG-0029): ключ строки фактов.
  ///
  /// In ru, this message translates to:
  /// **'Дата рождения'**
  String get casesFactBirthDate;

  /// S3 (AG-0029, «02 Дела»): секция фактов.
  ///
  /// In ru, this message translates to:
  /// **'Дети'**
  String get casesFactChildren;

  /// S3 (AG-0029): сводка секции «Дети». В макете — «Двое · 2014 и 2019 г. р.». Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Один ребёнок} few{{count} ребёнка} many{{count} детей} other{{count} ребёнка}}'**
  String casesFactChildrenSummary(int count);

  /// S3 (AG-0029, «02 Дела»): секция фактов.
  ///
  /// In ru, this message translates to:
  /// **'Исполнительный документ'**
  String get casesFactWrit;

  /// S3 (AG-0029): ключ строки фактов.
  ///
  /// In ru, this message translates to:
  /// **'Вид'**
  String get casesFactWritType;

  /// S3 (AG-0029): ключ строки фактов.
  ///
  /// In ru, this message translates to:
  /// **'Номер'**
  String get casesFactNumber;

  /// S3 (AG-0029): ключ строки фактов.
  ///
  /// In ru, this message translates to:
  /// **'Кем выдан'**
  String get casesFactIssuedBy;

  /// S3 (AG-0029): ключ строки фактов.
  ///
  /// In ru, this message translates to:
  /// **'Дата выдачи'**
  String get casesFactIssuedAt;

  /// S3 (AG-0029, «02 Дела»): секция фактов.
  ///
  /// In ru, this message translates to:
  /// **'Производство и долг'**
  String get casesFactEnforcement;

  /// S3 (AG-0029): ключ строки фактов.
  ///
  /// In ru, this message translates to:
  /// **'Статус'**
  String get casesFactStatus;

  /// S3 (AG-0029, «02 Дела»): ключ строки фактов.
  ///
  /// In ru, this message translates to:
  /// **'Номер ИП'**
  String get casesFactIpNumber;

  /// S3 (AG-0029): ключ строки фактов.
  ///
  /// In ru, this message translates to:
  /// **'Отдел'**
  String get casesFactOsp;

  /// S3 (AG-0029, «02 Дела»): ключ строки фактов.
  ///
  /// In ru, this message translates to:
  /// **'Пристав'**
  String get casesFactBailiff;

  /// S3 (AG-0034, D73): ключ строки фактов ветки «Не возбуждено». Черновик под ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Лист направлен в ОСП'**
  String get casesFactWritSent;

  /// S3 (AG-0034, D73): ключ строки фактов ветки «Не возбуждено». Черновик под ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Способ'**
  String get casesFactWritChannel;

  /// S3 (AG-0034, D73): ключ строки фактов ветки «Не возбуждено». Черновик под ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Получен ОСП'**
  String get casesFactWritReceivedAt;

  /// S3 (AG-0034, D73): ключ строки фактов ветки «Окончено». Черновик под ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Основание окончания'**
  String get casesFactClosedReason;

  /// S3 (AG-0034, D73): ключ строки фактов ветки «Окончено». Черновик под ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Терялся ли лист'**
  String get casesFactWritLost;

  /// S3 (AG-0034, D73): ключ строки фактов ветки «Окончено». Черновик под ⏳ Q55.
  ///
  /// In ru, this message translates to:
  /// **'Постановление об окончании'**
  String get casesFactClosingOrder;

  /// S3 (AG-0029, «02 Дела»): ключ строки фактов.
  ///
  /// In ru, this message translates to:
  /// **'Долг'**
  String get casesFactDebt;

  /// S3 (AG-0029, «02 Дела»): секция фактов.
  ///
  /// In ru, this message translates to:
  /// **'Прошлые подачи'**
  String get casesFactSubmissions;

  /// S3 (AG-0029): сводка секции «Прошлые подачи». Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} подача} few{{count} подачи} many{{count} подач} other{{count} подачи}}'**
  String casesFactSubmissionsSummary(int count);

  /// S3 (AG-0029): сводка пустой секции фактов. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'Не заполнено'**
  String get casesFactEmpty;

  /// S3 черновик (AG-0029, «02 Дела»): пилюля пустой секции — анкета.
  ///
  /// In ru, this message translates to:
  /// **'Заполнить'**
  String get casesFactFill;

  /// S3 (AG-0029): 404 — заголовок.
  ///
  /// In ru, this message translates to:
  /// **'Дело не найдено'**
  String get casesHubNotFoundTitle;

  /// S3 (AG-0029): 404 — текст.
  ///
  /// In ru, this message translates to:
  /// **'Его удалили или открыли по старой ссылке.'**
  String get casesHubNotFoundText;

  /// S3 (AG-0029): 404 — действие, ведёт на S2.
  ///
  /// In ru, this message translates to:
  /// **'К списку дел'**
  String get casesHubNotFoundAction;

  /// S3 (AG-0029): нет сети — заголовок.
  ///
  /// In ru, this message translates to:
  /// **'Нет связи'**
  String get casesHubOfflineTitle;

  /// S3 (AG-0031, Д-104): нет сети — текст под шапкой из кэша списка. SPEC AG-0031 §5.
  ///
  /// In ru, this message translates to:
  /// **'Дело откроется, когда интернет вернётся.'**
  String get casesHubOfflineText;

  /// S3 (AG-0029): 5xx — заголовок. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить дело'**
  String get casesHubServerTitle;

  /// S3 (AG-0029): 5xx — текст.
  ///
  /// In ru, this message translates to:
  /// **'Попробуйте ещё раз через минуту.'**
  String get casesHubServerText;

  /// S3 (AG-0029): заголовок шапки, пока дело грузится или не загрузилось; подзаголовок — «Мои дела». Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'Дело'**
  String get casesHubFallbackTitle;

  /// S3 (AG-0029, D68): главная кнопка, пока у дела идёт ход (`active_turn_id`) — ведёт на ожидание S6. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'Смотреть разбор'**
  String get casesHubOpenTurn;

  /// S3 (AG-0029): карточка-призыв, пока идёт ход. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'Идёт разбор'**
  String get casesHubProcessingTitle;

  /// S3 (AG-0029): текст карточки-призыва, пока идёт ход. Без обещания результата. Текста нет в макете — черновик, ⏳ Q61.
  ///
  /// In ru, this message translates to:
  /// **'Разбираем ситуацию — план появится, когда разбор закончится.'**
  String get casesHubProcessingText;

  /// Блок обязательного обновления (AG-0031, D70): заголовок. Ответ сервера 426, SPEC §5–6.
  ///
  /// In ru, this message translates to:
  /// **'Обновите приложение'**
  String get appUpdateTitle;

  /// Блок обязательного обновления (AG-0031): текст под заголовком, SPEC §6.
  ///
  /// In ru, this message translates to:
  /// **'В этой версии дела не загрузятся — мы изменили, как приложение получает данные. Всё, что вы сохранили, на месте.'**
  String get appUpdateText;

  /// Блок обязательного обновления (AG-0031): кнопка на iOS, SPEC §6.
  ///
  /// In ru, this message translates to:
  /// **'Обновить в App Store'**
  String get appUpdateAppStore;

  /// Блок обязательного обновления (AG-0031): кнопка на Android, SPEC §5, кадр `update`.
  ///
  /// In ru, this message translates to:
  /// **'Обновить в Google Play'**
  String get appUpdateGooglePlay;

  /// S1.1 (AG-0031, D70): тост `neutral lock` при открытии входа после 401 — refresh мёртв. SPEC AG-0031 §5, AG-0006 п. 10.
  ///
  /// In ru, this message translates to:
  /// **'Сеанс закончился. Войдите ещё раз'**
  String get authLoginSessionExpired;

  /// Общее (AG-0031): «Отмена» `text` в диалоге-вопросе.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get commonCancel;

  /// Общее (AG-0031, Д-112): `Toast error` на `409 case_archived` — форма закрывается, экран перечитывает дело.
  ///
  /// In ru, this message translates to:
  /// **'Дело завершили на другом устройстве — изменения не сохранились'**
  String get commonCaseArchivedElsewhere;

  /// Шит «Действия с делом» (AG-0031): пункт. SPEC AG-0031 §1, §6.
  ///
  /// In ru, this message translates to:
  /// **'Переименовать'**
  String get caseActionsRename;

  /// Шит «Действия с делом» (AG-0031): пункт. SPEC AG-0031 §1, §6.
  ///
  /// In ru, this message translates to:
  /// **'Завершить дело'**
  String get caseActionsArchive;

  /// Шит (AG-0031, Д-108): подпись неактивного «Завершить дело», пока идёт разбор.
  ///
  /// In ru, this message translates to:
  /// **'Дождитесь, пока соберём план'**
  String get caseActionsArchiveWait;

  /// Шит и липкая кнопка S3 завершённого дела (AG-0031). SPEC AG-0031 §4, §6.
  ///
  /// In ru, this message translates to:
  /// **'Вернуть в работу'**
  String get caseActionsRestore;

  /// Шит «Действия с делом» (AG-0031): пункт, `error`, последним. SPEC AG-0031 §1, §6.
  ///
  /// In ru, this message translates to:
  /// **'Удалить дело'**
  String get caseActionsDelete;

  /// Шит анкеты без дела (AG-0031, Д-107): единственный пункт.
  ///
  /// In ru, this message translates to:
  /// **'Удалить анкету'**
  String get caseActionsDeleteDraft;

  /// Шит анкеты без дела (AG-0031, Д-107): заголовок.
  ///
  /// In ru, this message translates to:
  /// **'Новое дело'**
  String get caseActionsNewCase;

  /// Шит анкеты без дела (AG-0031, Д-107): подпись под заголовком.
  ///
  /// In ru, this message translates to:
  /// **'анкета, {step} из {total} шагов'**
  String caseActionsDraftStep(int step, int total);

  /// Шит переименования (AG-0031): заголовок. SPEC AG-0031 §2, §6.
  ///
  /// In ru, this message translates to:
  /// **'Название дела'**
  String get caseRenameTitle;

  /// Шит переименования (AG-0031): подпись поля. SPEC AG-0031 §2.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get caseRenameLabel;

  /// Шит переименования (AG-0031): подсказка под полем. SPEC AG-0031 §2, §6.
  ///
  /// In ru, this message translates to:
  /// **'Видно только вам. План и документы не меняются.'**
  String get caseRenameHelper;

  /// Шит переименования (AG-0031): ссылка, только при своём названии. SPEC AG-0031 §2, §6.
  ///
  /// In ru, this message translates to:
  /// **'Вернуть название из плана'**
  String get caseRenameRestore;

  /// Шит переименования (AG-0031): кнопка `primaryGlow lg54`. SPEC AG-0031 §2.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get caseRenameSave;

  /// Шит переименования (AG-0031, Д-109): `Toast error` с «Повторить», шит не закрывается.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить название'**
  String get caseRenameFailed;

  /// Диалог удаления (AG-0031). SPEC AG-0031 §3, §6.
  ///
  /// In ru, this message translates to:
  /// **'Удалить дело?'**
  String get caseDeleteTitle;

  /// Диалог удаления (AG-0031): текст. SPEC AG-0031 §6.
  ///
  /// In ru, this message translates to:
  /// **'«{title}» удалится вместе со всем, что в нём есть. Сроки перестанем считать, напоминаний не будет.'**
  String caseDeleteText(String title);

  /// Диалог удаления (AG-0031): строка плашки. SPEC AG-0031 §3.
  ///
  /// In ru, this message translates to:
  /// **'План, версия {version}'**
  String caseDeletePlanVersion(int version);

  /// Диалог удаления (AG-0031): строка плашки «N документов». SPEC AG-0031 §3.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} документ} few{{count} документа} many{{count} документов} other{{count} документа}}'**
  String caseDeleteDocuments(int count);

  /// Диалог удаления (AG-0031): строка плашки «N подач и их сроки», склонение по числу. SPEC AG-0031 §3.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} подача и её сроки} few{{count} подачи и их сроки} many{{count} подач и их сроки} other{{count} подачи и их сроки}}'**
  String caseDeleteSubmissions(int count);

  /// Диалог удаления (AG-0031): строка плашки. SPEC AG-0031 §3.
  ///
  /// In ru, this message translates to:
  /// **'История и факты дела'**
  String get caseDeleteHistory;

  /// Диалог удаления черновика и анкеты без дела (AG-0031): строка плашки. SPEC AG-0031 §3.
  ///
  /// In ru, this message translates to:
  /// **'Анкета, {step} из {total} шагов'**
  String caseDeleteDraftRow(int step, int total);

  /// Диалог удаления дела (AG-0031): сноска. SPEC AG-0031 §6.
  ///
  /// In ru, this message translates to:
  /// **'Скачанные .docx на телефоне останутся.'**
  String get caseDeleteFootnote;

  /// Диалоги удаления (AG-0031): кнопка `destructive`. SPEC AG-0031 §3.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get caseDeleteAction;

  /// Диалог удаления анкеты без дела (AG-0031, Д-107): заголовок.
  ///
  /// In ru, this message translates to:
  /// **'Удалить анкету?'**
  String get caseDeleteDraftTitle;

  /// Диалог удаления анкеты без дела (AG-0031, Д-107): текст.
  ///
  /// In ru, this message translates to:
  /// **'Анкета сохранена только на этом телефоне. После удаления заполнять придётся заново.'**
  String get caseDeleteDraftText;

  /// S2 (AG-0031): `Toast neutral delete` с «Отменить», 5 с. SPEC AG-0031 §3.
  ///
  /// In ru, this message translates to:
  /// **'Дело удалено'**
  String get caseDeletedToast;

  /// S2 (AG-0031, Д-107): `Toast neutral delete` с «Отменить», 5 с.
  ///
  /// In ru, this message translates to:
  /// **'Анкета удалена'**
  String get caseDraftDeletedToast;

  /// S2 (AG-0031): действие тоста удаления. SPEC AG-0031 §3.
  ///
  /// In ru, this message translates to:
  /// **'Отменить'**
  String get caseUndo;

  /// S2 (AG-0031): `Toast error` с «Повторить», карточка вернулась. SPEC AG-0031 §3, §6.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось удалить дело'**
  String get caseDeleteFailed;

  /// Диалог завершения (AG-0031). SPEC AG-0031 §4, §6.
  ///
  /// In ru, this message translates to:
  /// **'Завершить дело?'**
  String get caseArchiveTitle;

  /// Диалог завершения (AG-0031): первый абзац. SPEC AG-0031 §6.
  ///
  /// In ru, this message translates to:
  /// **'Отметьте, если взыскание закончилось: долг погашен, ребёнок вырос или вы договорились. Дело уйдёт в «Завершённые».'**
  String get caseArchiveText;

  /// Диалог завершения (AG-0031): второй абзац. SPEC AG-0031 §6.
  ///
  /// In ru, this message translates to:
  /// **'План, документы и история сохранятся. Сроки и напоминания остановим. Вернуть в работу можно в любой момент.'**
  String get caseArchiveNote;

  /// Диалог завершения (AG-0031): кнопка `primary md50`. SPEC AG-0031 §4.
  ///
  /// In ru, this message translates to:
  /// **'Завершить'**
  String get caseArchiveAction;

  /// S2 (AG-0031): `Toast success` после завершения. SPEC AG-0031 §4, §6.
  ///
  /// In ru, this message translates to:
  /// **'Дело завершено'**
  String get caseArchivedToast;

  /// AG-0031 (Д-109): `Toast error` с «Повторить», дело в работе.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось завершить дело'**
  String get caseArchiveFailed;

  /// S3 (AG-0031): `Toast success` после «Вернуть в работу». SPEC AG-0031 §4, §6.
  ///
  /// In ru, this message translates to:
  /// **'Дело снова в работе'**
  String get caseRestoredToast;

  /// S3 (AG-0031, Д-109): `Toast error` с «Повторить», S3 остаётся только для чтения.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось вернуть дело в работу'**
  String get caseRestoreFailed;

  /// S2 (AG-0031): раздел внизу списка, со счётчиком. SPEC AG-0031 §4.
  ///
  /// In ru, this message translates to:
  /// **'Завершённые'**
  String get casesArchivedSection;

  /// S2, S3 (AG-0031): пилюля neutral завершённого дела. SPEC AG-0031 §4.
  ///
  /// In ru, this message translates to:
  /// **'Завершено'**
  String get casesPillArchived;

  /// S2 (AG-0031): подпись карточки завершённого дела. SPEC AG-0031 §4.
  ///
  /// In ru, this message translates to:
  /// **'{debtor} · завершено {date}'**
  String casesLineArchived(String debtor, String date);

  /// S2 (AG-0031): подпись завершённого дела без имени должника — по образцу «{должник} · завершено D».
  ///
  /// In ru, this message translates to:
  /// **'завершено {date}'**
  String casesLineArchivedNoDebtor(String date);

  /// S2 (AG-0031, Д-105): `EmptyState search`, есть только завершённые.
  ///
  /// In ru, this message translates to:
  /// **'Дел в работе нет'**
  String get casesNoActiveTitle;

  /// S2 (AG-0031, Д-105): текст `EmptyState`.
  ///
  /// In ru, this message translates to:
  /// **'Завершённые — ниже. Если долг снова появился, верните дело в работу или заведите новое.'**
  String get casesNoActiveText;

  /// S3 (AG-0031): подпись `more_horiz` для скринридера. SPEC AG-0031 §1.
  ///
  /// In ru, this message translates to:
  /// **'Действия с делом'**
  String get casesHubActions;

  /// S3, S8 (AG-0031): `InfoBanner surface task_alt`. SPEC AG-0031 §4, §6.
  ///
  /// In ru, this message translates to:
  /// **'Дело завершено {date}. Сроки не считаем, напоминаний нет.'**
  String casesArchivedBanner(String date);

  /// S3 завершённого дела (AG-0031, кадр `s3-closed`): строка → S8.
  ///
  /// In ru, this message translates to:
  /// **'План · версия {version}'**
  String casesHubArchivedPlan(int version);

  /// S3 завершённого дела (AG-0031, кадр `s3-closed`): строка → S8.
  ///
  /// In ru, this message translates to:
  /// **'Документы · {count}'**
  String casesHubArchivedDocuments(int count);

  /// S3 завершённого дела (AG-0031, кадр `s3-closed`): строка → «Мои подачи».
  ///
  /// In ru, this message translates to:
  /// **'Мои подачи · {count}'**
  String casesHubArchivedSubmissions(int count);

  /// «Мои подачи» завершённого дела (AG-0031, Д-111, кадр `s7-closed`): справа у подачи со сроком вместо даты.
  ///
  /// In ru, this message translates to:
  /// **'срок не идёт'**
  String get submissionsDeadlineFrozen;

  /// S11 (AG-0032): заголовок шапки профиля и подпись кнопки-аватара на S2 для скринридера. AG-0032 SPEC §1.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get profileTitle;

  /// S11: подпись карточки аккаунта без дел в работе. date — «18 сентября 2026». AG-0032 SPEC §2.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт с {date}'**
  String profileAccountSince(String date);

  /// S11: подпись карточки аккаунта; count — дела в работе, при 0 — profileAccountSince. AG-0032 SPEC §2.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт с {date} · {count, plural, one{{count} дело} few{{count} дела} many{{count} дел} other{{count} дела}}'**
  String profileAccountSinceCases(String date, int count);

  /// S11-guest: заголовок карточки. AG-0032 SPEC §3.
  ///
  /// In ru, this message translates to:
  /// **'Вы вошли как гость'**
  String get profileGuestTitle;

  /// S11-guest: подпись карточки. AG-0032 SPEC §3.
  ///
  /// In ru, this message translates to:
  /// **'Дело хранится только на этом телефоне'**
  String get profileGuestSubtitle;

  /// S11-guest: текст под карточкой. AG-0032 SPEC §3.
  ///
  /// In ru, this message translates to:
  /// **'Создайте аккаунт, чтобы разобрать ситуацию и получить план. Анкета перенесётся в аккаунт без потерь.'**
  String get profileGuestText;

  /// S11-guest: кнопка primaryGlow → S1.2. AG-0032 SPEC §3.
  ///
  /// In ru, this message translates to:
  /// **'Создать аккаунт'**
  String get profileGuestRegister;

  /// S11-guest: кнопка text → S1.1. AG-0032 SPEC §3.
  ///
  /// In ru, this message translates to:
  /// **'Войти в аккаунт'**
  String get profileGuestLogin;

  /// S11: заголовок группы (капсом рисует кит). AG-0032 SPEC §2.
  ///
  /// In ru, this message translates to:
  /// **'О приложении'**
  String get profileAboutGroup;

  /// S11: строка версии сборки, не нажимается. AG-0032 SPEC §2.
  ///
  /// In ru, this message translates to:
  /// **'Версия'**
  String get profileVersion;

  /// S11: значение строки «Версия» — «1.0.0 (42)». AG-0032 SPEC §2.
  ///
  /// In ru, this message translates to:
  /// **'{version} ({build})'**
  String profileVersionValue(String version, String build);

  /// S11: заголовок группы (капсом рисует кит). AG-0032 SPEC §2.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт'**
  String get profileAccountGroup;

  /// S11: строка группы «Аккаунт» и кнопка диалога выхода без анкеты. AG-0032 SPEC §2, §4.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get profileLogout;

  /// S11: отдельная карточка удаления. AG-0032 SPEC §2.
  ///
  /// In ru, this message translates to:
  /// **'Удалить аккаунт и данные'**
  String get profileDeleteAccount;

  /// Диалог выхода: заголовок. AG-0032 SPEC §4.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из аккаунта?'**
  String get profileLogoutTitle;

  /// Диалог выхода без анкеты: текст. AG-0032 SPEC §4.
  ///
  /// In ru, this message translates to:
  /// **'Дела, план и документы останутся в аккаунте. Войдите снова с почтой {email} — всё будет на месте.'**
  String profileLogoutText(String email);

  /// Диалог выхода без анкеты, когда почта сессии не прочиталась: первая фраза profileLogoutText без почты. ⏳ Q67 Д-124 — черновик, в пакете дизайна такого состояния нет.
  ///
  /// In ru, this message translates to:
  /// **'Дела, план и документы останутся в аккаунте.'**
  String get profileLogoutTextNoEmail;

  /// Диалог выхода с анкетой без дела: текст. AG-0032 SPEC §4.
  ///
  /// In ru, this message translates to:
  /// **'Дела, план и документы останутся в аккаунте. Анкета сохранена только на этом телефоне — после выхода её не будет.'**
  String get profileLogoutDraftText;

  /// Диалог выхода с анкетой: строка плашки на анкету. AG-0032 SPEC §4.
  ///
  /// In ru, this message translates to:
  /// **'{title} · анкета, {step} из {total} шагов'**
  String profileLogoutDraftRow(String title, int step, int total);

  /// Диалог выхода с анкетой: кнопка destructive. AG-0032 SPEC §4.
  ///
  /// In ru, this message translates to:
  /// **'Выйти и удалить анкету'**
  String get profileLogoutDraftAction;

  /// Удаление, шаг 1: заголовок диалога. AG-0032 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Удалить аккаунт?'**
  String get profileDeleteTitle;

  /// Удаление, шаг 1: текст. AG-0032 SPEC §5. Срок уничтожения — ⏳ Q66.
  ///
  /// In ru, this message translates to:
  /// **'Удалим аккаунт {email} и всё, что в нём хранится. Вернуть не получится.'**
  String profileDeleteText(String email);

  /// Удаление, шаг 1: строка плашки — все дела, включая завершённые. AG-0032 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} дело и его план} few{{count} дела и их планы} many{{count} дел и их планы} other{{count} дела и их планы}}'**
  String profileDeleteCases(int count);

  /// Удаление, шаг 1: строка плашки, всегда. AG-0032 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Данные о вас, должниках и детях'**
  String get profileDeletePersonalData;

  /// Удаление, шаг 1: кнопка destructive → шаг 2. AG-0032 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get profileDeleteContinue;

  /// Удаление, шаг 2: заголовок шапки. AG-0032 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Удаление аккаунта'**
  String get profileDeleteHeaderTitle;

  /// Удаление, шаг 2: подзаголовок шапки. AG-0032 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'шаг 2 из 2'**
  String get profileDeleteHeaderStep;

  /// Удаление, шаг 2: заголовок. AG-0032 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Введите пароль'**
  String get profileDeletePasswordTitle;

  /// Удаление, шаг 2: пояснение. AG-0032 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Это последний шаг. После него аккаунт и все дела удалятся.'**
  String get profileDeletePasswordText;

  /// Удаление, шаг 2: подпись поля пароля. AG-0032 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Пароль'**
  String get profileDeletePasswordLabel;

  /// Удаление, шаг 2: ссылка → S1.5, после — назад на шаг 2. AG-0032 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Забыли пароль?'**
  String get profileDeleteForgotPassword;

  /// Удаление, шаг 2: кнопка destructive, неактивна при пустом поле. AG-0032 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Удалить навсегда'**
  String get profileDeleteForever;

  /// Удаление, шаг 2: ошибка под полем на 400 invalid_password. AG-0032 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Неверный пароль'**
  String get profileDeleteInvalidPassword;

  /// Удаление, шаг 2: ошибка под полем на 429 rate_limited; minutes — retry_after_sec вверх до минуты. ⏳ Q67 Д-120: черновик, в пакете дизайна текста нет.
  ///
  /// In ru, this message translates to:
  /// **'{minutes, plural, one{Слишком много попыток. Повторите через {minutes} минуту} few{Слишком много попыток. Повторите через {minutes} минуты} many{Слишком много попыток. Повторите через {minutes} минут} other{Слишком много попыток. Повторите через {minutes} минуты}}'**
  String profileDeleteRateLimited(int minutes);

  /// Удаление, шаг 2: тост error на 5xx с «Повторить». AG-0032 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось удалить аккаунт'**
  String get profileDeleteFailed;

  /// После удаления: тост success на гостевом S2, 3 с. AG-0032 SPEC §5.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт и данные удалены'**
  String get profileDeleted;

  /// S10 (AG-0033): заголовок шапки, подзаголовок — название дела. SPEC AG-0033 §2.
  ///
  /// In ru, this message translates to:
  /// **'История'**
  String get historyTitle;

  /// S10 (AG-0033, AG-0046): подпись под лентой, пока ходов разбора не было. «Наш текст» — на согласование клиенту, ⏳ Q81. SPEC AG-0046 §3.
  ///
  /// In ru, this message translates to:
  /// **'Когда опишете ситуацию, здесь появятся план, подачи и ответы пристава.'**
  String get historyDraftNote;

  /// S10 (AG-0033): дата и время события — подпись «Дело создано»: «14 сентября, 19:05».
  ///
  /// In ru, this message translates to:
  /// **'{date}, {time}'**
  String historyDateTime(String date, String time);

  /// S10 (AG-0033): событие создания дела. SPEC AG-0033 §2.
  ///
  /// In ru, this message translates to:
  /// **'Дело создано'**
  String get historyCaseCreated;

  /// S10 (AG-0046, D79): первая версия плана (`version = 1`). «Наш текст» — на согласование клиенту, ⏳ Q81. SPEC AG-0046 §2, §5.
  ///
  /// In ru, this message translates to:
  /// **'План составлен'**
  String get historyPlanCreated;

  /// S10 (AG-0046, D79): следующая версия плана (`version > 1`). «Наш текст» — на согласование клиенту, ⏳ Q81. SPEC AG-0046 §2, §5.
  ///
  /// In ru, this message translates to:
  /// **'План обновлён'**
  String get historyPlanUpdated;

  /// S10 (AG-0033): подпись версии плана — число шагов.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} шаг} few{{count} шага} many{{count} шагов} other{{count} шага}}'**
  String historyPlanSteps(int count);

  /// S10 (AG-0033): подпись версии плана — число документов.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} документ} few{{count} документа} many{{count} документов} other{{count} документа}}'**
  String historyPlanDocuments(int count);

  /// S10 (AG-0033): подпись версии плана — «10 шагов · 14 документов».
  ///
  /// In ru, this message translates to:
  /// **'{steps} · {documents}'**
  String historyPlanMetrics(String steps, String documents);

  /// S10 (AG-0033, AG-0046): подачи дня одной строкой — сумма по каналам. «Поданы документы (N шт.)» — текст клиента; «Подан 1 документ» — «наш текст», ⏳ Q81. SPEC AG-0046 §2, §5.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, =1{Подан 1 документ} other{Поданы документы ({count} шт.)}}'**
  String historySubmissionTitle(int count);

  /// S10 (AG-0033, AG-0046): подпись подач дня — только лично.
  ///
  /// In ru, this message translates to:
  /// **'Лично'**
  String get historySubmissionInPerson;

  /// S10 (AG-0033, AG-0046): подпись подач дня — только почтой.
  ///
  /// In ru, this message translates to:
  /// **'Почтой'**
  String get historySubmissionPost;

  /// S10 (AG-0046, D79): подпись подач дня, если были оба канала. «Наш текст» — на согласование клиенту, ⏳ Q81. SPEC AG-0046 §2.
  ///
  /// In ru, this message translates to:
  /// **'Лично и почтой'**
  String get historySubmissionBoth;

  /// S10 (AG-0033, AG-0046): событие ответа пристава по виду ответа. «Получен отказ пристава» — текст клиента, остальные — «наш текст», ⏳ Q81. SPEC AG-0046 §2, §5.
  ///
  /// In ru, this message translates to:
  /// **'{kind, select, refusal{Получен отказ пристава} formal_reply{Получена отписка пристава} certificate{Получена справка от пристава} notice{Получено уведомление от пристава} fulfilled{Пристав выполнил требование} other{Получен ответ пристава}}'**
  String historyResponseTitle(String kind);

  /// S10 (AG-0033, AG-0046): событие ответа незнакомого вида. «Наш текст», ⏳ Q81. SPEC AG-0046 §5.
  ///
  /// In ru, this message translates to:
  /// **'Получен ответ пристава'**
  String get historyResponseUnknown;

  /// S10 (AG-0033): срок жалобы в подписи ответа пристава — «жалобу — до 16 октября».
  ///
  /// In ru, this message translates to:
  /// **'жалобу — до {date}'**
  String historyResponseAppeal(String date);

  /// S10 (AG-0046, D80): документ скачан или им поделились (`document_prepared`, один `template_id`); {title} — `CatalogItem.title`. Текст клиента (К-5). SPEC AG-0046 §2, §5.
  ///
  /// In ru, this message translates to:
  /// **'Подготовлен документ «{title}»'**
  String historyDocumentPrepared(String title);

  /// S10 (AG-0046, D80): то же, документа нет в каталоге — без названия. SPEC AG-0046 §2, §5.
  ///
  /// In ru, this message translates to:
  /// **'Подготовлен документ'**
  String get historyDocumentPreparedUntitled;

  /// S10 (AG-0046, D80): «Скачать все» на S8 — набор из N > 1 документов одной строкой. «Наш текст», ⏳ Q81. SPEC AG-0046 §2, §5.
  ///
  /// In ru, this message translates to:
  /// **'Подготовлены документы ({count} шт.)'**
  String historyDocumentsPrepared(int count);

  /// S10 (AG-0033): нет сети на первой странице. Черновик — как у S3, ⏳ Д-128.
  ///
  /// In ru, this message translates to:
  /// **'Нет связи'**
  String get historyOfflineTitle;

  /// S10 (AG-0033): нет сети на первой странице. Черновик — как у S3, ⏳ Д-128.
  ///
  /// In ru, this message translates to:
  /// **'История откроется, когда интернет вернётся.'**
  String get historyOfflineText;

  /// S10 (AG-0033): `5xx` на первой странице. Черновик — как у S3, ⏳ Д-128.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить историю'**
  String get historyServerTitle;

  /// S10 (AG-0033): `5xx` на первой странице. Черновик — как у S3, ⏳ Д-128.
  ///
  /// In ru, this message translates to:
  /// **'Попробуйте ещё раз через минуту.'**
  String get historyServerText;

  /// S10 (AG-0033): `404` дела — как у S3.
  ///
  /// In ru, this message translates to:
  /// **'Дело не найдено'**
  String get historyNotFoundTitle;

  /// S10 (AG-0033): `404` дела — как у S3.
  ///
  /// In ru, this message translates to:
  /// **'Его удалили или открыли по старой ссылке.'**
  String get historyNotFoundText;

  /// S10 (AG-0033): `404` дела — как у S3.
  ///
  /// In ru, this message translates to:
  /// **'К списку дел'**
  String get historyNotFoundAction;

  /// S10 (AG-0033): следующая страница не догрузилась — в конце ленты, рядом «Повторить». Черновик, ⏳ Д-128.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить ещё'**
  String get historyMoreFailed;

  /// S8 в архиве (AG-0033, AG-0046, D79): заголовок шапки, без номера версии. «Наш текст», ⏳ Q81. SPEC AG-0046 §4.
  ///
  /// In ru, this message translates to:
  /// **'Прежний план'**
  String get planArchiveTitle;

  /// S8 в архиве (AG-0033, D72): подзаголовок шапки — дата версии. SPEC AG-0033 §3.
  ///
  /// In ru, this message translates to:
  /// **'{date} · архив'**
  String planArchiveSubtitle(String date);

  /// S8 в архиве (AG-0033, AG-0046, D79): плашка `info` `history`, текущая версия есть в журнале — с «Открыть». «Наш текст», ⏳ Q81. SPEC AG-0046 §4.
  ///
  /// In ru, this message translates to:
  /// **'Это прежний план от {date}. Сейчас действует обновлённый.'**
  String planArchiveBanner(String date);

  /// S8 в архиве (AG-0033, AG-0046, D79): плашка, когда текущей версии нет в журнале S10 — без «Открыть». «Наш текст», ⏳ Q81. SPEC AG-0046 §4.
  ///
  /// In ru, this message translates to:
  /// **'Это прежний план от {date}.'**
  String planArchiveBannerNoCurrent(String date);

  /// S8 в архиве (AG-0033, D72): действие баннера — текущая S8. SPEC AG-0033 §3.
  ///
  /// In ru, this message translates to:
  /// **'Открыть'**
  String get planArchiveOpen;

  /// S8 в архиве (AG-0033, D72): липкая `secondary md50`. SPEC AG-0033 §3.
  ///
  /// In ru, this message translates to:
  /// **'К текущему плану'**
  String get planArchiveToCurrent;

  /// S3 (AG-0033): заголовок секции «ИСТОРИЯ» — капс поднимает виджет; макет «02 Дела».
  ///
  /// In ru, this message translates to:
  /// **'История'**
  String get casesHubHistoryCaps;

  /// S3 (AG-0033): строка в S10 — у активного дела в секции «ИСТОРИЯ», у завершённого — четвёртой строкой; макет «02 Дела».
  ///
  /// In ru, this message translates to:
  /// **'Вся история'**
  String get casesHubAllHistory;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
