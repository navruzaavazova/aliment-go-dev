import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Поле почты входа, регистрации и восстановления: клавиатура email,
/// автозаполнение `username` (SPEC §3), без автокапитализации и автозамены.
class AuthEmailField extends StatelessWidget {
  const AuthEmailField({
    required this.controller,
    required this.onChanged,
    this.focusNode,
    this.errorText,
    this.readOnly = false,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;

  /// Ошибка под полем; есть — поле в состоянии `error`.
  final String? errorText;

  /// На время запроса правка не проходит, поле не гаснет.
  final bool readOnly;

  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: controller,
    focusNode: focusNode,
    label: context.locale.authEmailLabel,
    state: errorText == null ? FieldState.normal : FieldState.error,
    errorText: errorText,
    keyboardType: TextInputType.emailAddress,
    textInputAction: textInputAction,
    autofillHints: const <String>[AutofillHints.username],
    readOnly: readOnly,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
  );
}
