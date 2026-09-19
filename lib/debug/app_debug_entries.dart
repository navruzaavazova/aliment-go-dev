import 'package:debug_service/debug_service.dart';
import 'package:ui_kit/gallery.dart';
import 'package:ui_kit/ui_kit.dart';

/// Инструменты приложения в дебаг-меню. Пока один — галерея кита.
///
/// Подключаются только за гейтом `DebugAvailability` (`AppBootstrap`):
/// в release `prod` дебаг-меню нет, а с ним и пунктов. Названия — хардкод ru,
/// как у всего дебаг-экрана: пользователь их не видит.
///
/// Галерея держит свою тему («Авто / Светлая / Тёмная») и приложению выбор
/// не отдаёт: тема приложения пока системная.
List<DebugMenuEntry> appDebugEntries() => <DebugMenuEntry>[
  DebugMenuEntry(
    title: 'Галерея кита',
    icon: AlgIcons.palette,
    builder: (_) => const UiKitGalleryScreen(),
  ),
];
