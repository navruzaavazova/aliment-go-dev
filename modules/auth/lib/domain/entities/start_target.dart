import 'package:equatable/equatable.dart';

/// Куда ведёт старт приложения (SPEC §2, D43).
///
/// Обычно входа здесь нет: приложение открывается гостем, а вход спрашивает
/// гвард на защищённом экране. Исключение — истёкшая сессия, которая ждёт
/// входа (D70): гостем открыть нельзя, на устройстве данные того, чья
/// сессия кончилась.
sealed class StartTarget extends Equatable {
  const StartTarget();

  /// Нет согласия с текущим текстом — S0.
  static const StartTarget disclaimer = StartDisclaimer();

  /// Согласие есть — список дел: и у гостя, и у вошедшего.
  static const StartTarget home = StartHome();

  @override
  List<Object?> get props => const <Object?>[];
}

final class StartDisclaimer extends StartTarget {
  const StartDisclaimer();
}

final class StartHome extends StartTarget {
  const StartHome();
}

/// Сессия кончилась по 401 меньше суток назад, процесс с тех пор
/// перезапускался: вход с подставленной почтой (D70).
final class StartSessionExpired extends StartTarget {
  const StartSessionExpired({this.email});

  /// Почта аккаунта истёкшей сессии; `null` — неизвестна. ПДн.
  final String? email;

  @override
  List<Object?> get props => <Object?>[email];
}
