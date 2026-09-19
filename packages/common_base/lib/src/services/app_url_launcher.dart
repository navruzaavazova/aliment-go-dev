import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Открытие внешних ссылок и приложений. Интерфейс — чтобы мокать в тестах.
abstract interface class AppUrlLauncher {
  /// Открывает [link] во внешнем приложении. `false` — невалидная ссылка
  /// или нет обработчика.
  Future<bool> open(String link);

  /// Открывает сайт; схема `https://` подставляется, если её нет.
  Future<bool> browse(String url);

  /// Набор номера. В [phone] допустимы пробелы, скобки, дефисы.
  Future<bool> call(String phone);

  Future<bool> whatsApp(String phone);

  /// [username] — с `@` или без.
  Future<bool> telegram(String username);
}

class AppUrlLauncherImpl implements AppUrlLauncher {
  const AppUrlLauncherImpl();

  @override
  Future<bool> open(String link) async {
    final uri = Uri.tryParse(link);
    if (uri == null) return false;

    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> browse(String url) {
    final hasScheme = url.startsWith('https://') || url.startsWith('http://');

    return open(hasScheme ? url : 'https://$url');
  }

  @override
  Future<bool> call(String phone) => open('tel:${_normalizePhone(phone)}');

  @override
  Future<bool> whatsApp(String phone) =>
      open('https://wa.me/${_digitsOnly(phone)}');

  @override
  Future<bool> telegram(String username) {
    final handle = username.startsWith('@') ? username.substring(1) : username;

    return open('https://t.me/$handle');
  }

  /// `+998 (90) 123-45-67` → `+998901234567`.
  static String _normalizePhone(String phone) {
    final digits = _digitsOnly(phone);

    return phone.trimLeft().startsWith('+') ? '+$digits' : digits;
  }

  static String _digitsOnly(String value) =>
      value.replaceAll(RegExp(r'\D'), '');
}
