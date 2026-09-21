import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/utils.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/legal_share.dart';
import 'package:intake/presentation/children/children_field.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_input.dart';
import 'package:intake/presentation/shared/intake_step_form.dart';

/// Возраст ребёнка для строки под карточкой.
typedef ChildAgeInfo = ({int years, bool isMinor});

/// Форма S4.2 — дети (SPEC §3).
///
/// Порядок карточек — порядок ввода: он же порядок в шапке документа.
/// У карточки стабильный локальный [ChildEntry.id] — к нему привязаны поля,
/// контроллеры и ошибки. Минимум один ребёнок, у каждого ФИО и дата рождения.
///
/// Возраст и доля по закону считаются на [filledOn] — дату заполнения
/// (SPEC §3). Доля — подсказка экрана, в факты не пишется.
class ChildrenForm extends Equatable implements IntakeStepForm<ChildrenField> {
  const ChildrenForm({
    required this.filledOn,
    this.children = const [],
    this.nextId = 0,
  });

  /// Первый вход с пустым списком — одна пустая карточка «Ребёнок 1», как
  /// в макете.
  factory ChildrenForm.fromDraft(
    List<ChildDraft> drafts, {
    required DateTime filledOn,
  }) {
    final entries = <ChildEntry>[
      for (final (index, draft) in drafts.indexed)
        ChildEntry(
          id: index,
          fullName: draft.fullName ?? '',
          birthDate: switch (draft.birthDate) {
            final date? => DateInput.format(date),
            null => '',
          },
        ),
    ];
    final children = entries.isEmpty
        ? const <ChildEntry>[ChildEntry(id: 0)]
        : entries;

    return ChildrenForm(
      filledOn: filledOn,
      children: children,
      nextId: children.length,
    );
  }

  final DateTime filledOn;
  final List<ChildEntry> children;

  /// Id следующей карточки: id не переиспользуются, даже после удаления.
  final int nextId;

  /// «Добавить ребёнка» — пустая карточка в конец списка.
  ChildrenForm added() => copyWith(
    children: [
      ...children,
      ChildEntry(id: nextId),
    ],
    nextId: nextId + 1,
  );

  /// Удаление без подтверждения: карточку можно добавить снова.
  // TODO(AG-0010): подтверждение удаления (SPEC §7.3) — когда появится
  // макет вопроса по ходу экрана (docs/followups.md).
  ChildrenForm removed(int id) =>
      copyWith(children: [...children.where((child) => child.id != id)]);

  ChildrenForm withFullName(int id, String text) =>
      _edit(id, (child) => child.copyWith(fullName: text));

  ChildrenForm withBirthDate(int id, String text) =>
      _edit(id, (child) => child.copyWith(birthDate: text));

  /// Текст поля — для контроллеров вида. Карточки нет — пусто.
  String textOf(ChildrenField field) {
    String of(int id, String Function(ChildEntry child) text) {
      for (final child in children) {
        if (child.id == id) return text(child);
      }

      return '';
    }

    return switch (field) {
      ChildNameField(:final childId) => of(childId, (child) => child.fullName),
      ChildBirthDateField(:final childId) => of(
        childId,
        (child) => child.birthDate,
      ),
      ChildrenListField() => '',
    };
  }

  /// Возраст на дату заполнения; `null` — дата не дописана, её нет или она
  /// позже дня заполнения.
  ChildAgeInfo? ageOf(ChildEntry entry) {
    final date = IntakeInput.date(entry.birthDate);
    if (date == null || date.isAfter(filledOn)) return null;

    // ФИО возрасту не нужно — `Child` здесь только ради `ChildAge`.
    final child = Child(fullName: entry.fullName, birthDate: date);

    return (years: child.ageOn(filledOn), isMinor: child.isMinorOn(filledOn));
  }

  /// Доля по закону от числа несовершеннолетних: `null`, если их нет.
  /// Недозаполненные карточки не считаются.
  String? get legalShare => legalShareForChildren(toDraft(), on: filledOn);

  @override
  Map<ChildrenField, IntakeError> validate({required DateTime today}) {
    if (children.isEmpty) {
      return {const ChildrenListField(): IntakeError.noChildren};
    }

    return {
      for (final child in children) ...{
        if (IntakeInput.isBlank(child.fullName))
          ChildNameField(child.id): IntakeError.fullNameMissing,
        ChildBirthDateField(child.id): ?IntakeInput.dateError(
          child.birthDate,
          today: today,
          whenEmpty: IntakeError.childBirthDateMissing,
          whenInFuture: IntakeError.childBirthDateInFuture,
        ),
      },
    };
  }

  List<ChildDraft> toDraft() => [
    for (final child in children)
      ChildDraft(
        fullName: IntakeInput.text(child.fullName),
        birthDate: IntakeInput.date(child.birthDate),
      ),
  ];

  @override
  IntakeDraft applyTo(IntakeDraft draft) => draft.copyWith(children: toDraft());

  ChildrenForm _edit(int id, ChildEntry Function(ChildEntry child) edit) =>
      copyWith(
        children: [
          for (final child in children)
            if (child.id == id) edit(child) else child,
        ],
      );

  ChildrenForm copyWith({List<ChildEntry>? children, int? nextId}) =>
      ChildrenForm(
        filledOn: filledOn,
        children: children ?? this.children,
        nextId: nextId ?? this.nextId,
      );

  @override
  List<Object?> get props => [filledOn, children, nextId];
}

/// Карточка ребёнка как введена: дата — строкой `дд.мм.гггг`.
class ChildEntry extends Equatable {
  const ChildEntry({required this.id, this.fullName = '', this.birthDate = ''});

  final int id;
  final String fullName;
  final String birthDate;

  ChildEntry copyWith({String? fullName, String? birthDate}) => ChildEntry(
    id: id,
    fullName: fullName ?? this.fullName,
    birthDate: birthDate ?? this.birthDate,
  );

  @override
  List<Object?> get props => [id, fullName, birthDate];
}
