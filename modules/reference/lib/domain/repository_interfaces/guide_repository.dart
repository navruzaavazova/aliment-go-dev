import 'package:reference/domain/entities/guide_file.dart';

/// Справочные файлы клиента: `GET /api/v1/guides/{guide_id}` (AG-0047, D83)
/// с хранением на устройстве под стабильным именем — «Скачано» переживает
/// повторный вход на S8.
///
/// Ошибки — `AppFailure`: сеть — как пришли из `network` (D42), запись
/// и чтение файла — [GuideStorageFailure].
abstract interface class GuideRepository {
  /// Файл [guideId] на устройстве; `null` — не скачан (или удалён ОС).
  Future<GuideFile?> local(String guideId);

  /// Скачать [guideId] с сервера и положить на устройство поверх прежнего.
  /// Недокачанный файл «Скачано» не даёт: запись — во временный файл
  /// и переименование.
  Future<GuideFile> download(String guideId);
}
