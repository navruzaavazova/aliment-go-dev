import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/router_impls/situation_hints_of.dart';
import 'package:situation/situation.dart';

void main() {
  test('набор чипс S5 по статусу производства (D73, ревью AG-0034)', () {
    expect(
      situationHintsOf(EnforcementStatus.notOpened),
      SituationHintSet.none,
    );
    expect(situationHintsOf(EnforcementStatus.closed), SituationHintSet.none);
    expect(
      situationHintsOf(EnforcementStatus.active),
      SituationHintSet.withoutStatus,
    );
    expect(situationHintsOf(EnforcementStatus.unknown), SituationHintSet.all);
    expect(situationHintsOf(null), SituationHintSet.all);
  });
}
