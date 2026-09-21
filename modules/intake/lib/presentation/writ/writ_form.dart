import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/utils.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/writ_draft.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_input.dart';
import 'package:intake/presentation/shared/intake_step_form.dart';

/// Поля S4.3 в порядке экрана.
enum WritField {
  issuedBy,
  issuedAt,
  number,

  /// Вид назначения — три строки «АЛИМЕНТЫ НАЗНАЧЕНЫ».
  alimonyKind,

  /// Чипы долей.
  share,
  fixedAmount,
  fixedSince,
}

/// Форма S4.3 — исполнительный документ и назначенный размер (SPEC §3).
///
/// Вид документа всегда выбран: `SegmentedTabs` стоит на первом значении,
/// и оно пишется в форму, а не только подсвечивается. Вид назначения
/// по умолчанию не выбран — его выбирает человек.
///
/// Состав полей зависит от вида назначения: доли — при «в долях»
/// и «смешанно», сумма — при «твёрдой» и «смешанно», дата начала
/// взыскания — только при «твёрдой». Смена вида стирает ввод скрытых полей,
/// а черновик собирается через `WritDraft.withKind` (D47).
class WritForm extends Equatable implements IntakeStepForm<WritField> {
  const WritForm({
    this.type = WritForm.defaultType,
    this.issuedBy = '',
    this.issuedAt = '',
    this.number = '',
    this.alimonyKind,
    this.share,
    this.fixedAmount = '',
    this.fixedSince = '',
  });

  factory WritForm.fromDraft(WritDraft draft) => WritForm(
    type: switch (draft.type) {
      WritType.courtOrder => WritType.courtOrder,
      WritType.courtDecision || WritType.unknown || null => defaultType,
    },
    issuedBy: draft.issuedBy ?? '',
    issuedAt: _dateText(draft.issuedAt),
    number: draft.number ?? '',
    alimonyKind: switch (draft.alimonyKind) {
      AlimonyKind.unknown || null => null,
      final kind => kind,
    },
    share: draft.share,
    fixedAmount: switch (draft.fixedAmount) {
      final amount? => AmountInput.format(amount),
      null => '',
    },
    fixedSince: _dateText(draft.fixedSince),
  );

  /// Вкладки «Исполнительный лист · Судебный приказ» по порядку.
  // TODO(AG-0010): ⏳ Q28 — «Исполнительный лист» сопоставлен с решением
  // суда (`court_decision`), «Судебный приказ» — с приказом; после ответа
  // клиента правится только это сопоставление.
  static const List<WritType> types = <WritType>[
    WritType.courtDecision,
    WritType.courtOrder,
  ];

  /// Первая вкладка — «Исполнительный лист».
  static const WritType defaultType = WritType.courtDecision;

  /// Доли на чипах — быстрый выбор. Своей доли в макете нет.
  // TODO(AG-0010): своя доля, если суд назначил иную (docs/followups.md).
  static const List<String> shares = <String>['1/6', '1/4', '1/3', '1/2'];

  final WritType type;
  final String issuedBy;

  /// Как введено в поле `дд.мм.гггг`.
  final String issuedAt;

  /// Номер формат не проверяет: у приказов и листов он разный (SPEC §3).
  final String number;

  /// `null` — вид назначения ещё не выбран.
  final AlimonyKind? alimonyKind;

  final String? share;

  /// Как введено: «15 000» или вставленное «15 000,50».
  final String fixedAmount;
  final String fixedSince;

  bool get showsShare =>
      alimonyKind == AlimonyKind.share || alimonyKind == AlimonyKind.mixed;

  bool get showsAmount =>
      alimonyKind == AlimonyKind.fixed || alimonyKind == AlimonyKind.mixed;

  /// Дата начала взыскания — только у твёрдой суммы. При «смешанно» SPEC её
  /// не спрашивает (⏳ Q29).
  bool get showsFixedSince => alimonyKind == AlimonyKind.fixed;

  /// Текст поля — для контроллеров вида.
  String textOf(WritField field) => switch (field) {
    WritField.issuedBy => issuedBy,
    WritField.issuedAt => issuedAt,
    WritField.number => number,
    WritField.fixedAmount => fixedAmount,
    WritField.fixedSince => fixedSince,
    WritField.alimonyKind || WritField.share => '',
  };

  WritForm withType(WritType value) => copyWith(type: value);

  WritForm withText(WritField field, String value) => switch (field) {
    WritField.issuedBy => copyWith(issuedBy: value),
    WritField.issuedAt => copyWith(issuedAt: value),
    WritField.number => copyWith(number: value),
    WritField.fixedAmount => copyWith(fixedAmount: value),
    WritField.fixedSince => copyWith(fixedSince: value),
    WritField.alimonyKind || WritField.share => this,
  };

  /// Выбор вида назначения: ввод полей, которых при нём нет, стирается.
  WritForm withKind(AlimonyKind kind) {
    final next = copyWith(alimonyKind: kind);

    return WritForm(
      type: type,
      issuedBy: issuedBy,
      issuedAt: issuedAt,
      number: number,
      alimonyKind: kind,
      share: next.showsShare ? share : null,
      fixedAmount: next.showsAmount ? fixedAmount : '',
      fixedSince: next.showsFixedSince ? fixedSince : '',
    );
  }

  WritForm withShare(String value) => copyWith(share: value);

  @override
  Map<WritField, IntakeError> validate({required DateTime today}) {
    final amountError = showsAmount
        ? IntakeInput.amountError(
            fixedAmount,
            whenEmpty: IntakeError.sizeMissing,
          )
        : null;
    final sinceError = showsFixedSince
        ? IntakeInput.dateError(fixedSince, today: today)
        : null;

    return {
      if (IntakeInput.isBlank(issuedBy))
        WritField.issuedBy: IntakeError.neededForHeader,
      WritField.issuedAt: ?IntakeInput.dateError(
        issuedAt,
        today: today,
        whenEmpty: IntakeError.dateNeededForHeader,
      ),
      if (alimonyKind == null) WritField.alimonyKind: IntakeError.sizeMissing,
      if (showsShare && share == null) WritField.share: IntakeError.sizeMissing,
      WritField.fixedAmount: ?amountError,
      WritField.fixedSince: ?sinceError,
    };
  }

  /// Черновик шага. Вид назначения ставится через `WritDraft.withKind`:
  /// скрытые поля уходят `null`, `mixed_variant` не заполняется (⏳ Q29).
  WritDraft toDraft() {
    final draft = WritDraft(
      type: type,
      issuedBy: IntakeInput.text(issuedBy),
      issuedAt: IntakeInput.date(issuedAt),
      number: IntakeInput.text(number),
      share: share,
      fixedAmount: IntakeInput.amount(fixedAmount),
      fixedSince: IntakeInput.date(fixedSince),
    );
    final kind = alimonyKind;

    return kind == null ? draft : draft.withKind(kind);
  }

  @override
  IntakeDraft applyTo(IntakeDraft draft) => draft.copyWith(writ: toDraft());

  static String _dateText(DateTime? date) =>
      date == null ? '' : DateInput.format(date);

  WritForm copyWith({
    WritType? type,
    String? issuedBy,
    String? issuedAt,
    String? number,
    AlimonyKind? alimonyKind,
    String? share,
    String? fixedAmount,
    String? fixedSince,
  }) => WritForm(
    type: type ?? this.type,
    issuedBy: issuedBy ?? this.issuedBy,
    issuedAt: issuedAt ?? this.issuedAt,
    number: number ?? this.number,
    alimonyKind: alimonyKind ?? this.alimonyKind,
    share: share ?? this.share,
    fixedAmount: fixedAmount ?? this.fixedAmount,
    fixedSince: fixedSince ?? this.fixedSince,
  );

  @override
  List<Object?> get props => [
    type,
    issuedBy,
    issuedAt,
    number,
    alimonyKind,
    share,
    fixedAmount,
    fixedSince,
  ];
}
