import 'package:alimentgo/debug/app_debug_entries.dart';
import 'package:common_base/localization.dart';
import 'package:debug_service/debug_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery.dart';

void main() {
  group('appDebugEntries', () {
    List<DebugMenuEntry> entries({Future<void> Function()? onReset}) =>
        appDebugEntries(onResetSession: onReset ?? () async {});

    test('в дебаг-меню галерея кита и сброс сессии', () {
      expect(entries().map((entry) => entry.title), <String>[
        'Галерея кита',
        'Сбросить сессию',
      ]);
    });

    testWidgets('«Галерея кита» открывает галерею', (tester) async {
      final gallery = entries().whereType<DebugScreenEntry>().single;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(builder: gallery.builder),
        ),
      );

      expect(find.byType(UiKitGalleryScreen), findsOneWidget);
    });

    test('«Сбросить сессию» — действие из composition root', () async {
      var resets = 0;
      final reset = entries(onReset: () async => resets++)
          .whereType<DebugActionEntry>()
          .single;

      await reset.onTap();

      expect(resets, 1);
    });
  });
}
