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

  /// Факты сохранены или документ собран — S8 перечитает план.
  final bool changed;

  /// «НУЖНЫ ДАННЫЕ · N ПОЛЕЙ»: обязательные поля, которых бэкенду не
  /// хватило. Число не убывает по мере ввода — документ ещё не собран.
  int get missingCount => fields.where((field) => field.isRequired).length;

  /// Все обязательные поля чем-то заполнены — «Сформировать» включена.
  bool get canBuild => DocumentFields.hasAllRequired(fields, texts);

  /// Документ просит реквизиты взыскателя — плашка «не сохраняются» (S9-pii).
  bool get isPii => fields.any((field) => field.isTransient);

  DocumentState copyWith({
    DocumentPhase? phase,
    DocumentPassport? passport,
    List<MissingField>? fields,
    Map<String, String>? texts,
    Map<String, FieldProblem>? problems,
    Map<String, Object>? sent,
    bool? canRetry,
    bool? changed,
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
  ];

  /// Без значений полей и файла: в них ПДн и реквизиты (D61).
  @override
  String toString() =>
      'DocumentState(${target.templateId}, $phase, '
      'fields: ${fields.length}, filled: ${texts.length}, '
      'problems: ${problems.keys.toList()}, file: ${file != null}, '
      'bytes: ${bytes != null}, fileAction: $fileAction, changed: $changed)';
}
