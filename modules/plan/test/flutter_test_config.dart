import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Загрузка шрифтов до тестов: без неё снимки рисуются встроенным тестовым
/// шрифтом, и снимок не имеет отношения к тому, что видит пользователь.
///
/// Имена семейств — с префиксом `packages/<пакет>/`: именно так их регистрирует
/// движок, когда шрифт объявлен в пакете. В тестах чужого пакета
/// автоматической регистрации нет — грузим руками, все начертания кита.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();

  await _loadFonts();

  return testMain();
}

const Map<String, List<String>> _fonts = <String, List<String>>{
  'packages/ui_kit/Manrope': <String>[
    'packages/ui_kit/assets/fonts/Manrope-Regular.ttf',
    'packages/ui_kit/assets/fonts/Manrope-Medium.ttf',
    'packages/ui_kit/assets/fonts/Manrope-SemiBold.ttf',
    'packages/ui_kit/assets/fonts/Manrope-Bold.ttf',
    'packages/ui_kit/assets/fonts/Manrope-ExtraBold.ttf',
  ],
  'packages/ui_kit/Inter': <String>[
    'packages/ui_kit/assets/fonts/Inter-Regular.ttf',
    'packages/ui_kit/assets/fonts/Inter-Medium.ttf',
    'packages/ui_kit/assets/fonts/Inter-SemiBold.ttf',
    'packages/ui_kit/assets/fonts/Inter-Bold.ttf',
  ],
  // Иконки кита: назад, замок, галки, ошибка, облако.
  'packages/material_symbols_icons/MaterialSymbolsRounded': <String>[
    'packages/material_symbols_icons/lib/fonts/MaterialSymbolsRounded.ttf',
  ],
};

Future<void> _loadFonts() async {
  for (final MapEntry<String, List<String>> family in _fonts.entries) {
    final loader = FontLoader(family.key);

    for (final String asset in family.value) {
      loader.addFont(rootBundle.load(asset));
    }

    await loader.load();
  }
}
