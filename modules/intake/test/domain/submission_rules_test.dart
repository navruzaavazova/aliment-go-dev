import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/submission_rules.dart';

void main() {
  group('isRefusalSplit', () {
    test('5.35.1 КоАП и 157 УК делят отказ на два вида', () {
      expect(SubmissionRules.isRefusalSplit('koap_5_35_1'), isTrue);
      expect(SubmissionRules.isRefusalSplit('uk_157'), isTrue);
    });

    test('остальные категории и документ без категории — нет', () {
      expect(SubmissionRules.isRefusalSplit('base_petitions'), isFalse);
      expect(SubmissionRules.isRefusalSplit(null), isFalse);
    });
  });

  group('normalizeAnswer — смена документа', () {
    const unmotivated = (
      response: SubmissionResponse.refusal,
      refusalKind: RefusalKind.unmotivated,
    );
    const plainRefusal = (
      response: SubmissionResponse.refusal,
      refusalKind: null,
    );

    test('КоАП → обычный: вид отказа стёрт, «Отказ» остался', () {
      expect(
        SubmissionRules.normalizeAnswer(
          unmotivated,
          category: 'base_petitions',
        ),
        plainRefusal,
      );
    });

    test('обычный → КоАП: «Отказ» без вида снят — ответ не выбран', () {
      expect(
        SubmissionRules.normalizeAnswer(plainRefusal, category: 'uk_157'),
        (response: null, refusalKind: null),
      );
    });

    test('КоАП → УК: вид отказа сохранён', () {
      expect(
        SubmissionRules.normalizeAnswer(unmotivated, category: 'uk_157'),
        unmotivated,
      );
    });

    test('ответ не отказ — не меняется ни в какую сторону', () {
      const formalReply = (
        response: SubmissionResponse.formalReply,
        refusalKind: null,
      );

      expect(
        SubmissionRules.normalizeAnswer(formalReply, category: 'koap_5_35_1'),
        formalReply,
      );
      expect(
        SubmissionRules.normalizeAnswer(formalReply, category: null),
        formalReply,
      );
    });
  });
}
