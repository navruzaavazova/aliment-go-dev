import 'package:core_contracts/core_contracts.dart';

/// `404 template_not_found` — `template_id` нет в каталоге бэкенда.
class TemplateNotFoundFailure extends AppFailure {
  const TemplateNotFoundFailure({super.message = 'Template not found'});

  @override
  List<Object?> get props => [message];
}
