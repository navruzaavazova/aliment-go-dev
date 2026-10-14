part of 'debtor_bloc.dart';

sealed class DebtorEvent extends BaseEvent {
  const DebtorEvent();
}

/// Ответ на вопрос шага. `null` в ответе — ответ снят повторным нажатием
/// на выбранный чип: модель уточнит вопрос на S7.
sealed class DebtorAnswerEvent extends DebtorEvent {
  const DebtorAnswerEvent();
}

/// «Должник в официальном розыске?»
final class DebtorWantedChangedEvent extends DebtorAnswerEvent {
  const DebtorWantedChangedEvent(this.answer);

  final YesNoUnknown? answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// «Есть ли признаки, что скрывается?»
final class DebtorHidingSignsChangedEvent extends DebtorAnswerEvent {
  const DebtorHidingSignsChangedEvent(this.answer);

  final HidingSigns? answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// «Что из себя представляет должник?»
final class DebtorEmploymentChangedEvent extends DebtorAnswerEvent {
  const DebtorEmploymentChangedEvent(this.answer);

  final Employment? answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// «Есть ли имущество?»
final class DebtorPropertyChangedEvent extends DebtorAnswerEvent {
  const DebtorPropertyChangedEvent(this.answer);

  final HasProperty? answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// «Должник в новом браке?»
final class DebtorMarriageChangedEvent extends DebtorAnswerEvent {
  const DebtorMarriageChangedEvent(this.answer);

  final YesNoUnknown? answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// «Есть ли имущество на супругу?»
final class DebtorSpousePropertyChangedEvent extends DebtorAnswerEvent {
  const DebtorSpousePropertyChangedEvent(this.answer);

  final YesNoUnknown? answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// «Какое?» — отметили или сняли вид имущества супруги.
final class DebtorSpouseKindToggledEvent extends DebtorAnswerEvent {
  const DebtorSpouseKindToggledEvent(this.kind);

  final SpousePropertyKind kind;

  @override
  List<Object?> get props => <Object?>[kind];
}

/// «Управляет ли ТС?»
final class DebtorDrivesCarChangedEvent extends DebtorAnswerEvent {
  const DebtorDrivesCarChangedEvent(this.answer);

  final YesNoUnknown? answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// «Привлекался ли к административной ответственности?» (5.35.1 КоАП)
final class DebtorAdministrativeChangedEvent extends DebtorAnswerEvent {
  const DebtorAdministrativeChangedEvent(this.answer);

  final YesNoUnknown? answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// «Отработал ли обязательные работы?»
final class DebtorWorksServedChangedEvent extends DebtorAnswerEvent {
  const DebtorWorksServedChangedEvent(this.answer);

  final WorksServed? answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// «Привлекался ли к уголовной ответственности?» (157 УК РФ)
final class DebtorCriminalChangedEvent extends DebtorAnswerEvent {
  const DebtorCriminalChangedEvent(this.answer);

  final YesNoUnknown? answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// Отметили или сняли документ на руках.
final class DebtorDocumentToggledEvent extends DebtorAnswerEvent {
  const DebtorDocumentToggledEvent(this.document);

  final DocumentOnHand document;

  @override
  List<Object?> get props => <Object?>[document];
}

/// «Ничего нет» в документах на руках.
final class DebtorNoDocumentsChangedEvent extends DebtorAnswerEvent {
  const DebtorNoDocumentsChangedEvent({required this.isNone});

  final bool isNone;

  @override
  List<Object?> get props => <Object?>[isNone];
}

/// Текст даты постановления по 5.35.1 КоАП.
final class DebtorAdministrativeDateChangedEvent extends DebtorEvent {
  const DebtorAdministrativeDateChangedEvent(this.text);

  final String text;

  @override
  List<Object?> get props => <Object?>[text];
}

/// «Дальше».
final class DebtorSubmittedEvent extends DebtorEvent {
  const DebtorSubmittedEvent();

  @override
  List<Object?> get props => const <Object?>[];
}
