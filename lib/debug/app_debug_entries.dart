import 'package:debug_service/debug_service.dart';
import 'package:ui_kit/gallery.dart';
import 'package:ui_kit/ui_kit.dart';

/// Инструменты приложения в дебаг-меню: галерея кита и сброс сессии.
///
/// Подключаются только за гейтом `DebugAvailability` (`AppBootstrap`):
/// в release `prod` дебаг-меню нет, а с ним и пунктов. Названия — хардкод ru,
/// как у всего дебаг-экрана: пользователь их не видит.
///
/// Галерея держит свою тему («Авто / Светлая / Тёмная») и приложению выбор
/// не отдаёт: тема приложения пока системная. [onResetSession] — сброс
/// согласия, черновика и токенов с рестартом; его собирает composition root.
List<DebugMenuEntry> appDebugEntries({
  required Future<void> Function() onResetSession,
}) => <DebugMenuEntry>[
  DebugMenuEntry.screen(
    title: 'Галерея кита',
    icon: AlgIcons.palette,
    builder: (_) => const UiKitGalleryScreen(),
  ),
  DebugMenuEntry.action(
    title: 'Сбросить сессию',
    icon: AlgIcons.refresh,
    onTap: onResetSession,
  ),
];
