import 'package:common_base/utils.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_input.dart';
import 'package:intake/presentation/shared/intake_step_form.dart';

/// Поля S4.6, у которых бывает ошибка.
enum DebtorField { administrativeDate }

/// Форма S4.6 — «О должнике» (D64): ответы шага и дата постановления
/// по 5.35.1 КоАП как введена.
///
/// Ответы — сам [DebtorDraft]: чипы и отметки хранить «как введено» незачем,
/// а скрытое ветвлением стирает черновик (D47) — правило одно, форма его
/// не повторяет. Сырым остаётся только текст даты: недописанную дату
/// от пустого поля иначе не отличить.
///
/// Обязательных полей нет; проверяется одна дата — настоящая и не позже
/// сегодняшней, пока её ветка открыта.
class DebtorForm extends Equatable implements IntakeStepForm<DebtorField> {
  const DebtorForm({
    this.answers = const DebtorDraft(),
    this.administrativeDate = '',
  });

  factory DebtorForm.fromDraft(DebtorDraft draft) => DebtorForm(
    answers: draft,
    administrativeDate: switch (draft.administrativeDate) {
      final date? => DateInput.format(date),
      null => '',
    },
  );

  /// Ответы шага. Дата постановления в них не актуальна, пока форма
  /// не собрана в черновик ([toDraft]): её источник — [administrativeDate].
  final DebtorDraft answers;

  /// Дата постановления как введена в поле `дд.мм.гггг`.
  final String administrativeDate;

  /// Новые ответы. Ветка 5.35.1 КоАП скрылась — текст даты стирается вместе
  /// с ней: открывшись снова, поле не покажет стёртое.
  DebtorForm withAnswers(DebtorDraft next) => DebtorForm(
    answers: next,
    administrativeDate: next.showsAdministrativeDetails
        ? administrativeDate
        : '',
  );

  DebtorForm withAdministrativeDate(String text) =>
      DebtorForm(answers: answers, administrativeDate: text);

  @override
  Map<DebtorField, IntakeError> validate({required DateTime today}) {
    if (!answers.showsAdministrativeDetails) return const {};

    final error = IntakeInput.dateError(administrativeDate, today: today);

    return {DebtorField.administrativeDate: ?error};
  }

  /// Черновик шага: ответы и разобранная дата.
  DebtorDraft toDraft() =>
      answers.withAdministrativeDate(IntakeInput.date(administrativeDate));

  @override
  IntakeDraft applyTo(IntakeDraft draft) => draft.copyWith(debtor: toDraft());

  @override
  List<Object?> get props => [answers, administrativeDate];
}
