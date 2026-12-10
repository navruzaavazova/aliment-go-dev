part of 'document_bloc.dart';

/// Фазы S9.
enum DocumentPhase {
  /// Каталог, дело и рендер грузятся.
  loading,

  /// Не открылось: с «Повторить» ([DocumentState.canRetry]) или только назад.
  loadError,

  /// S9-wait: шаблона нет.
  wait,

  /// S9-missing, S9-filled, S9-pii — дозаполнение.
  fill,

  /// S9-building: сохраняем поля и собираем.
  building,

  /// S9-ready: документ собран.
  ready,
}

/// Состояние S9.
///
/// Значения полей — ПДн, реквизиты взыскателя — тем более: живут только
/// здесь, пока открыт экран (D61), не в `facts`, не на диске, не в черновике.
/// [toString] их не печатает.
class DocumentState extends Equatable {
  DocumentState({
    required this.target,
    this.phase = DocumentPhase.loading,
    this.passport,
    List<MissingField> fields = const [],
    Map<String, String> texts = const {},
    Map<String, FieldProblem> problems = const {},
    Map<String, Object> sent = const {},
    this.file,
    this.bytes,
    this.fileAction,
    this.canRetry = true,
    this.changed = false,
    this.item,
    this.submission,
    this.submissionDue,
    this.caseTitle,
    this.regionSite,
    this.isReadOnly = false,
  }) : fields = List.unmodifiable(fields),
       texts = Map.unmodifiable(texts),
       problems = Map.unmodifiable(problems),
       sent = Map.unmodifiable(sent);

  final DocumentTarget target;
  final DocumentPhase phase;
  final DocumentPassport? passport;

  /// Поля дозаполнения в порядке шаблона.
  final List<MissingField> fields;

  /// Сырой текст полей по пути.
  final Map<String, String> texts;

  /// Ошибки у полей по пути.
  final Map<String, FieldProblem> problems;

  /// Что уже записано в `facts` удачным `PATCH`: повтор после упавшего
  /// рендера шлёт только рендер.
  final Map<String, Object> sent;

  /// Собранный файл — при [DocumentPhase.ready].
  final DocumentFile? file;

  /// Байты [file] после первого «Скачать» или «Поделиться»: повтор не качает
  /// и не пересобирает.
  final DocumentBytes? bytes;

  /// Идёт «Скачать» или «Поделиться»; `null` — нет.
  final DocumentFileAction? fileAction;

  /// Ошибку открытия можно повторить: не `404`.
  final bool canRetry;

  /// Факты сохранены, документ собран или подача отмечена — S8 перечитает
  /// план.
  final bool changed;

  /// Документ каталога — для формы отметки подачи (AG-0022).
  final CatalogItem? item;

  /// Подача по плану (D62); есть и документ собран — S9-submitted.
  final Submission? submission;

  /// «Ответ до» по [submission] — `due_at` трека бэкенда (D63).
  final DateTime? submissionDue;

  /// Название дела: шапка «из каталога» и «Мои подачи» (AG-0023).
  final String? caseTitle;

  /// Сайт ГУФССП региона дела — «Открыть сайт» в плашке `ufssp_instruction`
  /// (D65); `null` — региона нет, кнопки нет.
  final Uri? regionSite;

  /// Дело завершено (AG-0031, Д-111): без «Отметить»; поля дела не
  /// дозаполняются — только реквизиты взыскателя, их в деле нет.
  final bool isReadOnly;

  /// Поле только для чтения: у завершённого дела всё, кроме `transient`.
  bool isFieldLocked(MissingField field) => isReadOnly && !field.isTransient;

  /// S9-submitted: документ собран и подан по этому плану.
  bool get isSubmitted => phase == DocumentPhase.ready && submission != null;

  /// Плашка «Отметить» на S9-ready: собран, не подан и не «из каталога».
  bool get canMark =>
      phase == DocumentPhase.ready &&
      !isSubmitted &&
      !target.isFromCatalog &&
      !isReadOnly;

  /// Срок шага для плашки «Отметить» (SPEC AG-0023 §6.1): рабочие дни или
  /// сутки от вручения; шага без срока — «сохраним в «Мои подачи»»;
  /// прочее — без числа.
  MarkBannerKind get markBanner {
    final deadline = target.deadline;
    if (deadline == null) return MarkBannerKind.noDeadline;
    if (deadline.from != DeadlineFrom.delivery) return MarkBannerKind.other;

    return switch (deadline.kind) {
      DeadlineKind.workingDays => MarkBannerKind.workingDays,
      DeadlineKind.calendarDays => MarkBannerKind.calendarDays,
      DeadlineKind.months || DeadlineKind.unknown => MarkBannerKind.other,
    };
  }

  /// «НУЖНЫ ДАННЫЕ · N ПОЛЕЙ»: обязательные поля, которых бэкенду не
  /// хватило. Число не убывает по мере ввода — документ ещё не собран.
  int get missingCount => fields.where((field) => field.isRequired).length;

  /// Все обязательные поля чем-то заполнены — «Сформировать» включена.
  /// У завершённого дела пустое обязательное поле дела не заполнить —
  /// «Собрать» неактивна (подсказка — ⏳ Д-113).
  bool get canBuild =>
      DocumentFields.hasAllRequired(fields, texts) &&
      !fields.any((field) => field.isRequired && isFieldLocked(field));

  /// Документ просит реквизиты взыскателя — плашка «не сохраняются» (S9-pii).
  /// Новые обстоятельства тоже `transient`, но у них своя плашка
  /// `document_only` над группой (D65) — вторую рядом не ставим.
  bool get isPii =>
      fields.any((field) => field.isTransient && !field.isDocumentOnly);

  DocumentState copyWith({
    DocumentPhase? phase,
    DocumentPassport? passport,
    List<MissingField>? fields,
    Map<String, String>? texts,
    Map<String, FieldProblem>? problems,
    Map<String, Object>? sent,
    bool? canRetry,
    bool? changed,
    CatalogItem? item,
    String? caseTitle,
    Uri? Function()? regionSite,
    bool? isReadOnly,
  }) => DocumentState(
    target: target,
    phase: phase ?? this.phase,
    passport: passport ?? this.passport,
    fields: fields ?? this.fields,
    texts: texts ?? this.texts,
    problems: problems ?? this.problems,
    sent: sent ?? this.sent,
    file: file,
    bytes: bytes,
    fileAction: fileAction,
    canRetry: canRetry ?? this.canRetry,
    changed: changed ?? this.changed,
    item: item ?? this.item,
    submission: submission,
    submissionDue: submissionDue,
    caseTitle: caseTitle ?? this.caseTitle,
    regionSite: regionSite == null ? this.regionSite : regionSite(),
    isReadOnly: isReadOnly ?? this.isReadOnly,
  );

  /// Собрано: файл есть, байтов ещё нет.
  DocumentState withFile(DocumentFile? file) => DocumentState(
    target: target,
    phase: file == null ? phase : DocumentPhase.ready,
    passport: passport,
    fields: fields,
    texts: texts,
    problems: problems,
    sent: sent,
    file: file,
    canRetry: canRetry,
    changed: changed,
    item: item,
    submission: submission,
    submissionDue: submissionDue,
    caseTitle: caseTitle,
    regionSite: regionSite,
    isReadOnly: isReadOnly,
  );

  /// Подача по плану и срок ответа по ней; `null` — не подан.
  DocumentState withSubmission(Submission? submission, {DateTime? due}) =>
      DocumentState(
        target: target,
        phase: phase,
        passport: passport,
        fields: fields,
        texts: texts,
        problems: problems,
        sent: sent,
        file: file,
        bytes: bytes,
        fileAction: fileAction,
        canRetry: canRetry,
        changed: changed,
        item: item,
        submission: submission,
        submissionDue: submission == null ? null : due,
        caseTitle: caseTitle,
        regionSite: regionSite,
        isReadOnly: isReadOnly,
      );

  /// Байты файла и действие с ним.
  DocumentState withFileWork({
    required DocumentBytes? bytes,
    required DocumentFileAction? action,
  }) => DocumentState(
    target: target,
    phase: phase,
    passport: passport,
    fields: fields,
    texts: texts,
    problems: problems,
    sent: sent,
    file: file,
    bytes: bytes,
    fileAction: action,
    canRetry: canRetry,
    changed: changed,
    item: item,
    submission: submission,
    submissionDue: submissionDue,
    caseTitle: caseTitle,
    regionSite: regionSite,
    isReadOnly: isReadOnly,
  );

  @override
  List<Object?> get props => [
    target,
    phase,
    passport,
    fields,
    texts,
    problems,
    sent,
    file,
    bytes,
    fileAction,
    canRetry,
    changed,
    item,
    submission,
    submissionDue,
    caseTitle,
    regionSite,
    isReadOnly,
  ];

  /// Без значений полей, файла и дат подачи: в них ПДн и реквизиты (D61).
  @override
  String toString() =>
      'DocumentState(${target.templateId}, $phase, '
      'fields: ${fields.length}, filled: ${texts.length}, '
      'problems: ${problems.keys.toList()}, file: ${file != null}, '
      'bytes: ${bytes != null}, fileAction: $fileAction, changed: $changed, '
      'submitted: ${submission != null})';
}

/// Текст плашки «Отметить» по сроку шага.
enum MarkBannerKind { workingDays, calendarDays, noDeadline, other }
