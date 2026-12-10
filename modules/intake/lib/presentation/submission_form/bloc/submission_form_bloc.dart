import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/domain/submission_rules.dart';
import 'package:intake/domain/usecases/add_submission_use_case.dart';
import 'package:intake/domain/usecases/delete_submission_use_case.dart';
import 'package:intake/domain/usecases/update_submission_use_case.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/submission_form/submission_due_caption.dart';
import 'package:intake/presentation/submission_form/submission_form.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:reference/reference.dart';

part 'submission_form_command.dart';
part 'submission_form_event.dart';
part 'submission_form_state.dart';

/// Форма подачи S4.5b.
///
/// Проверка — по «Сохранить подачу», как в анкете (SPEC AG-0019 §5): ошибки
/// у полей, прокрутка к первой, правка поля снимает его ошибку; кнопка
/// активна всегда. Дальше — по источнику ([SubmissionFormSource]):
/// - из анкеты форма ничего не пишет: итог [SubmissionFormResult] командой,
///   его записывает S4.5;
/// - из плана и «Мои подачи» форма пишет в дело сама: новая —
///   [AddSubmissionUseCase] (D62), правка — [UpdateSubmissionUseCase],
///   удаление — [DeleteSubmissionUseCase] (D63). Пока пишется, кнопка
///   в загрузке, поля и «назад» не действуют. `422` — ошибки у полей или
///   тост, `404` — [SubmissionCaseGone] у новой, [SubmissionGone] у правки
///   и удаления, сеть и `5xx` — тост с «Повторить», введённое на месте.
///
/// Подпись срока ([SubmissionDueCaption]): из плана — по сроку шага от
/// вручения ([DeadlineResolver.dueAfterDelivery]); в правке из «Мои
/// подачи» — из трека бэкенда, пока поля, от которых он зависит, не
/// меняли; в остальных источниках подписи нет.
class SubmissionFormBloc
    extends BaseBloc<SubmissionFormEvent, SubmissionFormState>
    with UiCommands<SubmissionFormCommand> {
  SubmissionFormBloc({
    required SubmissionFormArgs args,
    required this._clock,
    required this._resolver,
    required this._addSubmission,
    required this._updateSubmission,
    required this._deleteSubmission,
  }) : super(_initialState(args, today: _clock.today(), resolver: _resolver)) {
    _initialForm = state.form;
    on<SubmissionFormSaveTappedEvent>(_onSave, transformer: droppable());
    on<SubmissionFormDeleteConfirmedEvent>(
      _onDeleteConfirmed,
      transformer: droppable(),
    );
    on<SubmissionFormEvent>(_onEvent);
  }

  static SubmissionFormState _initialState(
    SubmissionFormArgs args, {
    required DateTime today,
    required DeadlineResolver resolver,
  }) {
    final form = SubmissionForm.fromArgs(args, today: today);

    return SubmissionFormState(
      form: form,
      source: args.source,
      dueCaption: _captionFor(
        args.source,
        form,
        initial: form,
        resolver: resolver,
      ),
    );
  }

  final Clock _clock;
  final DeadlineResolver _resolver;
  final AddSubmissionUseCase _addSubmission;
  final UpdateSubmissionUseCase _updateSubmission;
  final DeleteSubmissionUseCase _deleteSubmission;

  /// Форма при открытии — подпись срока из трека живёт, пока поля срока
  /// такие же.
  late final SubmissionForm _initialForm;

  void _onEvent(SubmissionFormEvent event, Emitter<SubmissionFormState> emit) {
    // Пока подача пишется, форма не меняется и не закрывается.
    if (state.isSaving) return;

    final form = state.form;

    switch (event) {
      case SubmissionFormChannelChangedEvent(:final channel):
        final next = form.withChannel(channel);
        // Лично нет даты вручения и идентификатора — и их ошибок тоже.
        final errors = state.without(SubmissionField.deliveredAt)
          ..remove(SubmissionField.trackingNumber);
        emit(
          state.copyWith(
            form: next,
            errors: next.isPost ? state.errors : errors,
            dueCaption: () => _captionOf(next),
          ),
        );
      case SubmissionFormTextChangedEvent(:final field, :final text):
        final next = form.withText(field, text);
        emit(
          state.copyWith(
            form: next,
            errors: state.without(field),
            dueCaption: () => _captionOf(next),
          ),
        );
      case SubmissionFormDocKindSelectedEvent(:final kind):
        emit(
          state.copyWith(
            form: form.withDocKind(kind),
            errors: state.without(SubmissionField.responseDocKind),
          ),
        );
      case SubmissionFormEssenceSelectedEvent(:final essence):
        emit(
          state.copyWith(
            form: form.withEssence(essence),
            errors: state.without(SubmissionField.responseEssence),
          ),
        );
      case SubmissionFormAnswerSelectedEvent(:final answer):
        final next = form.withAnswer(answer);
        // Ошибки скрытых ответом полей уходят вместе с полями.
        final errors = state.without(SubmissionField.response);
        if (!next.showsResponseAt) errors.remove(SubmissionField.responseAt);
        if (!next.showsResponseNumber) {
          errors.remove(SubmissionField.responseNumber);
        }
        if (!next.showsDocKind) errors.remove(SubmissionField.responseDocKind);
        if (!next.showsEssenceList) {
          errors.remove(SubmissionField.responseEssence);
        }
        if (!next.showsResponseEssenceText) {
          errors.remove(SubmissionField.responseEssenceText);
        }
        emit(
          state.copyWith(
            form: next,
            errors: errors,
            dueCaption: () => _captionOf(next),
          ),
        );
      case SubmissionFormDocumentChangedEvent(:final item):
        emit(
          state.copyWith(
            form: form.withDocument(item),
            errors: state.without(SubmissionField.response),
          ),
        );
      case SubmissionFormSaveTappedEvent() ||
          SubmissionFormDeleteConfirmedEvent():
        // Разбирают свои обработчики.
        break;
      case SubmissionFormBackTappedEvent():
        addUiCommand(const SubmissionFormCloseCommand());
      case SubmissionFormDeleteTappedEvent():
        addUiCommand(const SubmissionFormConfirmDeleteCommand());
    }
  }

  Future<void> _onSave(
    SubmissionFormSaveTappedEvent event,
    Emitter<SubmissionFormState> emit,
  ) async {
    if (state.isSaving) return;

    final errors = state.form.validate(today: _clock.today());
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors));
      addUiCommand(SubmissionFormScrollToFieldCommand(errors.keys.first));

      return;
    }

    final submission = state.form.toSubmission();
    final FutureOr<Result<AppFailure, Case>> request;
    switch (state.source) {
      case IntakeCreateSource() || IntakeEditSource():
        addUiCommand(SubmissionFormFinishCommand(SubmissionSaved(submission)));

        return;
      case PlanMarkSource(plan: SubmissionPlanContext(:final caseId)) ||
          CaseCreateSource(:final caseId):
        request = _addSubmission(
          AddSubmissionParams(caseId: caseId, submission: submission),
        );
      case CaseEditSource(:final caseId, submission: Submission(:final id)):
        if (id == null) {
          // Без `id` подачу не поправить: экран открывает правку только
          // у подачи с `id` — сюда не попасть.
          addUiCommand(const SubmissionFormFinishCommand(SubmissionGone()));

          return;
        }
        request = _updateSubmission(
          UpdateSubmissionParams(
            caseId: caseId,
            submissionId: id,
            submission: submission,
          ),
        );
    }

    emit(state.copyWith(isSaving: true));
    final result = await request;
    if (isClosed) return;

    result.fold(
      onSuccess: (caseEntity) {
        emit(state.copyWith(isSaving: false));
        addUiCommand(
          SubmissionFormFinishCommand(
            state.source is CaseEditSource
                ? SubmissionUpdated(caseEntity)
                : SubmissionAdded(caseEntity, submission: submission),
          ),
        );
      },
      onFailure: (failure) => _onSaveFailure(failure, emit),
    );
  }

  Future<void> _onDeleteConfirmed(
    SubmissionFormDeleteConfirmedEvent event,
    Emitter<SubmissionFormState> emit,
  ) async {
    if (state.isSaving) return;

    final source = state.source;
    if (source is! CaseEditSource) {
      // Из анкеты удаляет S4.5 в черновике.
      addUiCommand(const SubmissionFormFinishCommand(SubmissionDeleted()));

      return;
    }

    final id = source.submission.id;
    if (id == null) {
      addUiCommand(const SubmissionFormFinishCommand(SubmissionGone()));

      return;
    }

    emit(state.copyWith(isSaving: true));
    final result = await _deleteSubmission(
      DeleteSubmissionParams(caseId: source.caseId, submissionId: id),
    );
    if (isClosed) return;

    emit(state.copyWith(isSaving: false));
    result.fold(
      onSuccess: (caseEntity) => addUiCommand(
        SubmissionFormFinishCommand(SubmissionRemoved(caseEntity)),
      ),
      onFailure: (failure) => switch (failure) {
        SubmissionGoneFailure() => addUiCommand(
          const SubmissionFormFinishCommand(SubmissionGone()),
        ),
        CaseArchivedFailure() => addUiCommand(
          const SubmissionFormFinishCommand(SubmissionCaseArchived()),
        ),
        // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
        UnauthorizedFailure(statusCode: 401) ||
        RequestCancelledFailure() => null,
        _ => addUiCommand(const SubmissionFormDeleteFailedToast()),
      },
    );
  }

  void _onSaveFailure(AppFailure failure, Emitter<SubmissionFormState> emit) {
    emit(state.copyWith(isSaving: false));

    switch (failure) {
      case FieldValidationFailure(:final fields, :final fieldMessages):
        final rejected = _rejectedFields({...fields, ...fieldMessages.keys});
        if (rejected.isEmpty) {
          addUiCommand(const SubmissionFormSaveFailedToast(canRetry: false));

          return;
        }

        emit(
          state.copyWith(
            errors: {
              ...state.errors,
              for (final field in rejected.keys) field: IntakeError.rejected,
            },
            rejectedTexts: {
              for (final MapEntry(key: field, value: path) in rejected.entries)
                field: ?fieldMessages[path],
            },
          ),
        );
        // Прокрутка — к первому полю в порядке экрана.
        final first = [
          for (final field in SubmissionField.values)
            if (rejected.containsKey(field)) field,
        ].first;
        addUiCommand(SubmissionFormScrollToFieldCommand(first));
      case CaseNotFoundFailure():
        addUiCommand(const SubmissionFormFinishCommand(SubmissionCaseGone()));
      case SubmissionGoneFailure():
        addUiCommand(const SubmissionFormFinishCommand(SubmissionGone()));
      // Завершили на другом устройстве (Д-112): тост и закрыть форму.
      case CaseArchivedFailure():
        addUiCommand(
          const SubmissionFormFinishCommand(SubmissionCaseArchived()),
        );
      // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
      case UnauthorizedFailure(statusCode: 401) || RequestCancelledFailure():
        break;
      default:
        addUiCommand(const SubmissionFormSaveFailedToast(canRetry: true));
    }
  }

  /// Пути `422` → поля формы. Лично `delivered_at` = `submitted_at`:
  /// ошибка вручения встаёт у даты подачи. Прочие пути (`template_id`)
  /// формой не исправить.
  Map<SubmissionField, String> _rejectedFields(Set<String> paths) {
    final isPost = state.form.isPost;
    final fields = <SubmissionField, String>{};
    for (final path in paths) {
      final field = switch (path) {
        'submitted_at' => SubmissionField.submittedAt,
        'delivered_at' when isPost => SubmissionField.deliveredAt,
        'delivered_at' => SubmissionField.submittedAt,
        'tracking_number' => SubmissionField.trackingNumber,
        'response' || 'refusal_kind' => SubmissionField.response,
        'response_at' => SubmissionField.responseAt,
        'response_doc_kind' => SubmissionField.responseDocKind,
        'response_number' => SubmissionField.responseNumber,
        'response_essence' => SubmissionField.responseEssence,
        'response_essence_text' => SubmissionField.responseEssenceText,
        _ => null,
      };
      if (field != null) fields.putIfAbsent(field, () => path);
    }

    return fields;
  }

  SubmissionDueCaption? _captionOf(SubmissionForm form) => _captionFor(
    state.source,
    form,
    initial: _initialForm,
    resolver: _resolver,
  );

  static SubmissionDueCaption? _captionFor(
    SubmissionFormSource source,
    SubmissionForm form, {
    required SubmissionForm initial,
    required DeadlineResolver resolver,
  }) => switch (source) {
    PlanMarkSource(:final plan) => _planCaption(plan.deadline, form, resolver),
    CaseEditSource(:final track) => _trackCaption(track, form, initial),
    IntakeCreateSource() || IntakeEditSource() || CaseCreateSource() => null,
  };

  /// Из плана — срок шага от даты вручения (D62, D63).
  static SubmissionDueCaption? _planCaption(
    Deadline? deadline,
    SubmissionForm form,
    DeadlineResolver resolver,
  ) {
    final deliveredOn = form.deliveredOn;
    if (deadline == null || deliveredOn == null) return null;

    final kind = switch (deadline.kind) {
      DeadlineKind.workingDays => SubmissionDueCaptionKind.response,
      DeadlineKind.calendarDays => SubmissionDueCaptionKind.decision,
      DeadlineKind.months || DeadlineKind.unknown => null,
    };
    final date = resolver.dueAfterDelivery(deadline, deliveredOn);
    if (kind == null || date == null) return null;

    return SubmissionDueCaption(date: date, days: deadline.value, kind: kind);
  }

  /// В правке — срок из трека, пока он идёт и поля, от которых он
  /// считается, не меняли: от вручения — канал и даты, от ответа — ответ
  /// и его дата (D63).
  static SubmissionDueCaption? _trackCaption(
    SubmissionTrack? track,
    SubmissionForm form,
    SubmissionForm initial,
  ) {
    final date = track?.dueAt;
    final days = track?.deadlineTotal;
    if (track == null || date == null || days == null) return null;

    final kind = switch ((
      track.state,
      track.deadlineFrom,
      track.deadlineKind,
    )) {
      (
        SubmissionTrackState.waiting || SubmissionTrackState.check,
        TrackDeadlineFrom.delivery,
        TrackDeadlineKind.workingDays,
      )
          when form.sameDeliveryAs(initial) =>
        SubmissionDueCaptionKind.response,
      (
        SubmissionTrackState.waiting || SubmissionTrackState.check,
        TrackDeadlineFrom.delivery,
        TrackDeadlineKind.calendarDays,
      )
          when form.sameDeliveryAs(initial) =>
        SubmissionDueCaptionKind.decision,
      (
        SubmissionTrackState.appeal,
        TrackDeadlineFrom.refusal,
        TrackDeadlineKind.workingDays,
      )
          when form.sameResponseAs(initial) =>
        SubmissionDueCaptionKind.appeal,
      (
        SubmissionTrackState.appeal,
        TrackDeadlineFrom.decision,
        TrackDeadlineKind.calendarDays,
      )
          when form.sameResponseAs(initial) =>
        SubmissionDueCaptionKind.courtAppeal,
      _ => null,
    };
    if (kind == null) return null;

    return SubmissionDueCaption(date: date, days: days, kind: kind);
  }
}
