import 'package:equatable/equatable.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';

/// Итог «Скачать все» (D56).
sealed class DownloadAllOutcome extends Equatable {
  const DownloadAllOutcome();

  @override
  List<Object?> get props => [];
}

/// Все документы комплекта в архиве и сохранены.
final class DownloadAllDone extends DownloadAllOutcome {
  const DownloadAllDone(this.count);

  final int count;

  @override
  List<Object?> get props => [count];
}

/// Сохранена часть: [saved] из [attempted]; [firstFailed] — первый
/// не собравшийся, его называет тост и открывает «Открыть».
final class DownloadAllPartial extends DownloadAllOutcome {
  const DownloadAllPartial({
    required this.saved,
    required this.attempted,
    required this.firstFailed,
  });

  final int saved;
  final int attempted;
  final PlanDocumentItem firstFailed;

  @override
  List<Object?> get props => [saved, attempted, firstFailed];
}

/// Не собралось ничего или архив не сохранился.
final class DownloadAllFailed extends DownloadAllOutcome {
  const DownloadAllFailed();
}

/// Пользователь закрыл «Сохранить» или ушёл с экрана — без тоста.
final class DownloadAllCancelled extends DownloadAllOutcome {
  const DownloadAllCancelled();
}

/// Итог скачивания одного документа (D56). Сетевые сбои — `AppFailure`.
enum DocumentDownloadOutcome {
  /// Сохранён туда, куда выбрал пользователь.
  saved,

  /// Бэкенд ответил `missing_fields` — файла нет.
  missingFields,

  /// «Сохранить» закрыт или экран закрыт — без тоста.
  cancelled,
}
