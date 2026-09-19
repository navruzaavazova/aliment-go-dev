import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Загрузка шрифтов до тестов: без неё goldens рисуются встроенным тестовым
/// шрифтом, и снимок кита не имеет отношения к тому, что видит пользователь.
///
/// Имена семейств — с префиксом `packages/<пакет>/`: именно так их регистрирует
/// движок, когда шрифт объявлен в пакете, и именно их подставляет `TextStyle`
/// с параметром `package`. В собственных тестах пакета автоматической
/// регистрации нет — грузим руками.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();

  await _loadFonts();

  return testMain();
}

const Map<String, List<String>> _fonts = <String, List<String>>{
  'packages/ui_kit/Manrope': <String>[
    'assets/fonts/Manrope-Regular.ttf',
    'assets/fonts/Manrope-Medium.ttf',
    'assets/fonts/Manrope-SemiBold.ttf',
    'assets/fonts/Manrope-Bold.ttf',
    'assets/fonts/Manrope-ExtraBold.ttf',
  ],
  'packages/ui_kit/Inter': <String>[
    'assets/fonts/Inter-Regular.ttf',
    'assets/fonts/Inter-Medium.ttf',
    'assets/fonts/Inter-SemiBold.ttf',
    'assets/fonts/Inter-Bold.ttf',
  ],
  // Иконки кита. Outlined и Sharp из того же пакета не грузим — кит их не рисует.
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
