import 'package:common_base/utils.dart';

/// Гейт дебаг-инструментов: доступны в debug-сборке и в любой сборке
/// флейвора dev (release для QA). В prod — ничего.
///
/// Чистая функция от параметров, а не чтение `kDebugMode` изнутри: под
/// `flutter test` он всегда `true`, и ветку «недоступно» было бы не покрыть.
abstract final class DebugAvailability {
  static bool resolve({required bool isDebugMode, required Flavor flavor}) =>
      isDebugMode || flavor == Flavor.dev;
}
