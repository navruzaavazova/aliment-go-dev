import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:situation/domain/entities/situation_hint.dart';
import 'package:situation/presentation/situation_view.dart';

void main() {
  test('подписи чипсов в ARB совпадают с формулировками для модели', () async {
    final locale = await AppLocalizations.delegate.load(const Locale('ru'));

    for (final hint in SituationHint.values) {
      expect(situationHintLabel(locale, hint), hint.phrase, reason: '$hint');
    }
  });
}
