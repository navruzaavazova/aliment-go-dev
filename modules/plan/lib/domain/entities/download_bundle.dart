import 'package:equatable/equatable.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';

/// Комплект «Скачать все» (D56): документы шагов «СЕЙЧАС» и «ПОТОМ».
///
/// - [ready] — строки `ready`, без повторов по `templateId`, в порядке плана:
///   они и уходят в архив.
/// - [total] — все документы этих групп с шаблоном (`ready` и «НУЖНЫ ДАННЫЕ»)
///   без повторов — M в «Готово N из M».
/// - «ЕСЛИ» и документы без шаблона не входят и не считаются.
class DownloadBundle extends Equatable {
  const DownloadBundle({required this.ready, required this.total});

  factory DownloadBundle.fromPlan(PlanScreenData data) {
    final seen = <String>{};
    final ready = <PlanDocumentItem>[];
    var total = 0;

    for (final group in data.groups) {
      if (group.kind == PlanGroupKind.conditional) continue;

      for (final step in group.steps) {
        for (final document in step.documents) {
          if (document.status == PlanDocumentStatus.noTemplate) continue;
          if (!seen.add(document.templateId)) continue;

          total++;
          if (document.status == PlanDocumentStatus.ready) ready.add(document);
        }
      }
    }

    return DownloadBundle(ready: List.unmodifiable(ready), total: total);
  }

  final List<PlanDocumentItem> ready;
  final int total;

  /// Есть что скачать — иначе «Скачать все» не показывается.
  bool get hasReady => ready.isNotEmpty;

  /// Все документы комплекта готовы — sheet «Готово N из M» не нужен.
  bool get isComplete => ready.length == total;

  /// Имя файла в архиве: `{NN} {Название из каталога}.docx`, NN — номер
  /// в комплекте с ведущим нулём.
  static String entryName(int index, String title) {
    final number = '${index + 1}'.padLeft(2, '0');

    return '$number ${sanitizeFileName(title)}.docx';
  }

  /// Символы, запрещённые в именах файлов на Windows, macOS и Android, —
  /// в пробел, пробелы схлопываются.
  static String sanitizeFileName(String name) => name
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  @override
  List<Object?> get props => [ready, total];
}
