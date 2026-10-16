import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/utils.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/submission_rules.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_input.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:reference/reference.dart';

/// Поля формы подачи в порядке экрана — по ним встаёт ошибка и идёт
/// прокрутка.
enum SubmissionField {
  submittedAt,
  deliveredAt,
  trackingNumber,
  response,
  responseAt,
  responseDocKind,
  responseNumber,
  responseEssence,
  responseEssenceText,
}

/// Форма подачи S4.5b (SPEC §3–§5): что введено, как есть — даты строками.
///
/// Лично — одна дата: подано и вручено в один день, `delivered_at` =
/// `submitted_at`. Почтой — дата отправки и дата вручения; вручения может
/// ещё не быть — подача «в пути», срок не идёт, дату добавляют потом
/// (D63). От вручения бэкенд считает сроки. Поле «Дата подачи» лично и «Дата
/// отправки» почтой — одно и то же [submittedAt], поэтому смена канала
/// дат не стирает, а «почтой → лично» оставляет дату отправки.
///
/// Ответ — один; `null` — не выбран. У документов по 5.35.1 КоАП и 157 УК
/// вместо «Отказ» — два вида отказа (D59). Отметка из плана ответа не
/// спрашивает ([asksResponse]): документ только что подан (SPEC AG-0022 §1).
///
/// Реквизиты ответа для жалобы (D65, D67): почтовый идентификатор — почтой,
/// обязателен; под «Дата ответа» — вид документа и суть списком (при отписке
/// и отказе), номер (кроме справки), суть текстом у справки и уведомления.
/// Реквизиты ответа необязательны; скрытое уходит `null`.
class SubmissionForm extends Equatable {
  const SubmissionForm({
    required this.templateId,
    this.id,
    this.item,
    this.channel = SubmissionChannel.inPerson,
    this.submittedAt = '',
    this.deliveredAt = '',
    this.trackingNumber = '',
    this.response = SubmissionResponse.none,
    this.refusalKind,
    this.responseAt = '',
    this.responseDocKind,
    this.responseNumber = '',
    this.responseEssence,
    this.responseEssenceText = '',
    this.isSplitWithoutCategory = false,
    this.asksResponse = true,
    this.notBefore,
  });

  /// Новая — «Лично» и «Ответа пока нет» (SPEC §3); правка — поля подачи
  /// с её `id`. Из плана — «Лично», дата подачи [today], без ответа (SPEC
  /// AG-0022 §1); почтой дата вручения пустая; дата подачи — не раньше дня
  /// плана.
  factory SubmissionForm.fromArgs(
    SubmissionFormArgs args, {
    required DateTime today,
  }) {
    final plan = args.plan;
    if (plan != null) {
      final planCreatedAt = plan.planCreatedAt;

      return SubmissionForm(
        templateId: args.templateId,
        item: args.item,
        submittedAt: DateInput.format(today),
        asksResponse: false,
        notBefore: planCreatedAt == null
            ? null
            : PlanSubmissions.planDay(planCreatedAt),
      );
    }

    final submission = args.submission;
    if (submission == null) {
      return SubmissionForm(templateId: args.templateId, item: args.item);
    }

    final isPost = submission.channel == SubmissionChannel.post;

    return SubmissionForm(
      templateId: args.templateId,
      id: submission.id,
      item: args.item,
      channel: isPost ? SubmissionChannel.post : SubmissionChannel.inPerson,
      submittedAt: DateInput.format(submission.submittedAt),
      // Лично вручено в день подачи — отдельного поля нет.
      deliveredAt: isPost ? _dateText(submission.deliveredAt) : '',
      trackingNumber: isPost ? submission.trackingNumber ?? '' : '',
      response: switch (submission.response) {
        // Незнакомый ответ (и `reply` до D67) — ответ не выбран.
        SubmissionResponse.unknown => null,
        final response => response,
      },
      refusalKind: switch (submission.refusalKind) {
        RefusalKind.unknown => null,
        final kind => kind,
      },
      // Документа нет в каталоге или у него нет категории (кэш до AG-0019):
      // вид отказа у подачи есть — значит, документ делит отказ. Иначе
      // форма не отметила бы ни один ответ, а сохранение стёрло бы вид.
      isSplitWithoutCategory: submission.refusalKind != null,
      responseAt: _dateText(submission.responseAt),
      responseDocKind: switch (submission.responseDocKind) {
        ResponseDocKind.unknown => null,
        final kind => kind,
      },
      responseNumber: submission.responseNumber ?? '',
      responseEssence: switch (submission.responseEssence) {
        ResponseEssence.unknown => null,
        final essence => essence,
      },
      responseEssenceText: submission.responseEssenceText ?? '',
    );
  }

  /// Виды документа ответа в порядке экрана (ответ клиента 10); справка
  /// и уведомление — ответы, а не виды (D67).
  static const List<ResponseDocKind> docKinds = <ResponseDocKind>[
    ResponseDocKind.ruling,
    ResponseDocKind.other,
  ];

  /// Суть ответа — список клиента 🔒 в его порядке, «Иное» последним.
  static const List<ResponseEssence> essences = <ResponseEssence>[
    ResponseEssence.refuseDebtCalc,
    ResponseEssence.refuseAccountArrest,
    ResponseEssence.refuseSpecialRightLimit,
    ResponseEssence.refuseAccountingCheck,
    ResponseEssence.refuseAddressVisit,
    ResponseEssence.refuseSearch,
    ResponseEssence.refuseAdminLiability,
    ResponseEssence.other,
  ];

  /// Длина почтового идентификатора — ровно столько цифр.
  static const int trackingNumberLength = 14;

  /// Предел номера документа ответа — контракт.
  static const int responseNumberMaxLength = 50;

  /// Предел текста сути при «Иное» — контракт.
  static const int responseEssenceTextMaxLength = 300;

  static final RegExp _trackingNumberPattern = RegExp(r'^\d{14}$');

  /// Вкладки «Лично под штамп · Почтой» по порядку.
  static const List<SubmissionChannel> channels = <SubmissionChannel>[
    SubmissionChannel.inPerson,
    SubmissionChannel.post,
  ];

  final String templateId;

  /// Id правимой подачи — ставит сервер (D63); `null` — новая или подача
  /// черновика анкеты без `id`.
  final String? id;

  /// Документ каталога; `null` — подачи нет в текущей версии каталога.
  final CatalogItem? item;

  final SubmissionChannel channel;

  /// Дата подачи (лично) или отправки (почтой) — как введена.
  final String submittedAt;

  /// Дата вручения — только почтой; пустая — письмо ещё в пути.
  final String deliveredAt;

  /// Почтовый идентификатор — только почтой, как введён.
  final String trackingNumber;

  final SubmissionResponse? response;
  final RefusalKind? refusalKind;
  final String responseAt;

  /// Вид документа ответа; `null` — не выбран.
  final ResponseDocKind? responseDocKind;

  /// Номер документа ответа, как введён.
  final String responseNumber;

  /// Суть ответа из списка клиента; `null` — не выбрана.
  final ResponseEssence? responseEssence;

  /// Суть своими словами — при «Иное».
  final String responseEssenceText;

  /// Блок «Что получили в ответ» есть; из плана — нет, ответ `none`.
  final bool asksResponse;

  /// Из плана — день плана: дата подачи раньше него — ошибка, такую подачу
  /// S9 и S8 не покажут (D62). `null` — без ограничения.
  final DateTime? notBefore;

  bool get isPost => channel == SubmissionChannel.post;

  /// Дата, от которой идёт срок ответа: вручение почтой, лично — день
  /// подачи. `null` — не введена, с ошибкой или письмо в пути.
  DateTime? get deliveredOn =>
      IntakeInput.date(isPost ? deliveredAt : submittedAt);

  /// Поля, от которых зависит срок от вручения, те же, что у [other]:
  /// канал и даты подачи и вручения.
  bool sameDeliveryAs(SubmissionForm other) =>
      channel == other.channel &&
      submittedAt == other.submittedAt &&
      (!isPost || deliveredAt == other.deliveredAt);

  /// Ответ и его дата те же, что у [other] — от них срок жалобы.
  bool sameResponseAs(SubmissionForm other) =>
      answer == other.answer && responseAt == other.responseAt;

  /// Делит ли отказ документ без категории — документа нет в каталоге или
  /// кэш каталога до AG-0019. Решается при открытии формы по виду отказа
  /// подачи и дальше не меняется: выбор ответа не переставляет варианты.
  final bool isSplitWithoutCategory;

  /// Отказ делится на немотивированный и мотивированное определение:
  /// по категории документа, а без неё — [isSplitWithoutCategory].
  bool get isRefusalSplit {
    final category = item?.category;

    return category == null
        ? isSplitWithoutCategory
        : SubmissionRules.isRefusalSplit(category);
  }

  SubmissionAnswer get answer => (response: response, refusalKind: refusalKind);

  /// Ответы в порядке экрана (SPEC §4, ответ клиента 3.7): справка
  /// и уведомление — перед «Требование выполнено» (D67).
  List<SubmissionAnswer> get answers => <SubmissionAnswer>[
    (response: SubmissionResponse.none, refusalKind: null),
    (response: SubmissionResponse.formalReply, refusalKind: null),
    if (isRefusalSplit) ...<SubmissionAnswer>[
      (
        response: SubmissionResponse.refusal,
        refusalKind: RefusalKind.unmotivated,
      ),
      (
        response: SubmissionResponse.refusal,
        refusalKind: RefusalKind.motivated,
      ),
    ] else
      (response: SubmissionResponse.refusal, refusalKind: null),
    (response: SubmissionResponse.certificate, refusalKind: null),
    (response: SubmissionResponse.notice, refusalKind: null),
    (response: SubmissionResponse.fulfilled, refusalKind: null),
  ];

  /// «Дата ответа» — при любом ответе, кроме «Ответа пока нет».
  bool get showsResponseAt =>
      response != null && response != SubmissionResponse.none;

  /// «Почтовый идентификатор» — только почтой.
  bool get showsTrackingNumber => isPost;

  /// Справка или уведомление — суть у них своими словами, без списка
  /// и вида документа (ответ клиента 3.7, D67).
  bool get _isFreeTextAnswer =>
      response == SubmissionResponse.certificate ||
      response == SubmissionResponse.notice;

  /// «Вид ответа» — при отписке и отказе: у них есть документ, на который
  /// жалуются.
  bool get showsDocKind =>
      response == SubmissionResponse.formalReply ||
      response == SubmissionResponse.refusal;

  /// «Суть ответа» списком клиента — там же, где вид.
  bool get showsEssenceList => showsDocKind;

  /// «Номер документа» — при любом ответе, кроме «Ответа пока нет»
  /// и справки: у справки только дата (ответ клиента 3.7).
  bool get showsResponseNumber =>
      showsResponseAt && response != SubmissionResponse.certificate;

  /// Текст сути — при сути «Иное» и у справки и уведомления.
  bool get showsResponseEssenceText =>
      _isFreeTextAnswer ||
      showsEssenceList && responseEssence == ResponseEssence.other;

  /// Блок реквизитов под датой ответа — при любом ответе, кроме «Ответа
  /// пока нет»: у справки в нём только суть.
  bool get showsResponseDetails => showsResponseAt;

  String textOf(SubmissionField field) => switch (field) {
    SubmissionField.submittedAt => submittedAt,
    SubmissionField.deliveredAt => deliveredAt,
    SubmissionField.trackingNumber => trackingNumber,
    SubmissionField.responseAt => responseAt,
    SubmissionField.responseNumber => responseNumber,
    SubmissionField.responseEssenceText => responseEssenceText,
    SubmissionField.response ||
    SubmissionField.responseDocKind ||
    SubmissionField.responseEssence => '',
  };

  /// Текстовое поле [field] как введено; поля выбора не меняет.
  SubmissionForm withText(SubmissionField field, String text) =>
      switch (field) {
        SubmissionField.submittedAt => _copy(submittedAt: text),
        SubmissionField.deliveredAt => _copy(deliveredAt: text),
        SubmissionField.trackingNumber => _copy(trackingNumber: text),
        SubmissionField.responseAt => _copy(responseAt: text),
        SubmissionField.responseNumber => _copy(responseNumber: text),
        SubmissionField.responseEssenceText => _copy(responseEssenceText: text),
        SubmissionField.response ||
        SubmissionField.responseDocKind ||
        SubmissionField.responseEssence => this,
      };

  /// Вид документа ответа; `null` — выбор снят повторным нажатием.
  SubmissionForm withDocKind(ResponseDocKind? value) =>
      _copy(responseDocKind: () => value);

  /// Суть ответа; `null` — сброшена крестиком. Текст «Иное» не стирается:
  /// вернулись к «Иное» — он на месте, иначе уйдёт `null`.
  SubmissionForm withEssence(ResponseEssence? value) =>
      _copy(responseEssence: () => value);

  /// Даты не стираются (SPEC §3).
  SubmissionForm withChannel(SubmissionChannel value) => _copy(channel: value);

  SubmissionForm withAnswer(SubmissionAnswer value) => _copy(
    response: () => value.response,
    refusalKind: () => value.refusalKind,
  );

  /// Другой документ — остальные поля на месте, ответ приводится
  /// к новому документу (`SubmissionRules.normalizeAnswer`).
  SubmissionForm withDocument(CatalogItem value) {
    final normalized = SubmissionRules.normalizeAnswer(
      answer,
      category: value.category,
    );

    return SubmissionForm(
      templateId: value.id,
      id: id,
      item: value,
      channel: channel,
      submittedAt: submittedAt,
      deliveredAt: deliveredAt,
      trackingNumber: trackingNumber,
      response: normalized.response,
      refusalKind: normalized.refusalKind,
      responseAt: responseAt,
      responseDocKind: responseDocKind,
      responseNumber: responseNumber,
      responseEssence: responseEssence,
      responseEssenceText: responseEssenceText,
      asksResponse: asksResponse,
      notBefore: notBefore,
    );
  }

  /// Ошибки по «Сохранить подачу» в порядке полей (SPEC §5). Скрытые поля
  /// не проверяются: дата вручения лично, дата ответа без ответа. Пустая
  /// дата вручения почтой — не ошибка: письмо в пути (D63). Идентификатор
  /// почтой обязателен, 14 цифр (D67) — и у старой подачи без него, и в
  /// отметке из плана. Реквизиты ответа необязательны (D65).
  Map<SubmissionField, IntakeError> validate({required DateTime today}) {
    final submittedAtError =
        IntakeInput.dateError(
          submittedAt,
          today: today,
          whenEmpty: IntakeError.submittedAtMissing,
        ) ??
        _beforePlanError();
    final deliveredAtError = isPost
        ? IntakeInput.dateError(deliveredAt, today: today) ??
              _notBefore(
                deliveredAt,
                submittedAt,
                IntakeError.deliveredBeforeSent,
              )
        : null;
    final responseAtError = showsResponseAt
        ? IntakeInput.dateError(
                responseAt,
                today: today,
                whenEmpty: IntakeError.responseAtMissing,
              ) ??
              _notBefore(
                responseAt,
                // Письмо в пути — ответ не раньше отправки.
                isPost && deliveredAt.trim().isNotEmpty
                    ? deliveredAt
                    : submittedAt,
                IntakeError.responseBeforeDelivered,
              )
        : null;

    return {
      SubmissionField.submittedAt: ?submittedAtError,
      SubmissionField.deliveredAt: ?deliveredAtError,
      SubmissionField.trackingNumber: ?_trackingNumberError(),
      SubmissionField.response: ?(asksResponse ? _answerError() : null),
      SubmissionField.responseAt: ?responseAtError,
    };
  }

  /// Подача для черновика. Зовётся только после [validate] без ошибок —
  /// иначе `StateError`: без даты подачи подачи нет.
  Submission toSubmission() {
    final sent = IntakeInput.date(submittedAt);
    if (sent == null) throw StateError('Подача без даты: форма не проверена');

    final isRefusal = response == SubmissionResponse.refusal;

    return Submission(
      id: id,
      templateId: templateId,
      submittedAt: sent,
      channel: channel,
      deliveredAt: isPost ? IntakeInput.date(deliveredAt) : sent,
      trackingNumber: showsTrackingNumber ? _nonBlank(trackingNumber) : null,
      response: response ?? SubmissionResponse.none,
      responseAt: showsResponseAt ? IntakeInput.date(responseAt) : null,
      refusalKind: isRefusal && isRefusalSplit ? refusalKind : null,
      responseDocKind: showsDocKind ? responseDocKind : null,
      responseNumber: showsResponseNumber ? _nonBlank(responseNumber) : null,
      responseEssence: showsEssenceList ? responseEssence : null,
      responseEssenceText: showsResponseEssenceText
          ? _nonBlank(responseEssenceText)
          : null,
    );
  }

  /// Почтой идентификатор обязателен (ответ клиента 3.8, D67) — ровно
  /// 14 цифр: письмо в ОСП внутреннее, другого формата не бывает (D65).
  IntakeError? _trackingNumberError() {
    if (!showsTrackingNumber) return null;

    final text = trackingNumber.trim();
    if (text.isEmpty) return IntakeError.trackingNumberMissing;

    return _trackingNumberPattern.hasMatch(text)
        ? null
        : IntakeError.trackingNumberInvalid;
  }

  IntakeError? _beforePlanError() {
    final planDay = notBefore;
    final sent = IntakeInput.date(submittedAt);
    if (planDay == null || sent == null) return null;

    return sent.isBefore(planDay) ? IntakeError.submittedBeforePlan : null;
  }

  IntakeError? _answerError() {
    if (response == null) {
      return isRefusalSplit
          ? IntakeError.refusalKindMissing
          : IntakeError.responseMissing;
    }

    final isKindMissing =
        response == SubmissionResponse.refusal &&
        isRefusalSplit &&
        refusalKind == null;

    return isKindMissing ? IntakeError.refusalKindMissing : null;
  }

  /// [later] раньше [earlier] — [error]. Пустую или неверную дату
  /// [earlier] разбирает её собственная проверка.
  static IntakeError? _notBefore(
    String later,
    String earlier,
    IntakeError error,
  ) {
    final laterDate = IntakeInput.date(later);
    final earlierDate = IntakeInput.date(earlier);
    if (laterDate == null || earlierDate == null) return null;

    return laterDate.isBefore(earlierDate) ? error : null;
  }

  static String _dateText(DateTime? date) =>
      date == null ? '' : DateInput.format(date);

  /// Пустая строка — `null`: в фактах нет пустых реквизитов.
  static String? _nonBlank(String text) {
    final trimmed = text.trim();

    return trimmed.isEmpty ? null : trimmed;
  }

  SubmissionForm _copy({
    SubmissionChannel? channel,
    String? submittedAt,
    String? deliveredAt,
    String? trackingNumber,
    SubmissionResponse? Function()? response,
    RefusalKind? Function()? refusalKind,
    String? responseAt,
    ResponseDocKind? Function()? responseDocKind,
    String? responseNumber,
    ResponseEssence? Function()? responseEssence,
    String? responseEssenceText,
  }) => SubmissionForm(
    templateId: templateId,
    id: id,
    item: item,
    channel: channel ?? this.channel,
    submittedAt: submittedAt ?? this.submittedAt,
    deliveredAt: deliveredAt ?? this.deliveredAt,
    trackingNumber: trackingNumber ?? this.trackingNumber,
    response: response == null ? this.response : response(),
    refusalKind: refusalKind == null ? this.refusalKind : refusalKind(),
    responseAt: responseAt ?? this.responseAt,
    responseDocKind: responseDocKind == null
        ? this.responseDocKind
        : responseDocKind(),
    responseNumber: responseNumber ?? this.responseNumber,
    responseEssence: responseEssence == null
        ? this.responseEssence
        : responseEssence(),
    responseEssenceText: responseEssenceText ?? this.responseEssenceText,
    isSplitWithoutCategory: isSplitWithoutCategory,
    asksResponse: asksResponse,
    notBefore: notBefore,
  );

  @override
  List<Object?> get props => [
    templateId,
    id,
    item,
    channel,
    submittedAt,
    deliveredAt,
    trackingNumber,
    response,
    refusalKind,
    responseAt,
    responseDocKind,
    responseNumber,
    responseEssence,
    responseEssenceText,
    isSplitWithoutCategory,
    asksResponse,
    notBefore,
  ];
}
