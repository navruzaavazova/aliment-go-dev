import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// Справочный файл клиента на устройстве (AG-0047, D83) — PDF «инструкция
/// по иску»: где лежит и сколько весит. Не документ дела, ПДн нет.
class GuideFile extends Equatable {
  const GuideFile({required this.path, required this.sizeBytes});

  /// Абсолютный путь в каталоге поддержки приложения.
  final String path;

  /// Размер в байтах — «Скачано · 1,2 МБ».
  final int sizeBytes;

  @override
  List<Object?> get props => [path, sizeBytes];
}

/// Файл не записался или не прочитался на устройстве (нет места, нет
/// доступа). Сетевые ошибки — свои `AppFailure` из `network`.
class GuideStorageFailure extends AppFailure {
  const GuideStorageFailure({super.message = 'Guide file storage failed'});
}
