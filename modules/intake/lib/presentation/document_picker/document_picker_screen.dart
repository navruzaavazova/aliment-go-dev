import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/di/intake_di_module.dart';
import 'package:intake/presentation/document_picker/bloc/document_picker_bloc.dart';
import 'package:intake/presentation/document_picker/document_picker_view.dart';
import 'package:intake/router/document_picker_router.dart';

/// Временный выбор документа подачи — единственное место экрана, где
/// трогают DI. Роут поверх анкеты, скоуп анкеты под ним жив.
class DocumentPickerScreen extends StatelessWidget {
  const DocumentPickerScreen({
    required this.router,
    this.currentId,
    this.module = const IntakeDiModule(),
    super.key,
  });

  final DocumentPickerRouter router;

  /// Документ формы — из «Изменить»; у новой подачи `null`.
  final String? currentId;

  final IntakeDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<IntakeDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<DocumentPickerBloc>(
      create: (_) =>
          module.get<DocumentPickerBloc>()
            ..add(const DocumentPickerRequestedEvent()),
      child: DocumentPickerView(router: router, currentId: currentId),
    ),
  );
}
