import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/presentation/enforcement/bloc/enforcement_bloc.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/shared/intake_error_text.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';

/// Поля S4.4 для секций шага: ключи прокрутки, контроллеры, ошибки
/// и отправка событий блоку. Контроллерами владеет вид — секции их только
/// берут: иначе секция, исчезнув при смене ответа, унесла бы ввод.
class EnforcementFields {
  const EnforcementFields({
    required this.keys,
    required this.state,
    required this._controllerOf,
    required this._clear,
    required this._add,
  });

  final IntakeFieldKeys keys;
  final EnforcementState state;
  final TextEditingController Function(EnforcementField field) _controllerOf;
  final void Function(EnforcementField field) _clear;
  final void Function(EnforcementEvent event) _add;

  EnforcementForm get form => state.form;

  GlobalKey keyOf(EnforcementField field) => keys.of(field);

  TextEditingController controllerOf(EnforcementField field) =>
      _controllerOf(field);

  /// Стереть текст поля вместе с формой: поле, появившись снова, иначе
  /// показало бы стёртое.
  void clear(EnforcementField field) => _clear(field);

  void add(EnforcementEvent event) => _add(event);

  void onChanged(EnforcementField field, String text) =>
      add(EnforcementTextChangedEvent(field, text));

  String? errorTextOf(EnforcementField field, AppLocalizations locale) =>
      state.errorOf(field)?.textOf(locale);
}
