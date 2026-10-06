import 'package:alimony_core/alimony_core.dart';

/// Ответ на подачу в форме S4.5b: `null` — ответ не выбран.
typedef SubmissionAnswer = ({
  SubmissionResponse? response,
  RefusalKind? refusalKind,
});

/// Правила подачи, которые не зависят от экрана (D59).
abstract final class SubmissionRules {
  /// Категории каталога, у документов которых отказ делится на два вида:
  /// 5.35.1 КоАП и 157 УК. Коды — формат каталога, не юридическое
  /// содержание; у каталога клиента их пока нет (⏳ open-questions).
  static const Set<String> refusalSplitCategories = {'koap_5_35_1', 'uk_157'};

  /// Отказ по документу этой категории — немотивированный отказ
  /// или мотивированное определение, а не просто «Отказ».
  static bool isRefusalSplit(String? category) =>
      refusalSplitCategories.contains(category);

  /// Ответ после смены документа на документ категории [category].
  ///
  /// - Новый документ отказ не делит — вид отказа стирается, «Отказ» остаётся.
  /// - Делит, а отказ выбран без вида — ответ снимается: человек выберет
  ///   вид сам, угадывать его нельзя.
  /// - Остальное не меняется.
  static SubmissionAnswer normalizeAnswer(
    SubmissionAnswer answer, {
    required String? category,
  }) {
    if (!isRefusalSplit(category)) {
      return (response: answer.response, refusalKind: null);
    }

    final isRefusalWithoutKind =
        answer.response == SubmissionResponse.refusal &&
        answer.refusalKind == null;

    return isRefusalWithoutKind ? (response: null, refusalKind: null) : answer;
  }
}
