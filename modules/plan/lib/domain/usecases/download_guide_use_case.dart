import 'package:core_contracts/core_contracts.dart';
import 'package:reference/reference.dart';

/// «Скачать инструкцию по иску (PDF)» (AG-0047, D83): файл клиента
/// с сервера — на устройство. Это не документ дела: события «Подготовлен
/// документ» (D80) нет. Сеть и запись — `AppFailure` в `Result`.
class DownloadGuideUseCase extends UseCase<GuideFile, String> {
  const DownloadGuideUseCase({required this._repository});

  final GuideRepository _repository;

  @override
  Future<GuideFile> makeRequest(String params) => _repository.download(params);
}
