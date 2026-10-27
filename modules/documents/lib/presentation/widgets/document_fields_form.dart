import 'package:case_data/case_data.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:documents/domain/entities/field_problem.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Поля дозаполнения S9 (SPEC AG-0021 §5) в порядке шаблона: заголовок —
/// группа шаблона («Паспорт взыскателя»), поля без группы — под
/// «Дозаполните». Вид ввода — по `kind`, незнакомый — текстовое поле;
/// `multiline` — многострочное со счётчиком по `max_length` (D65).
/// Подписи и подсказки — данные шаблона, не словарь.
///
/// Плашка под заголовком группы — по `notice` первого поля группы с ним
/// (D65): `ufssp_instruction` — инструкция клиента (одобрена, D67)
/// и «Открыть сайт», если сайт региона известен ([regionSite]); название
/// и адрес ГУФССП взыскатель вводит сам; `document_only` — «Попадёт только
/// в этот документ»; незнакомое — без плашки.
class DocumentFieldsForm extends StatelessWidget {
  const DocumentFieldsForm({
    required this.fields,
    required this.problems,
    required this.controllerOf,
    required this.onChanged,
    required this.isLocked,
    required this.onOpenRegionSite,
    this.regionSite,
    this.isFieldLocked = _noneLocked,
    super.key,
  });

  final List<MissingField> fields;
  final Map<String, FieldProblem> problems;

  /// Сайт ГУФССП региона дела; `null` — кнопки «Открыть сайт» нет.
  final Uri? regionSite;

  /// «Открыть сайт» в плашке ГУФССП.
  final ValueChanged<Uri> onOpenRegionSite;

  /// Контроллер поля по пути: живёт у экрана, переживает перестройку.
  final TextEditingController Function(String field) controllerOf;
  final void Function(String field, String text) onChanged;

  /// S9-building: поля заблокированы.
  final bool isLocked;

  /// Поле только для чтения: у завершённого дела — всё, кроме реквизитов
  /// взыскателя (AG-0031, Д-111).
  final bool Function(MissingField field) isFieldLocked;

  static bool _noneLocked(MissingField _) => false;

  static const double _noteGap = 6;

  /// Высота пустого многострочного поля — короче, чем у ситуации.
  static const double _multilineMinHeight = 96;

  /// Предел `multiline` без `max_length` от бэкенда — как у текста
  /// ситуации (`SituationLimits`), чтобы счётчик был всегда.
  static const int _defaultMultilineLimit = 1000;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final children = <Widget>[];
    String? group;

    for (final (index, field) in fields.indexed) {
      if (index == 0 || field.group != group) {
        group = field.group;
        children.add(SectionCaps(title: group ?? locale.documentFillCaps));
        final banner = _groupBanner(context, _noticeOf(index));
        if (banner != null) children.add(banner);
      }
      children.add(
        _Field(
          field: field,
          problem: problems[field.field],
          controller: controllerOf(field.field),
          onChanged: (text) => onChanged(field.field, text),
          isLocked: isFieldLocked(field),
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

  /// Плашка группы, начинающейся с поля [start]: первое поле группы
  /// с `notice`.
  MissingFieldNotice? _noticeOf(int start) {
    final group = fields[start].group;
    for (final field in fields.skip(start)) {
      if (field.group != group) break;
      if (field.notice case final notice?) return notice;
    }

    return null;
  }

  Widget? _groupBanner(BuildContext context, MissingFieldNotice? notice) {
    final locale = context.locale;
    final site = regionSite;

    return switch (notice) {
      null || MissingFieldNotice.unknown => null,
      MissingFieldNotice.ufsspInstruction => InfoBanner(
        icon: AlgIcons.info,
        text: locale.documentUfsspBanner,
        actionLabel: site == null ? null : locale.documentUfsspOpenSite,
        onAction: site == null ? null : () => onOpenRegionSite(site),
      ),
      MissingFieldNotice.documentOnly => InfoBanner(
        icon: AlgIcons.lock,
        text: locale.documentOnlyBanner,
        tone: BannerTone.surface,
      ),
    };
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.field,
    required this.problem,
    required this.controller,
    required this.onChanged,
    required this.isLocked,
  });

  final MissingField field;
  final FieldProblem? problem;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  /// Только для чтения — поле дела у завершённого дела (AG-0031): правка
  /// не проходит и поле выглядит выключенным.
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final label = field.isRequired
        ? field.label
        : locale.documentFieldOptional(field.label);
    final errorText = _errorText(context);
    final state = _state(errorText);
    final paragraph = field.isRequired ? null : field.affectsParagraph;

    final maxLength = field.maxLength;

    final input = switch (field.kind) {
      MissingFieldKind.multiline => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          FieldLabel(label),
          AppTextArea(
            controller: controller,
            // Без предела от бэкенда — предел контракта на свободный текст.
            maxLength: maxLength ?? DocumentFieldsForm._defaultMultilineLimit,
            minHeight: DocumentFieldsForm._multilineMinHeight,
            hint: field.hint,
            helperText: errorText,
            state: state,
            readOnly: isLocked,
            onChanged: onChanged,
          ),
        ],
      ),
      MissingFieldKind.date => DateField(
        controller: controller,
        label: label,
        errorText: errorText,
        enabled: !isLocked,
        onChanged: onChanged,
      ),
      MissingFieldKind.number => AppTextField(
        controller: controller,
        label: label,
        hint: field.hint,
        errorText: errorText,
        state: state,
        readOnly: isLocked,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: onChanged,
      ),
      MissingFieldKind.text || MissingFieldKind.unknown => AppTextField(
        controller: controller,
        label: label,
        hint: field.hint,
        errorText: errorText,
        state: state,
        readOnly: isLocked,
        inputFormatters: maxLength == null
            ? null
            : <TextInputFormatter>[CodePointLengthFormatter(maxLength)],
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

  FieldState _state(String? errorText) => isLocked
      ? FieldState.disabled
      : errorText == null
      ? FieldState.normal
      : FieldState.error;

  String? _errorText(BuildContext context) {
    final locale = context.locale;

    return switch (problem) {
      null => null,
      FieldEmpty() => locale.documentFieldEmpty,
      FieldBadFormat() => switch (field.kind) {
        MissingFieldKind.date => locale.documentFieldBadDate,
        MissingFieldKind.number => locale.documentFieldBadNumber,
        MissingFieldKind.text ||
        MissingFieldKind.multiline ||
        MissingFieldKind.unknown => locale.documentFieldRejected,
      },
      FieldRejected(:final message) => message ?? locale.documentFieldRejected,
    };
  }
}
