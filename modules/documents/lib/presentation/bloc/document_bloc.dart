import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:documents/domain/document_fields.dart';
import 'package:documents/domain/entities/document_outcome.dart';
import 'package:documents/domain/entities/document_passport.dart';
import 'package:documents/domain/entities/document_target.dart';
import 'package:documents/domain/entities/field_problem.dart';
import 'package:documents/domain/entities/mark_submission_outcome.dart';
import 'package:documents/domain/usecases/fetch_document_file_use_case.dart';
import 'package:documents/domain/usecases/load_document_use_case.dart';
import 'package:documents/domain/usecases/render_document_use_case.dart';
import 'package:documents/domain/usecases/save_document_use_case.dart';
import 'package:documents/domain/usecases/save_fields_use_case.dart';
import 'package:documents/domain/usecases/share_document_use_case.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';

part 'document_command.dart';
part 'document_event.dart';
part 'document_state.dart';

/// S9 · Документ (SPEC AG-0021, D61). Состояние экрана выбирают данные:
/// каталог и ответ рендера, а не флаг экрана.
///
/// - Открытие — [LoadDocumentUseCase]: ожидание шаблона, дозаполнение или
///   готовый документ. Ошибка — с «Повторить», `404` — без повтора.
/// - «Сформировать»: изменённые обычные поля — в `facts` ([SaveFieldsUseCase]),
///   затем рендер с реквизитами в `transient_facts`. Повтор после упавшего
///   рендера `PATCH` не повторяет. `422` — ошибки у полей, `409` — ожидание
///   шаблона, сеть — тост с «Повторить»; введённое не сбрасывается.
/// - «Скачать» и «Поделиться» — одни байты: качаются один раз, документ
///   не пересобирается. Правка поля после сборки — снова дозаполнение.
/// - «Отметить» (S9-ready и S9-submitted, AG-0022) — форма отметки
///   поверх S9; записанная подача — S9-submitted без перерендера, тост
///   «Подача отмечена», S8 перечитает план. Дела нет — ошибка без повтора.
/// - Уход с экрана: результат запросов отбрасывается, временный файл
///   «Поделиться» удаляется; при открытии чистится оставшийся с прошлого раза.
class DocumentBloc extends BaseBloc<DocumentEvent, DocumentState>
    with UiCommands<DocumentCommand> {
  DocumentBloc({
    required DocumentTarget target,
    required this._loadDocument,
    required this._saveFields,
    required this._renderDocument,
    required this._fetchFile,
    required this._saveDocument,
    required this._shareDocument,
    required this._shareFiles,
    required this._logger,
  }) : super(DocumentState(target: target)) {
    on<DocumentRequested>(_onRequested, transformer: droppable());
    on<DocumentFieldChanged>(_onFieldChanged);
    on<DocumentBuildTapped>(_onBuildTapped, transformer: droppable());
    on<DocumentDownloadTapped>(_onDownloadTapped, transformer: droppable());
    on<DocumentShareTapped>(_onShareTapped, transformer: droppable());
    on<DocumentMarkTapped>(_onMarkTapped);
    on<DocumentMarkFinished>(_onMarkFinished);
    on<DocumentBackTapped>(_onBackTapped);
    on<DocumentSubmissionsTapped>(_onSubmissionsTapped);
    on<DocumentSubmissionsClosed>(_onSubmissionsClosed);
  }

  final LoadDocumentUseCase _loadDocument;
  final SaveFieldsUseCase _saveFields;
  final RenderDocumentUseCase _renderDocument;
  final FetchDocumentFileUseCase _fetchFile;
  final SaveDocumentUseCase _saveDocument;
  final ShareDocumentUseCase _shareDocument;

  /// Тот же сервис, что у [_shareDocument]: удаляет его временный файл.
  final ShareFileService _shareFiles;
  final Logger _logger;

  Future<void> _onRequested(
    DocumentRequested event,
    Emitter<DocumentState> emit,
  ) async {
    // Файл мог остаться, если приложение убили, пока экран был открыт.
    await _shareFiles.purge();
    emit(state.copyWith(phase: DocumentPhase.loading));
    final result = await _loadDocument(state.target);
    if (isClosed) return;

    result.fold(
      onSuccess: (outcome) => switch (outcome) {
        DocumentWaiting(:final passport, :final item, :final caseTitle) => emit(
          _readOnlyOf(outcome).copyWith(
            phase: DocumentPhase.wait,
            passport: passport,
            item: item,
            caseTitle: caseTitle,
          ),
        ),
        DocumentNeedsFields(
          :final passport,
          :final item,
          :final caseTitle,
          :final fields,
          :final regionSite,
        ) =>
          emit(
            _readOnlyOf(outcome).copyWith(
              phase: DocumentPhase.fill,
              passport: passport,
              item: item,
              caseTitle: caseTitle,
              fields: fields,
              regionSite: () => regionSite,
            ),
          ),
        DocumentRendered(
          :final passport,
          :final item,
          :final caseTitle,
          :final file,
          :final submission,
          :final track,
        ) =>
          emit(
            _readOnlyOf(outcome)
                .copyWith(passport: passport, item: item, caseTitle: caseTitle)
                .withFile(file)
                .withSubmission(submission, due: track?.dueAt),
          ),
      },
      onFailure: (failure) {
        _logger.info(
          'S9: ${state.target.templateId} не открылся — '
          '${failure.runtimeType}',
        );
        switch (failure) {
          // Дела или шаблона нет — повторять нечего.
          case CaseNotFoundFailure() || TemplateNotFoundFailure():
            emit(
              state.copyWith(phase: DocumentPhase.loadError, canRetry: false),
            );
          // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
          case UnauthorizedFailure(statusCode: 401) ||
              RequestCancelledFailure():
            break;
          default:
            emit(
              state.copyWith(phase: DocumentPhase.loadError, canRetry: true),
            );
        }
      },
    );
  }

  void _onFieldChanged(
    DocumentFieldChanged event,
    Emitter<DocumentState> emit,
  ) {
    final phase = state.phase;
    if (phase != DocumentPhase.fill && phase != DocumentPhase.ready) return;

    final field = event.field;
    // Правка после сборки — файл уже не тот: снова дозаполнение (SPEC §4).
    emit(
      state
          .withFile(null)
          .copyWith(
            phase: DocumentPhase.fill,
            texts: {...state.texts, field: event.text},
            problems: {...state.problems}..remove(field),
          ),
    );
  }

  Future<void> _onBuildTapped(
    DocumentBuildTapped event,
    Emitter<DocumentState> emit,
  ) async {
    if (state.phase != DocumentPhase.fill) return;

    final fields = state.fields;
    final texts = state.texts;
    final problems = {
      for (final field in fields)
        field.field: ?DocumentFields.check(field, texts[field.field] ?? ''),
    };
    if (problems.isNotEmpty) {
      emit(state.copyWith(problems: problems));

      return;
    }

    emit(state.copyWith(phase: DocumentPhase.building, problems: const {}));

    final regular = DocumentFields.values(fields, texts, transient: false);
    // Завершённое дело: факты не правятся (Д-111) — PATCH ответил бы `409`.
    // Уходят только реквизиты взыскателя — в рендер.
    final changes = state.isReadOnly
        ? const <String, Object>{}
        : DocumentFields.diff(regular, state.sent);
    if (changes.isNotEmpty) {
      final saved = await _saveFields(
        SaveFieldsParams(caseId: state.target.caseId, values: changes),
      );
      if (isClosed) return;

      final failure = _failureOf(saved);
      if (failure != null) {
        _onBuildFailure(failure, emit);

        return;
      }
      emit(state.copyWith(sent: {...state.sent, ...changes}, changed: true));
    }

    final rendered = await _renderDocument(
      RenderDocumentParams(
        caseId: state.target.caseId,
        templateId: state.target.templateId,
        transientValues: DocumentFields.values(fields, texts, transient: true),
      ),
    );
    if (isClosed) return;

    rendered.fold(
      onSuccess: (document) => switch (document) {
        RenderedDocumentReady(:final documentId, :final file) => emit(
          state
              .copyWith(changed: true)
              .withFile(DocumentFile(documentId: documentId, link: file)),
        ),
        // Шаблону всё ещё чего-то не хватает — его новый список полей.
        RenderedDocumentMissingFields(fields: final missing) => emit(
          state.copyWith(phase: DocumentPhase.fill, fields: missing),
        ),
      },
      onFailure: (failure) => _onBuildFailure(failure, emit),
    );
  }

  void _onBuildFailure(AppFailure failure, Emitter<DocumentState> emit) {
    _logger.info(
      'S9: ${state.target.templateId} не собрался — '
      '${failure.runtimeType}',
    );

    switch (failure) {
      case FieldValidationFailure(:final fields, :final fieldMessages):
        emit(
          state.copyWith(
            phase: DocumentPhase.fill,
            problems: {
              for (final field in {...fields, ...fieldMessages.keys})
                field: FieldRejected(fieldMessages[field]),
            },
          ),
        );
      // Каталог устарел: шаблона ещё нет.
      case TemplateUnavailableFailure():
        emit(state.copyWith(phase: DocumentPhase.wait, fields: const []));
      case CaseNotFoundFailure() || TemplateNotFoundFailure():
        emit(state.copyWith(phase: DocumentPhase.loadError, canRetry: false));
      // Завершили на другом устройстве (Д-112): перечитать — S9 откроется
      // только для чтения. Реквизиты в памяти не теряются: поля те же.
      // `changed` — S8 под S9 перечитается и тоже станет только для чтения.
      case CaseArchivedFailure():
        emit(state.copyWith(phase: DocumentPhase.fill, changed: true));
        addUiCommand(const DocumentCaseArchivedToast());
        add(const DocumentRequested());
      case UnauthorizedFailure(statusCode: 401) || RequestCancelledFailure():
        emit(state.copyWith(phase: DocumentPhase.fill));
      default:
        emit(state.copyWith(phase: DocumentPhase.fill));
        addUiCommand(const DocumentBuildFailedToast());
    }
  }

  Future<void> _onDownloadTapped(
    DocumentDownloadTapped event,
    Emitter<DocumentState> emit,
  ) => _withFile(
    DocumentFileAction.download,
    emit,
    (bytes) async => _failureOf(
      await _saveDocument(
        SaveDocumentParams(
          caseId: state.target.caseId,
          templateId: state.target.templateId,
          file: bytes,
        ),
      ),
    ),
  );

  Future<void> _onShareTapped(
    DocumentShareTapped event,
    Emitter<DocumentState> emit,
  ) => _withFile(
    DocumentFileAction.share,
    emit,
    (bytes) async => _failureOf(
      await _shareDocument(
        ShareDocumentParams(
          caseId: state.target.caseId,
          templateId: state.target.templateId,
          file: bytes,
          origin: event.origin,
        ),
      ),
    ),
  );

  /// Байты — из памяти, иначе один раз по ссылке; затем [action].
  /// Отмена системного диалога — не ошибка, тоста нет.
  Future<void> _withFile(
    DocumentFileAction kind,
    Emitter<DocumentState> emit,
    Future<AppFailure?> Function(DocumentBytes bytes) action,
  ) async {
    final file = state.file;
    if (state.phase != DocumentPhase.ready ||
        file == null ||
        state.fileAction != null) {
      return;
    }

    emit(state.withFileWork(bytes: state.bytes, action: kind));

    var bytes = state.bytes;
    if (bytes == null) {
      final fetched = await _fetchFile(file);
      if (isClosed) return;

      final data = fetched.fold<Uint8List?>(
        onFailure: (failure) {
          _onFileFailure(kind, failure, emit, bytes: null);

          return null;
        },
        onSuccess: (data) => data,
      );
      if (data == null) return;

      bytes = DocumentBytes(bytes: data, fileName: file.link.fileName);
    }

    final failure = await action(bytes);
    if (isClosed) return;

    if (failure == null) {
      emit(state.withFileWork(bytes: bytes, action: null));
    } else {
      _onFileFailure(kind, failure, emit, bytes: bytes);
    }
  }

  void _onFileFailure(
    DocumentFileAction kind,
    AppFailure failure,
    Emitter<DocumentState> emit, {
    required DocumentBytes? bytes,
  }) {
    _logger.info(
      'S9: ${kind.name} ${state.target.templateId} не удался — '
      '${failure.runtimeType}',
    );
    emit(state.withFileWork(bytes: bytes, action: null));
    if (failure case UnauthorizedFailure(statusCode: 401)) return;

    addUiCommand(DocumentFileFailedToast(kind));
  }

  /// Завершённое дело — только чтение (AG-0031, Д-111). Введённое в поля
  /// дела до этого (дело завершили на другом устройстве) стирается: эти
  /// поля больше не правятся, и «Собрать» не должна их учитывать.
  DocumentState _readOnlyOf(DocumentOutcome outcome) {
    if (!outcome.isArchived) return state.copyWith(isReadOnly: false);

    final fields = [
      ...state.fields,
      if (outcome case DocumentNeedsFields(:final fields)) ...fields,
    ];
    final locked = {
      for (final field in fields)
        if (!field.isTransient) field.field,
    };
    final stale = state.texts.keys.where(locked.contains).toSet();
    if (stale.isNotEmpty) addUiCommand(DocumentFieldsResetCommand(stale));

    return state.copyWith(
      isReadOnly: true,
      texts: {
        for (final MapEntry(:key, :value) in state.texts.entries)
          if (!locked.contains(key)) key: value,
      },
    );
  }

  void _onMarkTapped(DocumentMarkTapped event, Emitter<DocumentState> emit) {
    final item = state.item;
    // Отметить можно только собранный документ (AG-0021 SPEC §5).
    if (state.phase != DocumentPhase.ready || item == null) return;

    addUiCommand(DocumentOpenMarkCommand(target: state.target, item: item));
  }

  void _onMarkFinished(
    DocumentMarkFinished event,
    Emitter<DocumentState> emit,
  ) {
    switch (event.outcome) {
      case SubmissionMarked(:final caseEntity):
        // S9 — по правилу из дела, как S8 после перечитывания (D62);
        // срок — трек бэкенда (D63).
        final shown = _markedSubmission(caseEntity);
        emit(
          state
              .copyWith(changed: true)
              .withSubmission(shown, due: caseEntity.trackOf(shown?.id)?.dueAt),
        );
        // Тост — про то, что отметили сейчас: подача дописывается в конец
        // `facts.submissions` (D62), её трек — последний записанный.
        final marked = caseEntity.trackOf(
          caseEntity.facts.submissions.lastOrNull?.id,
        );
        addUiCommand(
          DocumentMarkedToast(
            dueDate: marked?.dueAt,
            isDecision: marked?.deadlineKind == TrackDeadlineKind.calendarDays,
          ),
        );
      case SubmissionMarkCaseGone():
        _logger.info('S9: ${state.target.templateId} — дела нет при отметке');
        emit(state.copyWith(phase: DocumentPhase.loadError, canRetry: false));
      // Завершили на другом устройстве (Д-112): тост показала форма,
      // S9 перечитывается и откроется только для чтения.
      case SubmissionMarkCaseArchived():
        emit(state.copyWith(changed: true));
        add(const DocumentRequested());
      case null:
        break;
    }
  }

  /// Подача по плану из дела после отметки. Без дня плана — последняя
  /// подача документа: она только что записана.
  Submission? _markedSubmission(Case caseEntity) {
    final target = state.target;
    final submissions = caseEntity.facts.submissions;
    final planCreatedAt = target.planCreatedAt;

    return planCreatedAt == null
        ? PlanSubmissions.latest(submissions, target.templateId)
        : PlanSubmissions.latestSince(
            submissions,
            target.templateId,
            planCreatedAt,
          );
  }

  /// Плашка «Мои подачи» на S9-submitted (AG-0023).
  void _onSubmissionsTapped(
    DocumentSubmissionsTapped event,
    Emitter<DocumentState> emit,
  ) {
    final caseTitle = state.caseTitle;
    if (!state.isSubmitted || caseTitle == null) return;

    addUiCommand(DocumentOpenSubmissionsCommand(caseTitle));
  }

  /// С «Мои подачи» вернулись: подачи меняли — S9 перечитать, S8 тоже.
  void _onSubmissionsClosed(
    DocumentSubmissionsClosed event,
    Emitter<DocumentState> emit,
  ) {
    if (!event.changed) return;

    emit(state.copyWith(changed: true));
    add(const DocumentRequested());
  }

  void _onBackTapped(DocumentBackTapped event, Emitter<DocumentState> emit) {
    // Пока собирается, «Назад» заблокирован (SPEC §4).
    if (state.phase == DocumentPhase.building) return;

    addUiCommand(DocumentCloseCommand(changed: state.changed));
  }

  static AppFailure? _failureOf<T>(Result<AppFailure, T> result) =>
      result.fold(onFailure: (failure) => failure, onSuccess: (_) => null);

  @override
  Future<void> close() {
    // Временный файл с реквизитами не переживает экран (D61).
    unawaited(_shareFiles.delete());

    return super.close();
  }
}
