import 'package:flutter/widgets.dart';

/// Ключи полей шага — прокрутка к первому незаполненному по «Дальше»
/// (SPEC §4). Блок называет поле, вид находит его по ключу.
///
/// Ключ — на всё поле вместе с подписью: прокрутка показывает и то, и другое.
class IntakeFieldKeys {
  final Map<Object, GlobalKey> _keys = <Object, GlobalKey>{};

  /// Прокрутка в анимации; при «уменьшить движение» — сразу.
  static const Duration _scrollDuration = Duration(milliseconds: 300);

  /// Поле встаёт чуть ниже верха скролла, а не впритык к шапке.
  static const double _alignment = 0.1;

  GlobalKey of(Object field) => _keys.putIfAbsent(field, GlobalKey.new);

  /// Прокрутить к [field]. Поля нет на экране (скрыто составом шага) —
  /// ничего не делает.
  Future<void> reveal(BuildContext context, Object field) async {
    final target = _keys[field]?.currentContext;
    if (target == null) return;

    await Scrollable.ensureVisible(
      target,
      alignment: _alignment,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : _scrollDuration,
      curve: Curves.easeOutCubic,
    );
  }
}
