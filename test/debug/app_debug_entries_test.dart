import 'package:alimentgo/debug/app_debug_entries.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery.dart';

void main() {
  group('appDebugEntries', () {
    test('в дебаг-меню один пункт — «Галерея кита»', () {
      expect(appDebugEntries().map((entry) => entry.title), <String>[
        'Галерея кита',
      ]);
    });

    testWidgets('пункт открывает галерею кита', (tester) async {
      final entry = appDebugEntries().single;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(builder: entry.builder),
        ),
      );

      expect(find.byType(UiKitGalleryScreen), findsOneWidget);
    });
  });
}
