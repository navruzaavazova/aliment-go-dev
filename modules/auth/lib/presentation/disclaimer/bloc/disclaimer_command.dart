part of 'disclaimer_bloc.dart';

sealed class DisclaimerCommand extends UiCommand {
  const DisclaimerCommand();
}

/// «Принять и продолжить»: согласие записано. Первое — в анкету, иначе
/// старт решается заново (D51).
final class DisclaimerDoneCommand extends DisclaimerCommand {
  const DisclaimerDoneCommand({required this.isFirstConsent});

  final bool isFirstConsent;
}

/// «У меня уже есть аккаунт»: согласие записано — на вход (D51).
final class DisclaimerLoginCommand extends DisclaimerCommand {
  const DisclaimerLoginCommand();
}

/// Согласие не записалось на устройстве.
final class DisclaimerNotSavedCommand extends DisclaimerCommand {
  const DisclaimerNotSavedCommand();
}
