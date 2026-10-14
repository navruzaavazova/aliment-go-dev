import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:documents/di/document_di_module.dart';
import 'package:documents/domain/entities/document_target.dart';
import 'package:documents/domain/services/document_links.dart';
import 'package:documents/presentation/bloc/document_bloc.dart';
import 'package:documents/presentation/document_view.dart';
import 'package:documents/router/document_router.dart';
import 'package:flutter/widgets.dart';

/// Точка входа на S9 — единственное место экрана, где трогают DI-контейнер.
class DocumentScreen extends StatelessWidget {
  const DocumentScreen({
    required this.target,
    required this.router,
    this.module = const DocumentDiModule(),
    super.key,
  });

  final DocumentTarget target;
  final DocumentRouter router;
  final DocumentDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<DocumentDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<DocumentBloc>(
      create: (_) =>
          module.get<DocumentBloc>(param1: target)
            ..add(const DocumentRequested()),
      child: DocumentView(router: router, links: module.get<DocumentLinks>()),
    ),
  );
}
