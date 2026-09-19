import 'package:auth/presentation/shared/auth_notice.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Тост `neutral` по смыслу сообщения (SPEC §3, design.md §4): иконка и текст —
/// здесь, показ — у кита. [serverError] — формулировка «сервер не ответил»
/// для действия, которое не удалось.
void showAuthNotice(
  BuildContext context,
  AuthNotice notice, {
  required String serverError,
}) => switch (notice) {
  AuthNotice.noConnection => Toast(
    icon: AlgIcons.cloudOff,
    text: context.locale.commonNoConnection,
  ).show(context),
  AuthNotice.serverError => Toast(
    icon: AlgIcons.error,
    text: serverError,
  ).show(context),
};

/// Тост с готовым текстом — сбои без сети и сервера (согласие на устройстве).
void showAuthMessage(BuildContext context, String text) =>
    Toast(icon: AlgIcons.error, text: text).show(context);
