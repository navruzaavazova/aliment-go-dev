import 'package:debug_service/presentation/overlay/debug_button.dart';
import 'package:debug_service/presentation/screen/debug_menu_entry.dart';
import 'package:debug_service/presentation/screen/debug_screen.dart';
import 'package:flutter/material.dart';

/// Оверлей с дебаг-кнопкой поверх всего приложения.
/// Подключается в bootstrap как `MaterialApp.builder` — только там,
/// где дебаг доступен.
///
/// Экран открывается через [navigatorKey]: контекст `builder` находится
/// над `Navigator` приложения, `Navigator.of(context)` отсюда не работает.
class DebugOverlay extends StatefulWidget {
  const DebugOverlay({
    required this.navigatorKey,
    required this.child,
    this.entries = const <DebugMenuEntry>[],
    super.key,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget? child;

  /// Пункты меню от приложения — см. [DebugMenuEntry].
  final List<DebugMenuEntry> entries;

  @override
  State<DebugOverlay> createState() => _DebugOverlayState();
}

class _DebugOverlayState extends State<DebugOverlay> {
  /// Скрыта до перезапуска приложения — так задумано: кнопка мешает
  /// только когда закрывает нужный элемент, и это разовая ситуация.
  bool _isHidden = false;

  /// Пока дебаг-меню открыто, кнопка не нужна — она висела бы и над ним.
  bool _isScreenOpen = false;

  Future<void> _openDebugScreen() async {
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null || _isScreenOpen) return;

    setState(() => _isScreenOpen = true);
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => DebugScreen(entries: widget.entries),
      ),
    );
    if (mounted) setState(() => _isScreenOpen = false);
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.topLeft,
    children: [
      ?widget.child,
      if (!_isHidden && !_isScreenOpen)
        Positioned.fill(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: DebugButton(
              onTap: _openDebugScreen,
              onLongPress: () => setState(() => _isHidden = true),
            ),
          ),
        ),
    ],
  );
}
