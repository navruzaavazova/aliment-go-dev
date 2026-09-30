import 'package:core_contracts/core_contracts.dart';

/// `409 template_unavailable` — документ в каталоге есть, шаблона ещё нет.
/// S8 такие документы не запрашивает; пришло — каталог устарел.
class TemplateUnavailableFailure extends AppFailure {
  const TemplateUnavailableFailure({super.message = 'Template unavailable'});

  @override
  List<Object?> get props => [message];
}
