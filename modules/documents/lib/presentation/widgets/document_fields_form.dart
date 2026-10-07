import 'package:case_data/case_data.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:documents/domain/entities/field_problem.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Поля дозаполнения S9 (SPEC AG-0021 §5) в порядке шаблона: заголовок —
/// группа шаблона («Паспорт взыскателя»), поля без группы — под
/// «Дозаполните». Вид ввода — по `kind`, незнакомый — текстовое поле.
/// Подписи и подсказки — данные шаблона, не словарь.
class DocumentFieldsForm extends StatelessWidget {
  const DocumentFieldsForm({
    required this.fields,
    required this.problems,
    required this.controllerOf,
    required this.onChanged,
    required this.isLocked,
    super.key,
  });

  final List<MissingField> fields;
  final Map<String, FieldProblem> problems;

  /// Контроллер поля по пути: живёт у экрана, переживает перестройку.
  final TextEditingController Function(String field) controllerOf;
  final void Function(String field, String text) onChanged;

  /// S9-building: поля заблокированы.
  final bool isLocked;

  static const double _noteGap = 6;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final children = <Widget>[];
    String? group;

    for (final (index, field) in fields.indexed) {
      if (index == 0 || field.group != group) {
        group = field.group;
        children.add(SectionCaps(title: group ?? locale.documentFillCaps));
      }
      children.add(
        _Field(
          field: field,
          problem: problems[field.field],
          controller: controllerOf(field.field),
          onChanged: (text) => onChanged(field.field, text),
        ),
      );
    }

    return AbsorbPointer(
      absorbing: isLocked,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children.divider(const SizedBox(height: AlgLayout.screenGap)),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.field,
    required this.problem,
    required this.controller,
    required this.onChanged,
  });

  final MissingField field;
  final FieldProblem? problem;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final label = field.isRequired
        ? field.label
        : locale.documentFieldOptional(field.label);
    final errorText = _errorText(context);
    final paragraph = field.isRequired ? null : field.affectsParagraph;

    final input = switch (field.kind) {
      MissingFieldKind.date => DateField(
        controller: controller,
        label: label,
        errorText: errorText,
        onChanged: onChanged,
      ),
      MissingFieldKind.number => AppTextField(
        controller: controller,
        label: label,
        hint: field.hint,
        errorText: errorText,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: onChanged,
      ),
      MissingFieldKind.text || MissingFieldKind.unknown => AppTextField(
        controller: controller,
        label: label,
        hint: field.hint,
        errorText: errorText,
        onChanged: onChanged,
      ),
    };
    if (paragraph == null) return input;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        input,
        const SizedBox(height: DocumentFieldsForm._noteGap),
        Text(
          locale.documentFieldParagraph(paragraph),
          style: AlgTypography.caption.copyWith(
            color: context.alg.onSurfaceMuted,
          ),
        ),
      ],
    );
  }

  String? _errorText(BuildContext context) {
    final locale = context.locale;

    return switch (problem) {
      null => null,
      FieldEmpty() => locale.documentFieldEmpty,
      FieldBadFormat() => switch (field.kind) {
        MissingFieldKind.date => locale.documentFieldBadDate,
        MissingFieldKind.number => locale.documentFieldBadNumber,
        MissingFieldKind.text ||
        MissingFieldKind.unknown => locale.documentFieldRejected,
      },
      FieldRejected(:final message) => message ?? locale.documentFieldRejected,
    };
  }
}
