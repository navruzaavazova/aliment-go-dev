// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get commonRetry => 'Повторить';

  @override
  String get commonNoConnection => 'Нет сети. Проверьте подключение';

  @override
  String get commonHaveAccount => 'У меня уже есть аккаунт';

  @override
  String get commonSomethingWentWrong =>
      'Что-то пошло не так. Попробуйте ещё раз';

  @override
  String get kitA11yBack => 'Назад';

  @override
  String get kitA11yClose => 'Закрыть';

  @override
  String get kitA11yOtpCode => 'Код подтверждения';

  @override
  String get kitA11yRemoveFilter => 'Убрать фильтр';

  @override
  String get kitA11yRuleMet => 'выполнено';

  @override
  String get kitA11yRuleNotMet => 'не выполнено';

  @override
  String get kitUnknown => 'Не знаю';

  @override
  String get kitUnknownEnter => 'Ввести';

  @override
  String get kitDateHint => 'дд.мм.гггг';

  @override
  String kitTextCounter(int count, int max) {
    return '$count / $max';
  }

  @override
  String get kitUnknownChoose => 'Выбрать';

  @override
  String kitDocDownload(String title) {
    return 'Скачать «$title»';
  }

  @override
  String kitDocDownloading(String title) {
    return 'Скачивается «$title»';
  }

  @override
  String kitQuestionTitle(int number, String question) {
    return '$number · $question';
  }

  @override
  String get kitQuestionMultiHint => 'Можно выбрать несколько';

  @override
  String get kitQuestionUnsupported =>
      'Ответ на этот вопрос в приложении пока не ввести. Отметьте «Не знаю» — план учтёт это как допущение';

  @override
  String get kitQuestionPeriod => 'Период';

  @override
  String get kitQuestionYearFrom => 'С года';

  @override
  String get kitQuestionYearTo => 'По год';

  @override
  String get kitQuestionYearToToday => 'По сегодня';

  @override
  String get kitQuestionYearToday => 'Сегодня';

  @override
  String get kitQuestionYearHint => 'ГГГГ';

  @override
  String get kitQuestionDate => 'Дата';

  @override
  String get kitQuestionMonthFrom => 'С месяца';

  @override
  String get kitQuestionMonthTo => 'По месяц';

  @override
  String get kitQuestionMonthHint => 'ММ.ГГГГ';

  @override
  String get kitQuestionTextLabel => 'Опишите своими словами';

  @override
  String get kitQuestionTextHelper => 'Без имён и адресов';

  @override
  String get kitBlockRestart => 'Пройти заново';

  @override
  String get authWordmark => 'AlimentGo';

  @override
  String get authWordmarkCaption => 'Взыскание алиментов';

  @override
  String get authDisclaimerStepForm => 'Анкета — 5 шагов';

  @override
  String get authDisclaimerStepSituation => 'Ситуация своими словами';

  @override
  String get authDisclaimerStepPlan => 'План и документы';

  @override
  String get authDisclaimerTitle => 'Прежде чем начать';

  @override
  String get authDisclaimerText =>
      'Приложение- помощник для взыскателей алиментов на стадии принудительного взыскания. Пошаговые алгоритмы, готовые документы, контроль пристава';

  @override
  String get authDisclaimerCheckLawyer =>
      'Понимаю, что приложение не заменяет юриста';

  @override
  String get authDisclaimerCheckAdult =>
      'Мне есть 18 лет, я взыскатель алиментов';

  @override
  String get authDisclaimerAccept => 'Принять и продолжить';

  @override
  String get authDisclaimerPolicy =>
      'Продолжая, вы соглашаетесь с политикой конфиденциальности';

  @override
  String get authDisclaimerPolicyLink => 'политикой конфиденциальности';

  @override
  String get authDisclaimerNotSaved =>
      'Не удалось сохранить согласие. Попробуйте ещё раз';

  @override
  String get authEmailLabel => 'E-mail';

  @override
  String get authPasswordLabel => 'Пароль';

  @override
  String get authEmailInvalid =>
      'Проверьте адрес: в нём нет символа @ или домена';

  @override
  String get authLoginTitle => 'Вход';

  @override
  String get authLoginHeaderSubtitle => 'или создайте аккаунт';

  @override
  String get authLoginSubtitle =>
      'Дела и документы хранятся в вашем аккаунте — на новом телефоне ничего не потеряется.';

  @override
  String get authLoginForgotPassword => 'Забыли пароль?';

  @override
  String get authLoginRestorePassword => 'Восстановить пароль';

  @override
  String get authLoginSubmit => 'Войти';

  @override
  String get authLoginCreateAccount => 'Создать аккаунт';

  @override
  String get authLoginInvalidCredentials =>
      'Неверный пароль. Проверьте раскладку или восстановите пароль';

  @override
  String get authLoginServerError => 'Не удалось войти. Попробуйте ещё раз';

  @override
  String get authRegisterHeaderTitle => 'Регистрация';

  @override
  String get authRegisterHeaderSubtitle => 'Шаг 1 · почта и пароль';

  @override
  String get authRegisterTitle => 'Создать аккаунт';

  @override
  String get authRegisterSubtitle =>
      'Понадобится только почта. Имя, адрес и данные дела спросим позже — в анкете.';

  @override
  String get authPasswordRuleLength => 'От 8 символов';

  @override
  String get authPasswordRuleDigit => 'Есть цифра';

  @override
  String get authPasswordRuleCapital => 'Желательно — заглавная';

  @override
  String get authPasswordTooLong =>
      'Пароль длиннее 128 символов. Сократите его';

  @override
  String get authRegisterPolicyConsent =>
      'Согласен с политикой и обработкой данных';

  @override
  String get authRegisterPolicyConsentLink => 'политикой';

  @override
  String get policyTitle => 'Политика конфиденциальности';

  @override
  String policyEdition(String date) {
    return 'редакция от $date';
  }

  @override
  String get policyDataTitle => 'Какие данные мы получаем';

  @override
  String get policyDataText =>
      'Почту для входа, ответы анкеты и описание ситуации: данные о вас, должнике и детях, сведения об исполнительном производстве.';

  @override
  String get policyPurposeTitle => 'Зачем';

  @override
  String get policyPurposeText =>
      'Чтобы составить план действий, заполнить документы и считать сроки по подачам.';

  @override
  String get policyStorageTitle => 'Где хранятся';

  @override
  String get policyStorageText =>
      'В вашем аккаунте на сервере. На телефоне — список дел для работы без сети и анкета, пока она не отправлена.';

  @override
  String get policyDeletionTitle => 'Как удалить';

  @override
  String get policyDeletionText =>
      'Профиль → «Удалить аккаунт и данные». Аккаунт и все дела удаляются сразу.';

  @override
  String get policyContactsTitle => 'Контакты';

  @override
  String get policyContactsText =>
      'Вопросы об обработке данных — на почту оператора.';

  @override
  String get authRegisterWhyEmail =>
      'Почта нужна для входа и уведомлений о сроках. Рассылок не будет.';

  @override
  String get authRegisterSubmit => 'Создать аккаунт';

  @override
  String get authRegisterHaveAccount => 'Уже есть аккаунт? Войти';

  @override
  String get authRegisterHaveAccountLink => 'Войти';

  @override
  String get authRegisterEmailTaken =>
      'На эту почту уже есть аккаунт. Войдите или восстановите пароль';

  @override
  String get authRegisterServerError =>
      'Не удалось создать аккаунт. Попробуйте ещё раз';

  @override
  String get authVerifyTitle => 'Введите код из письма';

  @override
  String authVerifySubtitle(String email) {
    return 'Отправили шестизначный код на $email.';
  }

  @override
  String authVerifyResendIn(String time) {
    return 'Отправить снова можно через $time';
  }

  @override
  String get authVerifyResend => 'Отправить код повторно';

  @override
  String get authVerifyCodeInvalid =>
      'Код не подошёл. Проверьте последнее письмо — предыдущие коды уже не действуют';

  @override
  String get authVerifyCodeExpired => 'Код устарел. Запросите новый';

  @override
  String authVerifyCodeLocked(int minutes) {
    return 'Слишком много попыток. Новый код можно запросить через $minutes мин';
  }

  @override
  String get authVerifySubmit => 'Подтвердить';

  @override
  String get authVerifyServerError =>
      'Не удалось проверить код. Попробуйте ещё раз';

  @override
  String get authResendServerError =>
      'Не удалось отправить код. Попробуйте ещё раз';

  @override
  String get authCreatedTitle => 'Аккаунт готов';

  @override
  String get authCreatedText =>
      'Дальше — короткая анкета: стороны, дети, исполнительный документ, производство. Займёт около семи минут, прерваться можно в любой момент.';

  @override
  String get authCreatedRequirementsTitle => 'Понадобится под рукой';

  @override
  String get authCreatedRequirementWrit =>
      'Исполнительный лист или судебный приказ';

  @override
  String get authCreatedRequirementDebtor => 'ФИО и дата рождения должника';

  @override
  String get authCreatedRequirementCase =>
      'Номер производства, если оно возбуждено';

  @override
  String get authCreatedStart => 'Заполнить анкету';

  @override
  String get authCreatedHint =>
      'Документов под рукой нет? Начните — поля можно заполнить позже';

  @override
  String get authResetHeaderTitle => 'Восстановление';

  @override
  String get authResetHeaderSubtitle => 'Вход по ссылке из письма';

  @override
  String get authResetTitle => 'Восстановить пароль';

  @override
  String get authResetSubtitle =>
      'Пришлём ссылку для нового пароля. Ссылка действует час и открывается один раз.';

  @override
  String get authResetSubmit => 'Отправить ссылку';

  @override
  String get authResetServerError =>
      'Не удалось отправить ссылку. Попробуйте ещё раз';

  @override
  String get authLinkSentTitle => 'Ссылка отправлена';

  @override
  String authLinkSentText(String email) {
    return 'Письмо ушло на $email. Ссылка действует час. Не пришло за пять минут — проверьте «Спам».';
  }

  @override
  String get authLinkSentAction => 'Перейти ко входу';

  @override
  String get authMailFailedTitle => 'Письмо не отправилось';

  @override
  String get authMailFailedText =>
      'Сервис почты не ответил. Аккаунт в порядке — попробуйте ещё раз через минуту.';

  @override
  String get authMailFailedRetry => 'Попробовать ещё раз';

  @override
  String get authMailFailedBack => 'Вернуться ко входу';

  @override
  String intakeStepSubtitle(int step, int total) {
    return 'Анкета · шаг $step из $total';
  }

  @override
  String get intakeNext => 'Дальше';

  @override
  String get intakeDraftNotSaved =>
      'Не удалось сохранить черновик. Проверьте подключение';

  @override
  String get intakeCaseGoneTitle => 'Дело удалено';

  @override
  String get intakeCaseGoneText =>
      'Его удалили на другом устройстве. Заполненные данные анкеты не сохранились.';

  @override
  String get intakeCaseGoneAction => 'Понятно';

  @override
  String get intakeErrorFullNameMissing => 'Без ФИО документ не примут';

  @override
  String get intakeErrorCorrespondenceAddressMissing =>
      'Сюда придёт ответ пристава';

  @override
  String get intakeErrorNeededForHeader => 'Нужен для шапки заявления';

  @override
  String get intakeErrorDateNeededForHeader => 'Нужна для шапки заявления';

  @override
  String get intakeErrorDateInvalid => 'Проверьте дату: такой нет';

  @override
  String get intakeErrorDateInFuture => 'Дата не может быть позже сегодняшней';

  @override
  String get intakeErrorChildBirthDateMissing => 'Нужна, чтобы посчитать долю';

  @override
  String get intakeErrorChildBirthDateInFuture =>
      'Проверьте дату: она позже сегодняшней';

  @override
  String get intakeErrorNoChildren =>
      'Добавьте хотя бы одного ребёнка — на него взыскиваются алименты';

  @override
  String get intakeErrorSizeMissing =>
      'Выберите долю или укажите сумму — без этого не посчитать долг';

  @override
  String get intakeErrorAmountNotNumber => 'Только цифры, без копеек';

  @override
  String get intakeErrorDebtAmountRequired => 'Укажите сумму, можно примерную';

  @override
  String get intakeErrorPeriodFromMissing => 'Укажите, с какой даты долг';

  @override
  String get intakeErrorPeriodToMissing =>
      'Укажите дату или включите «По сегодня»';

  @override
  String get intakeErrorPeriodOrder => 'Дата «По» не может быть раньше «С»';

  @override
  String get intakeFullNameLabel => 'ФИО';

  @override
  String get intakeBirthDateLabel => 'Дата рождения';

  @override
  String get intakePartiesTitle => 'Стороны';

  @override
  String get intakePartiesCreditorCaps => 'Взыскатель — вы';

  @override
  String get intakePartiesDebtorCaps => 'Должник';

  @override
  String get intakePartiesCorrespondenceAddressLabel =>
      'Адрес для корреспонденции';

  @override
  String get intakePartiesPhoneLabel => 'Телефон';

  @override
  String get intakePartiesEmailLabel => 'E-mail';

  @override
  String get intakePartiesRegistrationAddressLabel => 'Адрес регистрации';

  @override
  String get intakePartiesRegistrationAddressHint => 'Город, улица, дом';

  @override
  String get intakePartiesActualAddressLabel =>
      'Фактический адрес · необязательно';

  @override
  String get intakePartiesActualAddressHint => 'Если известен';

  @override
  String get intakeChildrenTitle => 'Дети';

  @override
  String get intakeChildrenIntro =>
      'Алименты взыскиваются на каждого ребёнка — от их количества и возраста зависит доля и набор документов.';

  @override
  String intakeChildNumber(int number) {
    return 'Ребёнок $number';
  }

  @override
  String get intakeChildAgeInfant => 'меньше года · несовершеннолетний';

  @override
  String intakeChildAgeMinor(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years года',
      many: '$years лет',
      few: '$years года',
      one: '$years год',
    );
    return '$_temp0 · несовершеннолетний';
  }

  @override
  String intakeChildAgeAdult(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years года',
      many: '$years лет',
      few: '$years года',
      one: '$years год',
    );
    return '$_temp0 · взыскивается только долг за прошлые годы';
  }

  @override
  String intakeChildrenLegalShare(String share) {
    return 'Доля по закону — $share';
  }

  @override
  String get intakeChildrenAdd => 'Добавить ребёнка';

  @override
  String intakeA11yRemoveChild(int number) {
    return 'Удалить ребёнка $number';
  }

  @override
  String get intakeWritTitle => 'Исполнительный документ';

  @override
  String get intakeWritTypeCaps => 'Что у вас на руках';

  @override
  String get intakeWritTypeList => 'Исполнительный лист';

  @override
  String get intakeWritTypeOrder => 'Судебный приказ';

  @override
  String get intakeWritIssuedByLabel => 'Кем выдан';

  @override
  String get intakeWritDateLabel => 'Дата';

  @override
  String get intakeWritNumberLabel => 'Номер';

  @override
  String get intakeWritKindCaps => 'Алименты назначены';

  @override
  String get intakeWritKindShare => 'В долях от дохода';

  @override
  String get intakeWritKindFixed => 'В твёрдой сумме';

  @override
  String get intakeWritKindMixed => 'Смешанно: доли и твёрдая сумма';

  @override
  String get intakeWritFixedAmountLabel => 'Сумма в месяц, ₽';

  @override
  String get intakeWritFixedSinceLabel =>
      'Дата начала взыскания · необязательно';

  @override
  String get intakeEnforcementTitle => 'Производство и долг';

  @override
  String get intakeEnforcementStatusActive => 'Возбуждено';

  @override
  String get intakeEnforcementStatusNotOpened => 'Не возбуждено';

  @override
  String get intakeEnforcementStatusClosed => 'Окончено';

  @override
  String get intakeEnforcementNumberLabel => 'Номер ИП';

  @override
  String get intakeEnforcementOpenedAtLabel => 'Возбуждено';

  @override
  String get intakeEnforcementClosedAtLabel => 'Окончено';

  @override
  String get intakeEnforcementOspNameLabel => 'Название отдела';

  @override
  String get intakeEnforcementOspAddressLabel => 'Адрес отдела';

  @override
  String get intakeEnforcementBailiffLabel => 'Пристав';

  @override
  String get intakeEnforcementOspHeadLabel => 'Начальник ОСП';

  @override
  String get intakeEnforcementDebtCaps => 'Задолженность';

  @override
  String get intakeEnforcementDebtAmountLabel => 'Сумма, ₽';

  @override
  String get intakeEnforcementDebtExact => 'Точная';

  @override
  String get intakeEnforcementDebtApproximate => 'Примерная';

  @override
  String get intakeEnforcementCalcOrderQuestion =>
      'Есть постановление о расчёте задолженности?';

  @override
  String get intakeEnforcementFsspQuestion => 'Проверяли на сайте ФССП?';

  @override
  String get intakeEnforcementFsspLink => 'Проверить в базе ФССП';

  @override
  String get intakeEnforcementOspCaps => 'Отдел судебных приставов';

  @override
  String get intakeEnforcementRegionLabel => 'Регион';

  @override
  String get intakeEnforcementRegionHint => 'Выберите регион';

  @override
  String get intakeEnforcementRegionClear => 'Сбросить регион';

  @override
  String get intakeErrorRegionMissing => 'Выберите регион';

  @override
  String get intakeEnforcementOspBanner =>
      'Откройте сайт управления ФССП вашего региона (адрес заканчивается на fssp.gov.ru). Меню → «Руководство» → руководство структурных подразделений: название отдела и ФИО начальника. Меню → «Контакты»: адрес и индекс отдела.';

  @override
  String get intakeEnforcementOspOpenSite => 'Открыть сайт';

  @override
  String get intakeEnforcementDebtPeriodLabel =>
      'Период задолженности · необязательно';

  @override
  String get intakeEnforcementDebtPeriodFromLabel => 'С';

  @override
  String get intakeEnforcementDebtPeriodToLabel => 'По';

  @override
  String get intakeEnforcementDebtPeriodToToday => 'По сегодня';

  @override
  String get intakeEnforcementDebtPeriodTodayHint => 'Сегодня';

  @override
  String get intakeEnforcementCalcDateQuestion =>
      'Дата постановления о расчёте';

  @override
  String get intakeEnforcementCalcDateLabel => 'Дата · необязательно';

  @override
  String get intakeEnforcementCalcRequestedQuestion =>
      'Запрашивали помесячный расчёт?';

  @override
  String get intakeStatusQuestion => 'Что с исполнительным производством?';

  @override
  String get intakeStatusExplanation =>
      'От ответа зависят следующие вопросы анкеты. Не уверены — проверьте дело в базе ФССП по ссылке ниже.';

  @override
  String get intakeStatusTitle => 'Исполнительное производство';

  @override
  String get intakeStatusFsspLink => 'Проверить в базе ФССП';

  @override
  String get intakeErrorStatusMissing => 'Выберите, что с производством';

  @override
  String get intakeStatusChangeTitle => 'Сменить статус производства?';

  @override
  String get intakeStatusChangeText =>
      'Ответы, которые к новому статусу не относятся, сотрутся.';

  @override
  String get intakeStatusChangeAction => 'Сменить';

  @override
  String get intakeStatusChangeCancel => 'Отмена';

  @override
  String get intakeWritDeliveryTitle => 'Подача листа';

  @override
  String get intakeWritSentQuestion =>
      'Вы уже направляли исполнительный лист в ОСП?';

  @override
  String get intakeWritSentYes => 'Да, направлял(а)';

  @override
  String get intakeWritSentNo => 'Нет, ещё не направлял(а)';

  @override
  String get intakeWritChannelQuestion => 'Каким способом направляли?';

  @override
  String get intakeWritChannelInPerson => 'Лично через канцелярию (под штамп)';

  @override
  String get intakeWritChannelPost => 'Почтой (заказным с уведомлением)';

  @override
  String get intakeWritReceivedAtQuestion =>
      'Дата получения ваших документов службой судебных приставов';

  @override
  String get intakeWritReceivedAtLabel => 'Дата получения';

  @override
  String get intakeWritFindOsp =>
      'Найдите ОСП по месту жительства должника на сайте ФССП';

  @override
  String get intakeWritFindOspAction => 'Найти ОСП';

  @override
  String get intakeErrorWritSentMissing => 'Выберите, направляли ли лист';

  @override
  String get intakeWritAnswerChangeTitle => 'Сменить ответ?';

  @override
  String get intakeErrorWritChannelMissing => 'Выберите способ';

  @override
  String get intakeKnownInfoCaps => 'О должнике';

  @override
  String get intakeKnownInfoLabel => 'Что известно о работе и имуществе';

  @override
  String get intakeKnownInfoHint =>
      'Кратко: где работает, что есть из имущества';

  @override
  String get intakeKnownInfoOptional => 'Необязательно';

  @override
  String get intakeClosedReasonQuestion => 'По какому основанию окончено?';

  @override
  String get intakeClosedReasonActualExecution =>
      'Фактическое исполнение (долг погашен)';

  @override
  String get intakeClosedReasonSentToEmployer =>
      'Исполнительные документы направлены для удержания на работу должника';

  @override
  String get intakeClosedReasonImpossible =>
      'Невозможность взыскания (нет имущества)';

  @override
  String get intakeWritLostQuestion => 'Терялся ли исполнительный лист?';

  @override
  String get intakeWritLostBailiffs => 'Да, потеряли приставы (при окончании)';

  @override
  String get intakeWritLostCreditor => 'Да, потерял(а) я';

  @override
  String get intakeClosingOrderQuestion =>
      'Есть ли на руках постановление об окончании?';

  @override
  String get intakeAnswerYes => 'Да';

  @override
  String get intakeAnswerNo => 'Нет';

  @override
  String get intakeAnswerUnknown => 'Не знаю';

  @override
  String get intakeDebtorTitle => 'О должнике';

  @override
  String get intakeDebtorIntro =>
      'Всё необязательно. Что не знаете — пропустите, уточним позже.';

  @override
  String get intakeDebtorWantedCaps => 'Розыск';

  @override
  String get intakeDebtorWorkCaps => 'Работа и имущество';

  @override
  String get intakeDebtorFamilyCaps => 'Семья и транспорт';

  @override
  String get intakeDebtorLiabilityCaps => 'Ответственность';

  @override
  String get intakeDebtorDocumentsCaps => 'Документы';

  @override
  String get intakeDebtorWantedQuestion => 'Должник в официальном розыске?';

  @override
  String get intakeDebtorWantedLink => 'Проверить в реестре розыска';

  @override
  String get intakeDebtorHidingQuestion => 'Есть ли признаки, что скрывается?';

  @override
  String get intakeDebtorHidingBailiff => 'Пристав не может найти';

  @override
  String get intakeDebtorHidingSelf => 'Сам скрывается';

  @override
  String get intakeDebtorEmploymentQuestion =>
      'Что из себя представляет должник?';

  @override
  String get intakeDebtorEmploymentOfficial => 'Работает официально';

  @override
  String get intakeDebtorEmploymentUnofficial => 'Работает неофициально';

  @override
  String get intakeDebtorEmploymentPension => 'Пенсионер';

  @override
  String get intakeDebtorEmploymentOfficialAndPension =>
      'Работает официально и получает пенсию';

  @override
  String get intakeDebtorEmploymentUnemployed => 'Не работает';

  @override
  String get intakeDebtorEmploymentHiddenIncome => 'Скрывает доход';

  @override
  String get intakeDebtorPropertyQuestion => 'Есть ли имущество?';

  @override
  String get intakeDebtorPropertyMovable => 'Движимое';

  @override
  String get intakeDebtorPropertyReal => 'Недвижимое';

  @override
  String get intakeDebtorPropertyBoth => 'И то, и другое';

  @override
  String get intakeDebtorMarriageQuestion => 'Должник в новом браке?';

  @override
  String get intakeDebtorSpousePropertyQuestion =>
      'Есть ли имущество на супругу?';

  @override
  String get intakeDebtorSpouseKindsQuestion => 'Какое?';

  @override
  String get intakeDebtorMultiHint => 'Можно выбрать несколько';

  @override
  String get intakeDebtorSpouseKindCar => 'Автомобиль';

  @override
  String get intakeDebtorSpouseKindApartment => 'Квартира';

  @override
  String get intakeDebtorSpouseKindHouse => 'Дом';

  @override
  String get intakeDebtorSpouseKindLand => 'Земельный участок';

  @override
  String get intakeDebtorSpouseKindDacha => 'Дачный дом';

  @override
  String get intakeDebtorDrivesQuestion =>
      'Управляет ли ТС? (водительские права)';

  @override
  String get intakeDebtorAdministrativeQuestion =>
      'Привлекался ли к административной ответственности? (ст. 5.35.1 КоАП)';

  @override
  String get intakeDebtorAdministrativeDateQuestion => 'Дата постановления';

  @override
  String get intakeDebtorWorksQuestion => 'Отработал ли обязательные работы?';

  @override
  String get intakeDebtorWorksServed => 'Отработал';

  @override
  String get intakeDebtorWorksNotServed => 'Не отработал';

  @override
  String get intakeDebtorCriminalQuestion =>
      'Привлекался ли к уголовной ответственности? (ст. 157 УК РФ)';

  @override
  String get intakeDebtorDocumentsQuestion =>
      'Какие документы из материалов ИП есть на руках?';

  @override
  String get intakeDebtorDocumentOpeningOrder => 'Постановление о возбуждении';

  @override
  String get intakeDebtorDocumentDebtCalc => 'Расчёт задолженности';

  @override
  String get intakeDebtorDocumentRefusals => 'Постановления об отказе';

  @override
  String get intakeDebtorDocumentComplaints => 'Жалобы и ответы на них';

  @override
  String get intakeDebtorDocumentOther => 'Другое';

  @override
  String get intakeDebtorDocumentsNone => 'Ничего нет';

  @override
  String get intakeSubmissionsTitle => 'Что уже подавалось';

  @override
  String get intakeSubmissionsEmptyTitle => 'Ничего не подавали?';

  @override
  String get intakeSubmissionsEmptyText =>
      'Если вы уже писали приставу — добавьте подачи. Мы не предложим повторить то же самое, а по отпискам сразу пойдём в жалобу.';

  @override
  String get intakeSubmissionsAdd => 'Добавить подачу';

  @override
  String get intakeSubmissionsSkip => 'Ничего не подавали — к ситуации';

  @override
  String get intakeSubmissionsToSituation => 'К описанию ситуации';

  @override
  String get intakeErrorSubmittedAtMissing =>
      'Без даты не посчитать, сколько ждать ответа';

  @override
  String get intakeErrorDeliveredBeforeSent =>
      'Дата вручения не может быть раньше отправки';

  @override
  String get intakeErrorResponseBeforeDelivered =>
      'Ответ не может прийти раньше, чем документ вручили';

  @override
  String get intakeErrorResponseAtMissing =>
      'Без даты ответа не посчитать срок жалобы';

  @override
  String get intakeErrorResponseMissing => 'Выберите, что получили в ответ';

  @override
  String get intakeErrorRefusalKindMissing =>
      'Выберите вид отказа — от него зависит, куда жаловаться';

  @override
  String get intakeErrorRejected => 'Проверьте это поле';

  @override
  String get intakeErrorSubmittedBeforePlan =>
      'Дата раньше, чем построен план: отметьте подачу по нему';

  @override
  String get intakeSubmissionFormTitle => 'Подача';

  @override
  String get intakeSubmissionDocumentCaps => 'Документ';

  @override
  String get intakeSubmissionChannelCaps => 'Как подавали';

  @override
  String get intakeSubmissionResponseCaps => 'Что получили в ответ';

  @override
  String get intakeSubmissionChangeDocument => 'Изменить';

  @override
  String get intakeSubmissionChannelInPerson => 'Лично под штамп';

  @override
  String get intakeSubmissionChannelPost => 'Почтой';

  @override
  String get intakeSubmissionSubmittedAtLabel => 'Дата подачи';

  @override
  String get intakeSubmissionSentAtLabel => 'Дата отправки';

  @override
  String get intakeSubmissionDeliveredAtLabel => 'Дата вручения';

  @override
  String get intakeSubmissionResponseAtLabel => 'Дата получения ответа (копии)';

  @override
  String get intakeSubmissionChannelBanner =>
      'Госуслуги как канал не учитываем: подтверждением считается штамп о приёме или почтовое уведомление.';

  @override
  String get intakeSubmissionResponseNone => 'Ответа пока нет';

  @override
  String get intakeSubmissionResponseFormalReply =>
      'Отписка — ответили не по существу';

  @override
  String get intakeSubmissionResponseRefusal => 'Отказ';

  @override
  String get intakeSubmissionResponseUnmotivated =>
      'Постановление об отказе в удовлетворении ходатайства (в рамках ФЗ-229)';

  @override
  String get intakeSubmissionResponseMotivated =>
      'Определение об отказе в возбуждении дела (по КоАП)';

  @override
  String get intakeSubmissionResponseCertificate => 'Справка';

  @override
  String get intakeSubmissionResponseNotice => 'Уведомление';

  @override
  String get intakeSubmissionResponseFulfilled => 'Требование выполнено';

  @override
  String get intakeSubmissionRefusalCaption =>
      'От вида отказа зависит, куда жаловаться.';

  @override
  String get intakeSubmissionSave => 'Сохранить подачу';

  @override
  String get intakeSubmissionDelete => 'Удалить подачу';

  @override
  String get intakeSubmissionDeleteTitle => 'Удалить подачу?';

  @override
  String intakeSubmissionDeleteText(String title) {
    return '«$title» пропадёт из списка. Если план уже построен, его нужно будет обновить.';
  }

  @override
  String get intakeSubmissionDeleteAction => 'Удалить';

  @override
  String get intakeSubmissionDeleteCancel => 'Отмена';

  @override
  String intakeSubmissionNotInCatalog(String templateId) {
    return '$templateId — документа нет в каталоге';
  }

  @override
  String get intakeDocumentPickerTitle => 'Какой документ';

  @override
  String intakeDocumentPickerSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count документа',
      many: '$count документов',
      few: '$count документа',
      one: '$count документ',
    );
    return 'Каталог · $_temp0';
  }

  @override
  String get intakeDocumentPickerSearchHint => 'Название документа';

  @override
  String get intakeDocumentPickerSearchClear => 'Очистить поиск';

  @override
  String get intakeDocumentPickerSearchEmpty => 'Ничего не нашли';

  @override
  String get intakeDocumentPickerErrorTitle =>
      'Список документов не загрузился';

  @override
  String get intakeRegionPickerTitle => 'Регион';

  @override
  String get intakeRegionPickerSubtitle => 'Производство';

  @override
  String get intakeRegionPickerSearchHint => 'Название или код';

  @override
  String get intakeRegionPickerSearchClear => 'Очистить поиск';

  @override
  String get intakeRegionPickerEmptyTitle => 'Ничего не нашлось';

  @override
  String get intakeRegionPickerEmptyText =>
      'Проверьте название или введите код региона, например 77.';

  @override
  String get intakeRegionPickerEmptyAction => 'Сбросить поиск';

  @override
  String get intakeSubmissionsListSubtitle =>
      'Что уже подавали приставу. Мы не предложим подать то же самое повторно, а по отпискам сразу пойдём в жалобу.';

  @override
  String intakeSubmissionRowInPerson(String date) {
    return 'Подано лично $date';
  }

  @override
  String intakeSubmissionRowPost(String date) {
    return 'Почтой $date';
  }

  @override
  String get intakeSubmissionPillNone => 'Ответа нет';

  @override
  String get intakeSubmissionPillFormalReply => 'Отписка';

  @override
  String get intakeSubmissionPillRefusal => 'Отказ';

  @override
  String get intakeSubmissionPillMotivated => 'Определение';

  @override
  String get intakeSubmissionPillCertificate => 'Справка';

  @override
  String get intakeSubmissionPillNotice => 'Уведомление';

  @override
  String get intakeSubmissionPillFulfilled => 'Выполнено';

  @override
  String intakeSubmissionPillWithDate(String label, String date) {
    return '$label · $date';
  }

  @override
  String get intakeSubmissionMarkTitle => 'Отметить подачу';

  @override
  String intakeSubmissionMarkSubtitle(int number, String title) {
    return 'Шаг $number · $title';
  }

  @override
  String get intakeSubmissionMarkSubtitleNoStep => 'Документ плана';

  @override
  String get intakeSubmissionMarkChannelCaps => 'Как подали';

  @override
  String intakeSubmissionFromPlanStep(int number) {
    return 'Из плана · шаг $number';
  }

  @override
  String get intakeSubmissionFromPlan => 'Из плана';

  @override
  String intakeSubmissionDueCaption(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Ответ ждём до $date — $days рабочих дня.',
      many: 'Ответ ждём до $date — $days рабочих дней.',
      few: 'Ответ ждём до $date — $days рабочих дня.',
      one: 'Ответ ждём до $date — $days рабочий день.',
    );
    return '$_temp0';
  }

  @override
  String intakeSubmissionDecisionDueCaption(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Решение ждём до $date — $days суток.',
      many: 'Решение ждём до $date — $days суток.',
      few: 'Решение ждём до $date — $days суток.',
      one: 'Решение ждём до $date — $days сутки.',
    );
    return '$_temp0';
  }

  @override
  String intakeSubmissionAppealDueCaption(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Жалобу — до $date, $days рабочих дня с вручения копии.',
      many: 'Жалобу — до $date, $days рабочих дней с вручения копии.',
      few: 'Жалобу — до $date, $days рабочих дня с вручения копии.',
      one: 'Жалобу — до $date, $days рабочий день с вручения копии.',
    );
    return '$_temp0';
  }

  @override
  String intakeSubmissionCourtAppealDueCaption(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Жалобу в суд — до $date, $days суток с вручения копии.',
      many: 'Жалобу в суд — до $date, $days суток с вручения копии.',
      few: 'Жалобу в суд — до $date, $days суток с вручения копии.',
      one: 'Жалобу в суд — до $date, $days сутки с вручения копии.',
    );
    return '$_temp0';
  }

  @override
  String get intakeSubmissionFromSubmissions => 'Мои подачи';

  @override
  String intakeSubmissionCaseDeleteText(String title, String date) {
    return '«$title» от $date пропадёт из «Мои подачи», срок перестанем считать.';
  }

  @override
  String get intakeSubmissionCaseDeleteExitText =>
      'Жалоба по этому ответу останется в плане, план отметим как устаревший.';

  @override
  String get intakeSubmissionDeleteFailed =>
      'Не удалось удалить подачу. Проверьте интернет и повторите';

  @override
  String get intakeSubmissionSaveFailed =>
      'Не удалось сохранить подачу. Проверьте интернет и повторите';

  @override
  String get intakeSubmissionRejected => 'Не удалось сохранить подачу';

  @override
  String get intakeSubmissionTrackingNumberLabel => 'Почтовый идентификатор';

  @override
  String get intakeSubmissionTrackingNumberHint =>
      '14 цифр. Есть в приложении и на сайте «Почта России», даже если квитанция не сохранилась';

  @override
  String get intakeErrorTrackingNumberMissing =>
      'Укажите почтовый идентификатор';

  @override
  String get intakeErrorTrackingNumberInvalid => 'Нужно 14 цифр';

  @override
  String get intakeSubmissionDocKindLabel => 'Вид ответа · необязательно';

  @override
  String get intakeSubmissionDocKindRuling => 'Постановление';

  @override
  String get intakeSubmissionDocKindOther => 'Иной ответ';

  @override
  String get intakeSubmissionNumberLabel => 'Номер документа · необязательно';

  @override
  String get intakeSubmissionNumberHint => 'Например, 77001/26/558812';

  @override
  String get intakeSubmissionEssenceLabel => 'Суть ответа · необязательно';

  @override
  String get intakeSubmissionEssenceHint => 'Выберите из списка';

  @override
  String get intakeSubmissionEssenceSheetTitle => 'Суть ответа';

  @override
  String get intakeSubmissionEssenceClear => 'Сбросить суть ответа';

  @override
  String get intakeSubmissionEssenceClose => 'Закрыть';

  @override
  String get intakeSubmissionEssenceRefuseDebtCalc =>
      'Отказ в расчёте задолженности';

  @override
  String get intakeSubmissionEssenceRefuseAccountArrest =>
      'Отказ в аресте счетов';

  @override
  String get intakeSubmissionEssenceRefuseSpecialRightLimit =>
      'Отказ в ограничении специального права';

  @override
  String get intakeSubmissionEssenceRefuseAccountingCheck =>
      'Отказ в проверке бухгалтерии';

  @override
  String get intakeSubmissionEssenceRefuseAddressVisit =>
      'Отказ в выходе по адресу';

  @override
  String get intakeSubmissionEssenceRefuseSearch => 'Отказ в розыске';

  @override
  String get intakeSubmissionEssenceRefuseAdminLiability =>
      'Отказ в привлечении к административной ответственности';

  @override
  String get intakeSubmissionEssenceOther => 'Иное';

  @override
  String get intakeSubmissionEssenceTextHint =>
      'Своими словами, что ответил пристав';

  @override
  String get situationTitle => 'Опишите ситуацию';

  @override
  String get situationNewCase => 'Новое дело';

  @override
  String situationCaseSubtitle(String title) {
    return 'Дело · $title';
  }

  @override
  String get situationPrompt =>
      'Своими словами: что происходит, что делал пристав, что отвечал. Чем конкретнее, тем точнее план.';

  @override
  String get situationHintsLabel => 'Добавьте, если подходит';

  @override
  String get situationShortText =>
      'Опишите ситуацию хотя бы парой предложений — иначе план будет общим';

  @override
  String get situationHintBailiffInactive => 'Пристав бездействует';

  @override
  String get situationHintHidesIncome => 'Скрывает доход';

  @override
  String get situationHintDebtorHiding => 'Должник скрывается';

  @override
  String get situationHintNotInitiated => 'Не возбуждено';

  @override
  String get situationHintProceedingsClosed => 'Производство окончено';

  @override
  String get situationSubmit => 'Разобрать ситуацию';

  @override
  String get situationPrivacy =>
      'Имена и адреса не передаются модели — только суть ситуации';

  @override
  String get situationWallTitle => 'Нужен аккаунт';

  @override
  String get situationWallText =>
      'Разбор занимает до 20 секунд, а план и документы останутся в деле — к ним вы будете возвращаться месяцами. Регистрация займёт минуту, анкета и описание сохранены.';

  @override
  String get situationWallCreateAccount => 'Создать аккаунт';

  @override
  String get situationWallClose => 'Закрыть';

  @override
  String get turnCaption =>
      'Обычно до 20 секунд. Можно закрыть экран — результат сохранится.';

  @override
  String get turnCancel => 'Отменить';

  @override
  String get turnSlowTitle => 'Идёт разбор';

  @override
  String get turnSlowText =>
      'Связь с сервером медленная. Разбор продолжается — как только план будет готов, придёт уведомление.';

  @override
  String get turnSlowWait => 'Ждать и получить уведомление';

  @override
  String get turnSlowRetryNow => 'Повторить сейчас';

  @override
  String get turnErrorTitle => 'Не удалось получить план';

  @override
  String get turnErrorText =>
      'Сервер не ответил. Проверьте интернет и повторите — анкета и описание сохранены.';

  @override
  String get turnErrorFooter =>
      'Анкета и описание сохранены — заполнять заново не придётся';

  @override
  String get turnBackToCase => 'Вернуться к делу';

  @override
  String questionsTitle(int round) {
    return 'Уточнение $round из 3';
  }

  @override
  String questionsBlockTitle(String block) {
    return '$block · вопросы';
  }

  @override
  String get questionsBackToPlan => 'Вернуться к плану';

  @override
  String get questionsBlockSkipped =>
      'Часть ответов уже есть в анкете — эти вопросы пропускаем.';

  @override
  String get questionsAnswerDateInvalid => 'Дата — дд.мм.гггг';

  @override
  String get questionsAnswerDateInFuture =>
      'Дата не может быть позже сегодняшней';

  @override
  String get questionsAnswerMonthInvalid =>
      'Месяц — мм.гггг, не позже текущего';

  @override
  String get questionsAnswerMonthBeforeStart => 'Раньше начала периода';

  @override
  String get questionsSubtitle => 'Ответы уточняют план';

  @override
  String get questionsBanner =>
      'Пара вопросов, которых не было в анкете. От ответов зависит набор документов.';

  @override
  String get questionsContinue => 'Продолжить';

  @override
  String get questionsErrorTitle => 'Не удалось показать вопросы';

  @override
  String get questionsErrorText =>
      'Проверьте интернет и повторите — ответы, которые вы уже дали, сохранены.';

  @override
  String get questionsAnswerRequired => 'Выберите ответ';

  @override
  String questionsAnswerPeriodInvalid(String year) {
    return 'Годы — четыре цифры, не позже $year. «С года» — не позже «По год»';
  }

  @override
  String get questionsAnswerFieldRequired =>
      'Заполните поле или нажмите «Не знаю»';

  @override
  String get questionsAnswerNothingSelected =>
      'Отметьте вариант или «Ничего из этого»';

  @override
  String questionsFieldOptional(String label) {
    return '$label · необязательно';
  }

  @override
  String get planBlocksTitle => 'Что ещё можно сделать';

  @override
  String get planAddBlock => 'Добавить спецблок';

  @override
  String get planAddAnotherBlock => 'Добавить другой спецблок';

  @override
  String planSectionSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count шага',
      many: '$count шагов',
      few: '$count шага',
      one: '$count шаг',
    );
    return '$_temp0';
  }

  @override
  String planSectionSubmitBy(String steps, String date) {
    return '$steps · подать до $date';
  }

  @override
  String planSectionReplyBy(String steps, String date) {
    return '$steps · ответ до $date';
  }

  @override
  String planSectionOverdue(String date) {
    return 'Срок подачи прошёл $date';
  }

  @override
  String get planSectionDone => 'Все шаги выполнены';

  @override
  String planGoToBlock(String block) {
    return 'Перейти к блоку «$block»';
  }

  @override
  String get planAlgorithmBase => 'Пристав бездействует';

  @override
  String get planAlgorithmNotOpened => 'Производство не возбуждено';

  @override
  String get planAlgorithmClosedWithDebt =>
      'Производство окончено, а долг остался';

  @override
  String get planAlgorithmHiddenIncome => 'Должник скрывает доход';

  @override
  String get planAlgorithmSearch => 'Должника нужно найти';

  @override
  String get planAlgorithmReopen => 'Производство нужно возобновить';

  @override
  String planSubtitle(String debtor, String date) {
    return '$debtor · план от $date';
  }

  @override
  String planMetricSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'шага',
      many: 'шагов',
      few: 'шага',
      one: 'шаг',
    );
    return '$_temp0';
  }

  @override
  String planMetricDocuments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'документа',
      many: 'документов',
      few: 'документа',
      one: 'документ',
    );
    return '$_temp0';
  }

  @override
  String get planMetricNearestDeadline => 'ближайший срок';

  @override
  String get planMetricResponseDeadline => 'срок ответа';

  @override
  String get planMetricNone => '—';

  @override
  String get planWarningsTitle => 'Предупреждения';

  @override
  String get planAssumptionsTitle => 'Допущения';

  @override
  String get planAssumptionWrong => 'Это не так';

  @override
  String get planStepsCaps => 'Шаги';

  @override
  String get planSwitchStatusNotOpened => 'Изменить статус на «Не возбуждено»';

  @override
  String get planReplyArrived => 'Пришёл ответ';

  @override
  String planStaleBanner(String date) {
    return 'Факты изменились $date — план собран до этого. Пересобрать займёт около 20 секунд.';
  }

  @override
  String get planStaleBannerAction => 'Обновить план';

  @override
  String get planSubmitHint =>
      'Ходатайства отправляйте почтой 1 классом с описью вложения и почтовым идентификатором или отдавайте в канцелярию ОСП под штамп: срок ответа 13 рабочих дней — со дня штампа. Жалобы в ГУФССП и выше — только почтой.';

  @override
  String get planSubmitHintNotOpened =>
      'Заявление с исполнительным листом отправляйте почтой 1 классом с описью вложения и почтовым идентификатором или отдавайте в канцелярию ОСП под штамп: на возбуждение производства — 6 рабочих дней (3 + 3) со дня получения листа ОСП.';

  @override
  String get planSubmitHintCourt =>
      'Подать в канцелярию районного суда лично под штамп, либо через портал ГАС \"Правосудие\" (электронно), либо почтой с описью вложения.';

  @override
  String get planDocMissing => 'Нужны данные';

  @override
  String get planDocSubmitted => 'Подано';

  @override
  String planWaitBadge(String date) {
    return 'Ответ до $date';
  }

  @override
  String planSubmitBadge(String date) {
    return 'Подать до $date';
  }

  @override
  String get planNoteLawyerTitle => 'Нужна помощь юриста';

  @override
  String get planStepMarkAction => 'Отметить';

  @override
  String get planStepMarkChange => 'Изменить отметку';

  @override
  String get planStepMarkCaption => 'Вы отметили';

  @override
  String planStepMarkDateAnswer(String label, String date) {
    return '$label: $date';
  }

  @override
  String planNotBeforeTitle(String date) {
    return 'Срок по закону — до $date';
  }

  @override
  String get planChecklistTitle => 'Что приложить';

  @override
  String get planAlternativesOr => 'или';

  @override
  String get planLinkFsspOspSearch => 'Поиск отдела ФССП';

  @override
  String get planLinkFsspIpDatabase => 'Банк данных ФССП';

  @override
  String get planLinkRosimRegional => 'ТУ Росимущества';

  @override
  String get planLinkTorgiGovLots => 'torgi.gov.ru';

  @override
  String get planLinkAlimonyIndexationCalc => 'Калькулятор индексации';

  @override
  String get planLinkAlimonyIndexationCalcCondition => 'если алименты в ТДС';

  @override
  String get planLinkRosstatSalaries => 'Таблица СЗП Росстата';

  @override
  String get planLinkRosstatSalariesCondition =>
      'если алименты в долях, а должник не работает';

  @override
  String get planLinkFsspWantedSearch => 'Проверить в реестре розыска';

  @override
  String get planLinkPenaltyCalc => 'Калькулятор неустойки';

  @override
  String get planNoActionTitle => 'Действий не требуется';

  @override
  String planDeadlineDate(String date) {
    return 'до $date';
  }

  @override
  String planDeadlineWorkingDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days раб. дня',
      many: '$days раб. дней',
      few: '$days раб. дня',
      one: '$days раб. день',
    );
    return '$_temp0';
  }

  @override
  String planDeadlineCalendarDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days суток',
      many: '$days суток',
      few: '$days суток',
      one: '$days сутки',
    );
    return '$_temp0';
  }

  @override
  String planDeadlineFromDelivery(String amount) {
    return '$amount с вручения';
  }

  @override
  String planDeadlineFromRefusal(String amount) {
    return '$amount с вручения копии';
  }

  @override
  String planDeadlineFromArrestImposed(String amount) {
    return '$amount с наложения ареста';
  }

  @override
  String planDeadlineFromAppraisalDone(String amount) {
    return '$amount с оценки';
  }

  @override
  String planDeadlineFromRulingReceived(String amount) {
    return '$amount с получения определения';
  }

  @override
  String planDeadlineMonths(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months месяца',
      many: '$months месяцев',
      few: '$months месяца',
      one: '$months месяц',
    );
    return '$_temp0';
  }

  @override
  String planDeadlineFromWritReceived(String amount) {
    return '$amount с получения листа';
  }

  @override
  String get planSituationChanged => 'Ситуация изменилась';

  @override
  String get planDownloadAll => 'Скачать все';

  @override
  String get planNothingToDownload =>
      'Скачивать нечего: документы появятся, когда придёт ответ';

  @override
  String planArchiveName(String date) {
    return 'Документы по алиментам $date.zip';
  }

  @override
  String planDownloadSheetTitle(int ready, int total) {
    return 'Готово $ready из $total';
  }

  @override
  String planDownloadSheetMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count документа не войдут в архив: для них не хватает данных.',
      many: '$count документов не войдут в архив: для них не хватает данных.',
      few: '$count документа не войдут в архив: для них не хватает данных.',
      one: '$count документ не войдёт в архив: для него не хватает данных.',
    );
    return '$_temp0';
  }

  @override
  String get planDownloadSheetCaps => 'Не войдут в архив';

  @override
  String get planDownloadReady => 'Скачать готовые';

  @override
  String get planDownloadFillIn => 'Дозаполнить';

  @override
  String planDownloadDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Скачано $count документа',
      many: 'Скачано $count документов',
      few: 'Скачано $count документа',
      one: 'Скачан $count документ',
    );
    return '$_temp0';
  }

  @override
  String planDownloadPartial(int saved, int attempted, String title) {
    return 'Скачано $saved из $attempted. «$title» не собрался — откройте его и повторите';
  }

  @override
  String get planDownloadFailed =>
      'Не удалось собрать документы. Проверьте интернет и повторите';

  @override
  String get planDownloadOpen => 'Открыть';

  @override
  String get planDocumentDownloaded => 'Документ скачан';

  @override
  String get planDocumentMissingFields => 'Для документа не хватает данных';

  @override
  String get planDocumentDownloadFailed =>
      'Не удалось скачать документ. Проверьте интернет и повторите';

  @override
  String get planStopTitle => 'Разбор остановлен';

  @override
  String planStopSubtitle(String debtor, String date) {
    return '$debtor · $date';
  }

  @override
  String get planStopAlertTitle => 'Здесь нужен юрист';

  @override
  String get planStopFindLawyer => 'Обратиться к юристу';

  @override
  String get planLawyerSheetTitle => 'Обратиться к юристу';

  @override
  String get planLawyerTelegram => 'Telegram';

  @override
  String get planLawyerMax => 'Max';

  @override
  String get planLawyerWriteTelegram => 'Написать в Telegram';

  @override
  String get planLawyerWriteMax => 'Написать в Max';

  @override
  String planLawyerOpenFailed(String messenger) {
    return 'Не удалось открыть $messenger';
  }

  @override
  String get planHowToSheetTitle => 'Как подать обращение';

  @override
  String planHowToOpenSite(String site) {
    return 'Открыть сайт $site';
  }

  @override
  String get planQuoteCopy => 'Скопировать';

  @override
  String get planQuoteCopied => 'Скопировано';

  @override
  String get planQuoteCopiedToast => 'Текст скопирован';

  @override
  String get planGuideTitle => 'Скачать инструкцию по иску (PDF)';

  @override
  String get planGuideTitleDownloaded => 'Инструкция по иску (PDF)';

  @override
  String planGuideCaption(String size) {
    return 'PDF · $size · для вас, в суд не подаётся';
  }

  @override
  String get planGuideCaptionNoSize => 'PDF · для вас, в суд не подаётся';

  @override
  String get planGuideDownloading => 'Скачивается…';

  @override
  String planGuideDownloaded(String size) {
    return 'Скачано · $size';
  }

  @override
  String get planGuideOpen => 'Открыть';

  @override
  String get planGuideFailed => 'Не скачалось. Проверьте интернет';

  @override
  String get planPretrialFirstComplaints => 'Сначала подать жалобы';

  @override
  String get planDeadlineOverdue => 'Срок подачи прошёл';

  @override
  String planDeadlineOverdueDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Срок подачи прошёл ($days рабочих дня)',
      many: 'Срок подачи прошёл ($days рабочих дней)',
      few: 'Срок подачи прошёл ($days рабочих дня)',
      one: 'Срок подачи прошёл ($days рабочий день)',
    );
    return '$_temp0';
  }

  @override
  String get planOverdueDocumentCaption =>
      '10 рабочих дней с последнего отказа прошли. Укажите уважительную причину и приложите доказательства';

  @override
  String commonFileSizeMb(String size) {
    return '$size МБ';
  }

  @override
  String get planStopEditAnswer => 'Изменить ответ';

  @override
  String get planStopWhyTitle => 'Почему останавливаемся';

  @override
  String get planStopCanDoTitle => 'Что можно сделать сейчас';

  @override
  String get planStopReasonAbroad =>
      'Должник за границей — приставы не помогут. Приложение не сможет собрать документы для этого случая.';

  @override
  String get planStopWhyAbroad =>
      'Вы указали, что должник живёт или работает за границей. Для взыскания за рубежом нужны другие правила, в приложении их нет.';

  @override
  String get planStopCanDoAbroad1 =>
      'Сохраните исполнительный документ и копии поданных заявлений';

  @override
  String get planStopCanDoAbroad2 =>
      'Запишите, что известно о стране и работе должника';

  @override
  String get planStopReasonOutOfScope =>
      'Ситуация не подходит под алгоритмы приложения. Собрать документы для неё мы не сможем.';

  @override
  String get planStopWhyOutOfScope =>
      'То, что вы описали, не совпадает ни с одним сценарием приложения. Любой план здесь был бы догадкой.';

  @override
  String get planStopCanDoOutOfScope1 =>
      'Проверьте ответы: возможно, где-то закралась ошибка';

  @override
  String get planStopCanDoOutOfScope2 =>
      'Сохраните исполнительный документ и переписку с приставом';

  @override
  String get planStopReasonAppealCassation =>
      'Нужно обжаловать решение суда — приложение с этим не работает.';

  @override
  String get planStopWhyAppealCassation =>
      'Вы хотите оспорить решение суда. Это судебный процесс, а не работа с приставом.';

  @override
  String get planStopCanDoAppealCassation1 =>
      'Сохраните копию решения суда и отметьте, когда вы его получили';

  @override
  String planSubtitleNoAlgorithm(String date) {
    return 'План от $date';
  }

  @override
  String get documentTitle => 'Документ';

  @override
  String documentSubtitle(int number, String title) {
    return 'Шаг $number · $title';
  }

  @override
  String get documentSubtitleNoStep => 'Документ плана';

  @override
  String documentPillMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Нужны данные · $count поля',
      many: 'Нужны данные · $count полей',
      few: 'Нужны данные · $count поля',
      one: 'Нужны данные · $count поле',
    );
    return '$_temp0';
  }

  @override
  String get documentPillReady => 'Готов к подаче';

  @override
  String get documentPillWait => 'Шаблон готовится';

  @override
  String get documentPassportPurpose => 'Зачем';

  @override
  String get documentPassportAddressee => 'Адресат';

  @override
  String get documentPassportHowToSubmit => 'Как подать';

  @override
  String get documentPassportResponseTerm => 'Срок ответа';

  @override
  String documentPillSubmitted(String date) {
    return 'Подано $date';
  }

  @override
  String get documentPassportSubmitted => 'Подано';

  @override
  String documentSubmittedInPerson(String date) {
    return 'Лично, $date';
  }

  @override
  String documentSubmittedPost(String date) {
    return 'Почтой, $date';
  }

  @override
  String get documentPassportResponseDue => 'Ответ до';

  @override
  String documentMarkBanner(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other:
          'После подачи отметьте дату — с неё пойдёт отсчёт $days рабочего дня.',
      many:
          'После подачи отметьте дату — с неё пойдёт отсчёт $days рабочих дней.',
      few:
          'После подачи отметьте дату — с неё пойдёт отсчёт $days рабочих дней.',
      one:
          'После подачи отметьте дату — с неё пойдёт отсчёт $days рабочего дня.',
    );
    return '$_temp0';
  }

  @override
  String get documentMarkBannerNoDays =>
      'После подачи отметьте дату — с неё пойдёт отсчёт срока ответа.';

  @override
  String get documentMark => 'Отметить';

  @override
  String get documentMarkAgain => 'Отметить ещё раз';

  @override
  String documentMarkedToast(String date) {
    return 'Подача отмечена. Ответ ждём до $date';
  }

  @override
  String get documentMarkedToastNoDate => 'Подача отмечена.';

  @override
  String get documentPassportWhenToSubmit => 'Когда подавать';

  @override
  String documentAddresseeBailiff(String name, String osp) {
    return 'Пристав $name, $osp';
  }

  @override
  String documentAddresseeBailiffOnly(String name) {
    return 'Пристав $name';
  }

  @override
  String get documentFillCaps => 'Дозаполните';

  @override
  String documentFieldOptional(String label) {
    return '$label · необязательно';
  }

  @override
  String documentFieldParagraph(String paragraph) {
    return 'Если оставить пустым, абзац $paragraph не войдёт в документ.';
  }

  @override
  String get documentFieldEmpty => 'Без этого поля документ не сформировать';

  @override
  String get documentFieldBadDate => 'Проверьте дату: такой нет';

  @override
  String get documentFieldBadNumber => 'Введите только цифры';

  @override
  String get documentFieldRejected => 'Проверьте это поле';

  @override
  String get documentPiiBanner =>
      'Данные попадут только в этот документ и не сохраняются в приложении.';

  @override
  String get documentUfsspBanner =>
      'Адрес и руководитель ГУФССП — не те, что у ОСП. Сайт ГУФССП региона (адрес оканчивается на fssp.gov.ru): меню → «Руководство» → «Руководство Главного управления». Адрес — меню → «Контакты» → «Перейти к разделу».';

  @override
  String get documentUfsspOpenSite => 'Открыть сайт';

  @override
  String get documentOnlyBanner => 'Попадёт только в этот документ.';

  @override
  String get documentWaitTitle => 'Шаблона пока нет';

  @override
  String get documentWaitText =>
      'Документ входит в план, но его шаблон ещё проверяет юрист.';

  @override
  String get documentBuild => 'Сформировать документ';

  @override
  String get documentShare => 'Поделиться';

  @override
  String get documentDownload => 'Скачать .docx';

  @override
  String get documentBuildFailed =>
      'Не удалось собрать документ. Проверьте интернет и повторите';

  @override
  String get documentFileFailed =>
      'Файл не сохранился. Повторите или выберите «Поделиться»';

  @override
  String get documentLoadErrorTitle => 'Не удалось открыть документ';

  @override
  String get documentLoadErrorText => 'Проверьте интернет и повторите';

  @override
  String get documentLoadErrorGoneText => 'Документ больше недоступен';

  @override
  String get documentBackToPlan => 'Вернуться к плану';

  @override
  String get submissionsTitle => 'Мои подачи';

  @override
  String get submissionsTabActive => 'Активные';

  @override
  String submissionsTabActiveCount(int count) {
    return 'Активные $count';
  }

  @override
  String get submissionsTabAnswered => 'С ответом';

  @override
  String submissionsTabAnsweredCount(int count) {
    return 'С ответом $count';
  }

  @override
  String get submissionsTabAll => 'Все';

  @override
  String get submissionsMark => 'Отметить подачу';

  @override
  String get submissionsEmptyTitle => 'Подач пока нет';

  @override
  String get submissionsEmptyText =>
      'Подали документ из плана — отметьте дату. С неё начнём считать срок ответа пристава.';

  @override
  String get submissionsEmptyActive =>
      'Сейчас ничего не ждём. Ответы — во вкладке «С ответом».';

  @override
  String get submissionsEmptyAnswered =>
      'Ответов пока нет. Когда пристав ответит, нажмите на подачу и отметьте ответ.';

  @override
  String get submissionsOfflineTitle => 'Нет связи';

  @override
  String get submissionsOfflineText =>
      'Подачи загрузятся, когда интернет вернётся.';

  @override
  String get submissionsServerTitle => 'Не удалось загрузить подачи';

  @override
  String get submissionsServerText => 'Попробуйте ещё раз через минуту.';

  @override
  String get submissionsNotFoundTitle => 'Дело не найдено';

  @override
  String get submissionsNotFoundText =>
      'Его удалили или открыли по старой ссылке.';

  @override
  String get submissionsNotFoundAction => 'К списку дел';

  @override
  String get submissionsDeletedToast => 'Подача удалена';

  @override
  String get submissionsGoneToast => 'Этой подачи уже нет — список обновили';

  @override
  String submissionsSubmittedInPerson(String date) {
    return 'Подано лично $date';
  }

  @override
  String submissionsSubmittedByPost(String date) {
    return 'Почтой $date';
  }

  @override
  String submissionsSentByPost(String date) {
    return 'Почтой · отправлено $date';
  }

  @override
  String submissionsSubtitleWithAnswer(String submitted, String answer) {
    return '$submitted · $answer';
  }

  @override
  String submissionsAnswerReply(String date) {
    return 'ответ $date';
  }

  @override
  String submissionsAnswerCertificate(String date) {
    return 'справка $date';
  }

  @override
  String submissionsAnswerNotice(String date) {
    return 'уведомление $date';
  }

  @override
  String submissionsAnswerRefusal(String date) {
    return 'отказ $date';
  }

  @override
  String submissionsAnswerDecision(String date) {
    return 'определение $date';
  }

  @override
  String submissionsAnswerResolution(String date) {
    return 'постановление $date';
  }

  @override
  String get submissionsStatusWaiting => 'Ждём';

  @override
  String get submissionsStatusCheck => 'Проверка';

  @override
  String get submissionsStatusOverdue => 'Срок вышел';

  @override
  String get submissionsStatusInTransit => 'В пути';

  @override
  String get submissionsStatusRefusal => 'Отказ';

  @override
  String get submissionsStatusDecision => 'Определение';

  @override
  String get submissionsStatusFormalReply => 'Отписка';

  @override
  String get submissionsStatusCertificate => 'Справка';

  @override
  String get submissionsStatusNotice => 'Уведомление';

  @override
  String get submissionsStatusFulfilled => 'Выполнено';

  @override
  String get submissionsStatusSent => 'Направлено';

  @override
  String submissionsElapsedWorkingDays(int elapsed, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$elapsed из $total рабочих дней',
      many: '$elapsed из $total рабочих дней',
      few: '$elapsed из $total рабочих дней',
      one: '$elapsed из $total рабочего дня',
    );
    return '$_temp0';
  }

  @override
  String submissionsElapsedCalendarDays(int elapsed, int total) {
    return '$elapsed из $total суток';
  }

  @override
  String submissionsResponseDue(String date) {
    return 'ответ до $date';
  }

  @override
  String submissionsDecisionDue(String date) {
    return 'решение до $date';
  }

  @override
  String submissionsResponseOverdue(String date) {
    return 'ответ был нужен до $date';
  }

  @override
  String submissionsDecisionOverdue(String date) {
    return 'решение было нужно до $date';
  }

  @override
  String submissionsAppealDue(String date) {
    return 'жалобу — до $date';
  }

  @override
  String submissionsCourtAppealDue(String date) {
    return 'жалобу в суд — до $date';
  }

  @override
  String submissionsResponseTerm(String term) {
    return 'Срок ответа — $term';
  }

  @override
  String get submissionsCheckNote =>
      'Обычно 3 суток. Могут продлить до 10, прокурор — до 30.';

  @override
  String get submissionsInTransitNote => 'Вручения ещё не было — срок не идёт.';

  @override
  String get submissionsSentNote => 'Сроки не отслеживаем — просто направляем.';

  @override
  String submissionsAppealExpired(String date) {
    return 'Срок жалобы истёк $date';
  }

  @override
  String get submissionsExitOverdue =>
      'Ответа нет в срок — основание для жалобы начальнику ОСП.';

  @override
  String get submissionsExitOverdueDecision =>
      'Постановления нет в срок — основание для жалобы прокурору.';

  @override
  String get submissionsExitFormalReply =>
      'Отписка — основание для жалобы начальнику ОСП.';

  @override
  String get submissionsExitCertificate =>
      'Справка — основание для жалобы начальнику ОСП.';

  @override
  String get submissionsExitNotice =>
      'Уведомление — основание для жалобы начальнику ОСП.';

  @override
  String submissionsExitRefusal(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Жалоба на отказ — в течение $days рабочих дней.',
      many: 'Жалоба на отказ — в течение $days рабочих дней.',
      few: 'Жалоба на отказ — в течение $days рабочих дней.',
      one: 'Жалоба на отказ — в течение $days рабочего дня.',
    );
    return '$_temp0';
  }

  @override
  String get submissionsExitMotivated =>
      'Жалоба в районный суд. Срок в сутках, выходные считаются.';

  @override
  String get submissionsExitResolution =>
      'Обжаловать можно в любое время — прокурору или в суд.';

  @override
  String submissionsExitInPlan(String text) {
    return '$text Документ добавлен в план.';
  }

  @override
  String get submissionsOpenComplaint => 'Открыть жалобу';

  @override
  String get submissionsOpenExit => 'Открыть';

  @override
  String get submissionsResponseArrived => 'Ответ пришёл — отметить';

  @override
  String get submissionsAddDelivery => 'Добавить дату вручения';

  @override
  String planSubmissionsOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Срок ответа вышел · $count подачи',
      many: 'Срок ответа вышел · $count подач',
      few: 'Срок ответа вышел · $count подачи',
      one: 'Срок ответа вышел · $count подача',
    );
    return '$_temp0';
  }

  @override
  String planSubmissionsWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ждут ответа',
      many: '$count ждут ответа',
      few: '$count ждут ответа',
      one: '$count ждёт ответа',
    );
    return '$_temp0';
  }

  @override
  String planSubmissionsWaitingNearest(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ждут ответа · ближайший $date',
      many: '$count ждут ответа · ближайший $date',
      few: '$count ждут ответа · ближайший $date',
      one: '$count ждёт ответа · ближайший $date',
    );
    return '$_temp0';
  }

  @override
  String planSubmissionsWaitingAppeal(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ждут ответа · жалоба до $date',
      many: '$count ждут ответа · жалоба до $date',
      few: '$count ждут ответа · жалоба до $date',
      one: '$count ждёт ответа · жалоба до $date',
    );
    return '$_temp0';
  }

  @override
  String planSubmissionsAppeal(String date) {
    return 'Жалоба до $date';
  }

  @override
  String documentMarkBannerCalendar(int days) {
    return 'После подачи отметьте дату — с неё пойдёт отсчёт $days суток.';
  }

  @override
  String get documentMarkBannerNoDeadline =>
      'После подачи отметьте дату — сохраним подачу в «Мои подачи».';

  @override
  String documentMarkedToastDecision(String date) {
    return 'Подача отмечена. Решение ждём до $date';
  }

  @override
  String get documentSubmissionsBanner =>
      'Срок и ответ пристава отслеживаем в «Мои подачи».';

  @override
  String get documentSubmissionsOpen => 'Открыть';

  @override
  String get casesTitle => 'Мои дела';

  @override
  String get casesNowCaps => 'Сейчас';

  @override
  String get casesListCaps => 'Дела';

  @override
  String get casesNewCase => 'Новое дело';

  @override
  String get casesDraftTitle => 'Новое дело';

  @override
  String get casesEmptyTitle => 'Пока нет ни одного дела';

  @override
  String get casesEmptyText =>
      'Заведите дело: короткая анкета, описание ситуации — и через минуту у вас план с документами.';

  @override
  String get casesEmptyAction => 'Завести первое дело';

  @override
  String get casesRequirementsTitle => 'Что понадобится';

  @override
  String get casesRequirementWrit => 'Исполнительный лист или судебный приказ';

  @override
  String get casesRequirementDebtor => 'ФИО и дата рождения должника';

  @override
  String get casesRequirementCase => 'Номер производства, если возбуждено';

  @override
  String get casesOfflineTitle => 'Нет соединения';

  @override
  String get casesOfflineText => 'Проверьте интернет и повторите.';

  @override
  String get casesServerTitle => 'Не удалось загрузить дела';

  @override
  String get casesServerText => 'Попробуйте ещё раз через минуту.';

  @override
  String get casesStaleOfflineToast =>
      'Нет связи — показываем последнее сохранённое';

  @override
  String get casesStaleServerToast => 'Не удалось обновить дела';

  @override
  String get casesStartFailedToast =>
      'Не удалось начать новое дело. Попробуйте ещё раз';

  @override
  String casesJoin(String first, String second) {
    return '$first · $second';
  }

  @override
  String get casesPillProcessing => 'Идёт разбор';

  @override
  String get casesPillOverdue => 'Срок вышел';

  @override
  String get casesPillMissingData => 'Нужны данные';

  @override
  String get casesPillReady => 'К подаче';

  @override
  String get casesPillStale => 'План устарел';

  @override
  String get casesPillDraft => 'Черновик';

  @override
  String get casesNowOverdueTitle => 'Подайте жалобу начальнику ОСП';

  @override
  String get casesPillRefusal => 'Отказ';

  @override
  String get casesPillRuling => 'Определение';

  @override
  String get casesPillFormalReply => 'Отписка';

  @override
  String get casesPillLawyer => 'Нужен юрист';

  @override
  String get casesPillWaiting => 'Ждём ответ';

  @override
  String get casesGuestMark => 'Последнее изменённое';

  @override
  String casesLineOverdue(String date) {
    return 'ответа нет с $date';
  }

  @override
  String get casesLineOverdueNoDate => 'срок ответа вышел';

  @override
  String casesLineAppeal(String date) {
    return 'жалобу до $date';
  }

  @override
  String casesLineRuling(String date) {
    return 'жалобу в суд до $date';
  }

  @override
  String get casesLineFormalReplyInPlan => 'жалоба добавлена в план';

  @override
  String get casesLineFormalReplyNotInPlan => 'можно обжаловать';

  @override
  String get casesLineAppealNoDeadline => 'жалоба без срока';

  @override
  String casesLineAppealExpired(String date) {
    return 'срок жалобы истёк $date';
  }

  @override
  String get casesLineStop => 'дальше нужен юрист';

  @override
  String casesLineMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count документа ждут данных',
      many: '$count документов ждут данных',
      few: '$count документа ждут данных',
      one: '$count документ ждёт данных',
    );
    return '$_temp0';
  }

  @override
  String get casesLineMissingNoCount => 'документы ждут данных';

  @override
  String casesLineReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count документа не поданы',
      many: '$count документов не поданы',
      few: '$count документа не поданы',
      one: '$count документ не подан',
    );
    return '$_temp0';
  }

  @override
  String get casesLineReadyNoCount => 'документы не поданы';

  @override
  String casesLineStale(String date) {
    return 'факты изменились $date';
  }

  @override
  String get casesLineAnalyzing => 'собираем план';

  @override
  String casesLineAwaiting(String date) {
    return 'ответ до $date';
  }

  @override
  String casesLineInTransit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'письма в пути · срок не идёт',
      one: 'письмо в пути · срок не идёт',
    );
    return '$_temp0';
  }

  @override
  String casesLineDraftStep(int step, int total) {
    return 'анкета $step из $total · плана нет';
  }

  @override
  String get casesLineDraftElsewhere =>
      'анкета на другом устройстве · плана нет';

  @override
  String get casesLineDraftNoPlan => 'плана нет';

  @override
  String casesLineSubmissions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count подачи',
      many: '$count подач',
      few: '$count подачи',
      one: '$count подача',
    );
    return '$_temp0';
  }

  @override
  String casesCounterAppeals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count жалобы',
      many: '$count жалоб',
      few: '$count жалобы',
      one: '$count жалоба',
    );
    return '$_temp0';
  }

  @override
  String casesCounterMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ждут данных',
      many: '$count ждут данных',
      few: '$count ждут данных',
      one: '$count ждёт данных',
    );
    return '$_temp0';
  }

  @override
  String casesCounterReady(int count) {
    return '$count к подаче';
  }

  @override
  String casesCounterAwaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ждут ответа',
      many: '$count ждут ответа',
      few: '$count ждут ответа',
      one: '$count ждёт ответа',
    );
    return '$_temp0';
  }

  @override
  String casesNowOverdueText(String date) {
    return 'Пристав не ответил в срок — срок вышел $date.';
  }

  @override
  String get casesNowOverdueTextNoDate => 'Пристав не ответил в срок.';

  @override
  String casesNowRefusalTitle(String date) {
    return 'Подайте жалобу на отказ до $date';
  }

  @override
  String get casesNowRefusalText =>
      'Пришёл отказ. Жалоба на отказ — в течение 10 рабочих дней.';

  @override
  String casesNowRulingTitle(String date) {
    return 'Подайте жалобу в суд до $date';
  }

  @override
  String get casesNowRulingText =>
      'Пришло определение. Срок в сутках, выходные считаются.';

  @override
  String get casesNowFormalReplyTitle => 'Подайте жалобу начальнику ОСП';

  @override
  String get casesNowFormalReplyText =>
      'Пришла отписка — это основание для жалобы.';

  @override
  String get casesNowNoDeadlineTitle => 'Обжалуйте отказ';

  @override
  String get casesNowNoDeadlineText =>
      'Пришёл отказ. Обжаловать можно в любое время — прокурору или в суд.';

  @override
  String get casesNowExpiredTitle =>
      'Подайте жалобу и попросите восстановить срок';

  @override
  String casesNowExpiredText(String date) {
    return 'Срок жалобы истёк $date. Жалобу всё ещё можно подать — вместе с просьбой восстановить срок.';
  }

  @override
  String get casesNowInPlan => 'Документ добавлен в план.';

  @override
  String get casesNowLawyerTitle => 'Обратитесь к юристу';

  @override
  String get casesNowLawyerText =>
      'Ситуация выходит за рамки плана. Покажем, к кому обратиться.';

  @override
  String casesNowMissingReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count документа уже готовы.',
      many: '$count документов уже готовы.',
      few: '$count документа уже готовы.',
      one: '$count документ уже готов.',
    );
    return '$_temp0';
  }

  @override
  String casesNowSubmitTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Подайте $count готовых документа',
      many: 'Подайте $count готовых документов',
      few: 'Подайте $count готовых документа',
      one: 'Подайте $count готовый документ',
    );
    return '$_temp0';
  }

  @override
  String get casesNowSubmitText =>
      'Скачайте, подайте и отметьте дату — с неё начнём считать срок.';

  @override
  String get casesNowUpdateTitle => 'Обновите план';

  @override
  String casesNowUpdateText(String date) {
    return 'Факты изменились $date — план собран до этого. Пересобрать займёт около 20 секунд.';
  }

  @override
  String casesNowMissingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Дозаполните $count документа',
      many: 'Дозаполните $count документов',
      few: 'Дозаполните $count документа',
      one: 'Дозаполните $count документ',
    );
    return '$_temp0';
  }

  @override
  String get casesNowMissingTitleNoCount => 'Дозаполните документы';

  @override
  String get casesNowReadyTitleNoCount => 'Документы готовы к подаче';

  @override
  String casesNowMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ещё $count дела требуют действия',
      many: 'Ещё $count дел требуют действия',
      few: 'Ещё $count дела требуют действия',
      one: 'Ещё $count дело требует действия',
    );
    return '$_temp0';
  }

  @override
  String get casesActionComplaint => 'Открыть жалобу';

  @override
  String get casesActionStop => 'Что делать дальше';

  @override
  String get casesActionFillIn => 'Дозаполнить';

  @override
  String get casesActionDownload => 'Скачать';

  @override
  String get casesActionUpdatePlan => 'Обновить план';

  @override
  String casesSheetTitle(int count) {
    return 'Требуют действия · $count';
  }

  @override
  String casesHubSubtitlePlan(String date) {
    return 'план от $date';
  }

  @override
  String get casesHubSubtitleDraft => 'черновик';

  @override
  String get casesHubSubtitleStop => 'разбор остановлен';

  @override
  String get casesHubDebtorUnknown => 'Должник не указан';

  @override
  String casesHubDebtorBorn(String date) {
    return 'род. $date';
  }

  @override
  String casesRubles(String amount) {
    return '$amount ₽';
  }

  @override
  String casesHubDebtAt(String date) {
    return 'долг на $date';
  }

  @override
  String get casesHubDebt => 'долг';

  @override
  String get casesHubDebtUnknown => 'долг не рассчитан';

  @override
  String casesHubIpNumber(String number) {
    return '№ $number';
  }

  @override
  String casesHubWritFrom(String type, String date) {
    return '$type от $date';
  }

  @override
  String get casesEnforcementActive => 'ИП возбуждено';

  @override
  String get casesEnforcementNotOpened => 'ИП не возбуждено';

  @override
  String get casesEnforcementClosed => 'ИП окончено';

  @override
  String get casesEnforcementUnknown => 'Статус ИП неизвестен';

  @override
  String get casesWritList => 'Исполнительный лист';

  @override
  String get casesWritOrder => 'Судебный приказ';

  @override
  String get casesHubPlanCaps => 'Текущий план';

  @override
  String casesHubSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'шага',
      many: 'шагов',
      few: 'шага',
      one: 'шаг',
    );
    return '$_temp0';
  }

  @override
  String casesHubDocuments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'документа',
      many: 'документов',
      few: 'документа',
      one: 'документ',
    );
    return '$_temp0';
  }

  @override
  String get casesHubNearest => 'ближайший срок';

  @override
  String get casesHubOpenPlan => 'Открыть план';

  @override
  String casesHubPlanMeta(int version, String date) {
    return 'версия $version · $date';
  }

  @override
  String get casesHubOpenOldPlan => 'Открыть прежний план';

  @override
  String casesHubPlanVersion(int version) {
    return 'версия $version';
  }

  @override
  String casesHubStaleBanner(String date) {
    return 'Факты изменились $date — план собран до этого. Пересобрать займёт около 20 секунд.';
  }

  @override
  String get casesHubStaleBannerAction => 'Обновить';

  @override
  String get casesHubDocumentsCaps => 'Документы';

  @override
  String get casesHubReady => 'готовы';

  @override
  String get casesHubMissing => 'нужны данные';

  @override
  String get casesHubAllDocuments => 'Все документы';

  @override
  String get casesHubNoPlanTitle => 'Плана пока нет';

  @override
  String get casesHubNoPlanText =>
      'Опишите, что происходит, — через минуту будет план с документами.';

  @override
  String get casesHubStopTitle => 'Разбор остановлен';

  @override
  String get casesHubStopText =>
      'План по этой ситуации не собран. Посмотрите, что делать дальше.';

  @override
  String get casesHubSituationChanged => 'Ситуация изменилась';

  @override
  String get casesHubSituationCaption =>
      'Расскажите, что изменилось — план пересоберём под новые факты';

  @override
  String get casesHubDescribe => 'Описать ситуацию';

  @override
  String get casesHubUpdatePlan => 'Обновить план';

  @override
  String get casesHubWhatNext => 'Что делать дальше';

  @override
  String get casesHubFactsCaps => 'Факты дела';

  @override
  String get casesFactParties => 'Стороны';

  @override
  String casesFactPartiesSummary(String name) {
    return 'должник $name';
  }

  @override
  String get casesFactCreditor => 'Взыскатель';

  @override
  String get casesFactDebtor => 'Должник';

  @override
  String get casesFactBirthDate => 'Дата рождения';

  @override
  String get casesFactChildren => 'Дети';

  @override
  String casesFactChildrenSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ребёнка',
      many: '$count детей',
      few: '$count ребёнка',
      one: 'Один ребёнок',
    );
    return '$_temp0';
  }

  @override
  String get casesFactWrit => 'Исполнительный документ';

  @override
  String get casesFactWritType => 'Вид';

  @override
  String get casesFactNumber => 'Номер';

  @override
  String get casesFactIssuedBy => 'Кем выдан';

  @override
  String get casesFactIssuedAt => 'Дата выдачи';

  @override
  String get casesFactEnforcement => 'Производство и долг';

  @override
  String get casesFactStatus => 'Статус';

  @override
  String get casesFactIpNumber => 'Номер ИП';

  @override
  String get casesFactOsp => 'Отдел';

  @override
  String get casesFactBailiff => 'Пристав';

  @override
  String get casesFactWritSent => 'Лист направлен в ОСП';

  @override
  String get casesFactWritChannel => 'Способ';

  @override
  String get casesFactWritReceivedAt => 'Получен ОСП';

  @override
  String get casesFactClosedReason => 'Основание окончания';

  @override
  String get casesFactWritLost => 'Терялся ли лист';

  @override
  String get casesFactClosingOrder => 'Постановление об окончании';

  @override
  String get casesFactDebt => 'Долг';

  @override
  String get casesFactSubmissions => 'Прошлые подачи';

  @override
  String casesFactSubmissionsSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count подачи',
      many: '$count подач',
      few: '$count подачи',
      one: '$count подача',
    );
    return '$_temp0';
  }

  @override
  String get casesFactEmpty => 'Не заполнено';

  @override
  String get casesFactFill => 'Заполнить';

  @override
  String get casesHubNotFoundTitle => 'Дело не найдено';

  @override
  String get casesHubNotFoundText =>
      'Его удалили или открыли по старой ссылке.';

  @override
  String get casesHubNotFoundAction => 'К списку дел';

  @override
  String get casesHubOfflineTitle => 'Нет связи';

  @override
  String get casesHubOfflineText => 'Дело откроется, когда интернет вернётся.';

  @override
  String get casesHubServerTitle => 'Не удалось загрузить дело';

  @override
  String get casesHubServerText => 'Попробуйте ещё раз через минуту.';

  @override
  String get casesHubFallbackTitle => 'Дело';

  @override
  String get casesHubOpenTurn => 'Смотреть разбор';

  @override
  String get casesHubProcessingTitle => 'Идёт разбор';

  @override
  String get casesHubProcessingText =>
      'Разбираем ситуацию — план появится, когда разбор закончится.';

  @override
  String get appUpdateTitle => 'Обновите приложение';

  @override
  String get appUpdateText =>
      'В этой версии дела не загрузятся — мы изменили, как приложение получает данные. Всё, что вы сохранили, на месте.';

  @override
  String get appUpdateAppStore => 'Обновить в App Store';

  @override
  String get appUpdateGooglePlay => 'Обновить в Google Play';

  @override
  String get authLoginSessionExpired => 'Сеанс закончился. Войдите ещё раз';

  @override
  String get commonCancel => 'Отмена';

  @override
  String get commonCaseArchivedElsewhere =>
      'Дело завершили на другом устройстве — изменения не сохранились';

  @override
  String get caseActionsRename => 'Переименовать';

  @override
  String get caseActionsArchive => 'Завершить дело';

  @override
  String get caseActionsArchiveWait => 'Дождитесь, пока соберём план';

  @override
  String get caseActionsRestore => 'Вернуть в работу';

  @override
  String get caseActionsDelete => 'Удалить дело';

  @override
  String get caseActionsDeleteDraft => 'Удалить анкету';

  @override
  String get caseActionsNewCase => 'Новое дело';

  @override
  String caseActionsDraftStep(int step, int total) {
    return 'анкета, $step из $total шагов';
  }

  @override
  String get caseRenameTitle => 'Название дела';

  @override
  String get caseRenameLabel => 'Название';

  @override
  String get caseRenameHelper =>
      'Видно только вам. План и документы не меняются.';

  @override
  String get caseRenameRestore => 'Вернуть название из плана';

  @override
  String get caseRenameSave => 'Сохранить';

  @override
  String get caseRenameFailed => 'Не удалось сохранить название';

  @override
  String get caseDeleteTitle => 'Удалить дело?';

  @override
  String caseDeleteText(String title) {
    return '«$title» удалится вместе со всем, что в нём есть. Сроки перестанем считать, напоминаний не будет.';
  }

  @override
  String caseDeletePlanVersion(int version) {
    return 'План, версия $version';
  }

  @override
  String caseDeleteDocuments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count документа',
      many: '$count документов',
      few: '$count документа',
      one: '$count документ',
    );
    return '$_temp0';
  }

  @override
  String caseDeleteSubmissions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count подачи и их сроки',
      many: '$count подач и их сроки',
      few: '$count подачи и их сроки',
      one: '$count подача и её сроки',
    );
    return '$_temp0';
  }

  @override
  String get caseDeleteHistory => 'История и факты дела';

  @override
  String caseDeleteDraftRow(int step, int total) {
    return 'Анкета, $step из $total шагов';
  }

  @override
  String get caseDeleteFootnote => 'Скачанные .docx на телефоне останутся.';

  @override
  String get caseDeleteAction => 'Удалить';

  @override
  String get caseDeleteDraftTitle => 'Удалить анкету?';

  @override
  String get caseDeleteDraftText =>
      'Анкета сохранена только на этом телефоне. После удаления заполнять придётся заново.';

  @override
  String get caseDeletedToast => 'Дело удалено';

  @override
  String get caseDraftDeletedToast => 'Анкета удалена';

  @override
  String get caseUndo => 'Отменить';

  @override
  String get caseDeleteFailed => 'Не удалось удалить дело';

  @override
  String get caseArchiveTitle => 'Завершить дело?';

  @override
  String get caseArchiveText =>
      'Отметьте, если взыскание закончилось: долг погашен, ребёнок вырос или вы договорились. Дело уйдёт в «Завершённые».';

  @override
  String get caseArchiveNote =>
      'План, документы и история сохранятся. Сроки и напоминания остановим. Вернуть в работу можно в любой момент.';

  @override
  String get caseArchiveAction => 'Завершить';

  @override
  String get caseArchivedToast => 'Дело завершено';

  @override
  String get caseArchiveFailed => 'Не удалось завершить дело';

  @override
  String get caseRestoredToast => 'Дело снова в работе';

  @override
  String get caseRestoreFailed => 'Не удалось вернуть дело в работу';

  @override
  String get casesArchivedSection => 'Завершённые';

  @override
  String get casesPillArchived => 'Завершено';

  @override
  String casesLineArchived(String debtor, String date) {
    return '$debtor · завершено $date';
  }

  @override
  String casesLineArchivedNoDebtor(String date) {
    return 'завершено $date';
  }

  @override
  String get casesNoActiveTitle => 'Дел в работе нет';

  @override
  String get casesNoActiveText =>
      'Завершённые — ниже. Если долг снова появился, верните дело в работу или заведите новое.';

  @override
  String get casesHubActions => 'Действия с делом';

  @override
  String casesArchivedBanner(String date) {
    return 'Дело завершено $date. Сроки не считаем, напоминаний нет.';
  }

  @override
  String casesHubArchivedPlan(int version) {
    return 'План · версия $version';
  }

  @override
  String casesHubArchivedDocuments(int count) {
    return 'Документы · $count';
  }

  @override
  String casesHubArchivedSubmissions(int count) {
    return 'Мои подачи · $count';
  }

  @override
  String get submissionsDeadlineFrozen => 'срок не идёт';

  @override
  String get profileTitle => 'Профиль';

  @override
  String profileAccountSince(String date) {
    return 'Аккаунт с $date';
  }

  @override
  String profileAccountSinceCases(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дела',
      many: '$count дел',
      few: '$count дела',
      one: '$count дело',
    );
    return 'Аккаунт с $date · $_temp0';
  }

  @override
  String get profileGuestTitle => 'Вы вошли как гость';

  @override
  String get profileGuestSubtitle => 'Дело хранится только на этом телефоне';

  @override
  String get profileGuestText =>
      'Создайте аккаунт, чтобы разобрать ситуацию и получить план. Анкета перенесётся в аккаунт без потерь.';

  @override
  String get profileGuestRegister => 'Создать аккаунт';

  @override
  String get profileGuestLogin => 'Войти в аккаунт';

  @override
  String get profileAboutGroup => 'О приложении';

  @override
  String get profileVersion => 'Версия';

  @override
  String profileVersionValue(String version, String build) {
    return '$version ($build)';
  }

  @override
  String get profileAccountGroup => 'Аккаунт';

  @override
  String get profileLogout => 'Выйти';

  @override
  String get profileDeleteAccount => 'Удалить аккаунт и данные';

  @override
  String get profileLogoutTitle => 'Выйти из аккаунта?';

  @override
  String profileLogoutText(String email) {
    return 'Дела, план и документы останутся в аккаунте. Войдите снова с почтой $email — всё будет на месте.';
  }

  @override
  String get profileLogoutTextNoEmail =>
      'Дела, план и документы останутся в аккаунте.';

  @override
  String get profileLogoutDraftText =>
      'Дела, план и документы останутся в аккаунте. Анкета сохранена только на этом телефоне — после выхода её не будет.';

  @override
  String profileLogoutDraftRow(String title, int step, int total) {
    return '$title · анкета, $step из $total шагов';
  }

  @override
  String get profileLogoutDraftAction => 'Выйти и удалить анкету';

  @override
  String get profileDeleteTitle => 'Удалить аккаунт?';

  @override
  String profileDeleteText(String email) {
    return 'Удалим аккаунт $email и всё, что в нём хранится. Вернуть не получится.';
  }

  @override
  String profileDeleteCases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дела и их планы',
      many: '$count дел и их планы',
      few: '$count дела и их планы',
      one: '$count дело и его план',
    );
    return '$_temp0';
  }

  @override
  String get profileDeletePersonalData => 'Данные о вас, должниках и детях';

  @override
  String get profileDeleteContinue => 'Продолжить';

  @override
  String get profileDeleteHeaderTitle => 'Удаление аккаунта';

  @override
  String get profileDeleteHeaderStep => 'шаг 2 из 2';

  @override
  String get profileDeletePasswordTitle => 'Введите пароль';

  @override
  String get profileDeletePasswordText =>
      'Это последний шаг. После него аккаунт и все дела удалятся.';

  @override
  String get profileDeletePasswordLabel => 'Пароль';

  @override
  String get profileDeleteForgotPassword => 'Забыли пароль?';

  @override
  String get profileDeleteForever => 'Удалить навсегда';

  @override
  String get profileDeleteInvalidPassword => 'Неверный пароль';

  @override
  String profileDeleteRateLimited(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Слишком много попыток. Повторите через $minutes минуты',
      many: 'Слишком много попыток. Повторите через $minutes минут',
      few: 'Слишком много попыток. Повторите через $minutes минуты',
      one: 'Слишком много попыток. Повторите через $minutes минуту',
    );
    return '$_temp0';
  }

  @override
  String get profileDeleteFailed => 'Не удалось удалить аккаунт';

  @override
  String get profileDeleted => 'Аккаунт и данные удалены';

  @override
  String get historyTitle => 'История';

  @override
  String get historyDraftNote =>
      'Когда опишете ситуацию, здесь появятся план, подачи и ответы пристава.';

  @override
  String historyDateTime(String date, String time) {
    return '$date, $time';
  }

  @override
  String get historyCaseCreated => 'Дело создано';

  @override
  String get historyPlanCreated => 'План составлен';

  @override
  String get historyPlanUpdated => 'План обновлён';

  @override
  String historyPlanSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count шага',
      many: '$count шагов',
      few: '$count шага',
      one: '$count шаг',
    );
    return '$_temp0';
  }

  @override
  String historyPlanDocuments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count документа',
      many: '$count документов',
      few: '$count документа',
      one: '$count документ',
    );
    return '$_temp0';
  }

  @override
  String historyPlanMetrics(String steps, String documents) {
    return '$steps · $documents';
  }

  @override
  String historySubmissionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Поданы документы ($count шт.)',
      one: 'Подан 1 документ',
    );
    return '$_temp0';
  }

  @override
  String get historySubmissionInPerson => 'Лично';

  @override
  String get historySubmissionPost => 'Почтой';

  @override
  String get historySubmissionBoth => 'Лично и почтой';

  @override
  String historyResponseTitle(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'refusal': 'Получен отказ пристава',
      'formal_reply': 'Получена отписка пристава',
      'certificate': 'Получена справка от пристава',
      'notice': 'Получено уведомление от пристава',
      'fulfilled': 'Пристав выполнил требование',
      'other': 'Получен ответ пристава',
    });
    return '$_temp0';
  }

  @override
  String get historyResponseUnknown => 'Получен ответ пристава';

  @override
  String historyResponseAppeal(String date) {
    return 'жалобу — до $date';
  }

  @override
  String historyDocumentPrepared(String title) {
    return 'Подготовлен документ «$title»';
  }

  @override
  String get historyDocumentPreparedUntitled => 'Подготовлен документ';

  @override
  String historyDocumentsPrepared(int count) {
    return 'Подготовлены документы ($count шт.)';
  }

  @override
  String get historyOfflineTitle => 'Нет связи';

  @override
  String get historyOfflineText =>
      'История откроется, когда интернет вернётся.';

  @override
  String get historyServerTitle => 'Не удалось загрузить историю';

  @override
  String get historyServerText => 'Попробуйте ещё раз через минуту.';

  @override
  String get historyNotFoundTitle => 'Дело не найдено';

  @override
  String get historyNotFoundText => 'Его удалили или открыли по старой ссылке.';

  @override
  String get historyNotFoundAction => 'К списку дел';

  @override
  String get historyMoreFailed => 'Не удалось загрузить ещё';

  @override
  String get planArchiveTitle => 'Прежний план';

  @override
  String planArchiveSubtitle(String date) {
    return '$date · архив';
  }

  @override
  String planArchiveBanner(String date) {
    return 'Это прежний план от $date. Сейчас действует обновлённый.';
  }

  @override
  String planArchiveBannerNoCurrent(String date) {
    return 'Это прежний план от $date.';
  }

  @override
  String get planArchiveOpen => 'Открыть';

  @override
  String get planArchiveToCurrent => 'К текущему плану';

  @override
  String get casesHubHistoryCaps => 'История';

  @override
  String get casesHubAllHistory => 'Вся история';
}
