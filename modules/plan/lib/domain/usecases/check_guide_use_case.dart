import 'package:core_contracts/core_contracts.dart';
import 'package:reference/reference.dart';

/// Лежит ли справочный PDF [String] на устройстве (AG-0047, D83): при входе
/// на S8 строка сразу «Скачано». Сбой чтения — `GuideStorageFailure`.
class CheckGuideUseCase extends UseCase<GuideFile?, String> {
  const CheckGuideUseCase({required this._repository});

  final GuideRepository _repository;

  @override
  Future<GuideFile?> makeRequest(String params) => _repository.local(params);
}
