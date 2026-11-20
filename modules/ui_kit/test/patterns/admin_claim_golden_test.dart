import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/admin_claim_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Административный иск AG-0047 — снимки, светлая тема (D48)', () {
    testWidgets(
      'GuideFileRow в 4 состояниях, предупреждение блока, срок прошёл',
      (tester) async {
        await pumpKit(
          tester,
          const SingleChildScrollView(child: AdminClaimSection()),
          surfaceSize: const Size(390, 1900),
          settle: false,
        );
        await tester.pump(const Duration(milliseconds: 100));

        await expectLater(
          find.byType(AdminClaimSection),
          matchesGoldenFile('goldens/admin_claim.png'),
        );
      },
    );
  });
}
