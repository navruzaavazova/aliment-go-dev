part of 'disclaimer_bloc.dart';

sealed class DisclaimerCommand extends UiCommand {
  const DisclaimerCommand();
}

/// Согласие записано — дальше старт решается заново.
final class DisclaimerDoneCommand extends DisclaimerCommand {
  const DisclaimerDoneCommand();
}

/// Согласие не записалось на устройстве.
final class DisclaimerNotSavedCommand extends DisclaimerCommand {
  const DisclaimerNotSavedCommand();
}
