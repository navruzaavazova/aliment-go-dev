import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Поле пароля: точки, без автозамены и подсказок клавиатуры. На регистрации
/// автозаполнение — новый пароль, на входе — сохранённый ([isNew]).
///
/// «Глаза» нет — как в макете (⏳ дизайнер №17).
class AuthPasswordField extends StatelessWidget {
  const AuthPasswordField({
    required this.controller,
    required this.onChanged,
    this.focusNode,
    this.errorText,
    this.isNew = false,
    this.readOnly = false,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;
  final String? errorText;
  final bool isNew;
  final bool readOnly;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: controller,
    focusNode: focusNode,
    label: context.locale.authPasswordLabel,
    state: errorText == null ? FieldState.normal : FieldState.error,
    errorText: errorText,
    obscureText: true,
    keyboardType: TextInputType.visiblePassword,
    textInputAction: TextInputAction.done,
    autofillHints: <String>[
      if (isNew) AutofillHints.newPassword else AutofillHints.password,
    ],
    readOnly: readOnly,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
  );
}
