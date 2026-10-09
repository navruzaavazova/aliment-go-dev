import 'package:core_contracts/core_contracts.dart';

/// Подачи нет — `404` на правке или удалении подачи (D63): её удалили
/// с другого устройства или черновик анкеты затёр `id`. «Нет подачи»
/// и «нет дела» по контракту неразличимы: экран показывает тост и
/// перечитывает дело.
class SubmissionGoneFailure extends AppFailure {
  const SubmissionGoneFailure({super.message = 'Submission not found'});

  @override
  List<Object?> get props => [message];
}
