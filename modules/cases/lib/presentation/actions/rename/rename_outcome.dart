import 'package:case_data/case_data.dart';

/// Чем кончился шит переименования.
sealed class RenameOutcome {
  const RenameOutcome();
}

/// Сохранено — дело из ответа `updateCase`.
final class RenameDone extends RenameOutcome {
  const RenameDone(this.renamed);

  final Case renamed;
}

/// Дело завершили на другом устройстве (Д-112) — экрану перечитать его.
final class RenameCaseArchived extends RenameOutcome {
  const RenameCaseArchived();
}
