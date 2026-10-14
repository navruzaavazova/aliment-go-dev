import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:documents/di/document_di_module.dart';
import 'package:documents/domain/entities/document_target.dart';
import 'package:documents/domain/entities/mark_submission_outcome.dart';
import 'package:documents/domain/services/document_links.dart';
import 'package:documents/presentation/bloc/document_bloc.dart';
import 'package:documents/presentation/document_screen.dart';
import 'package:documents/router/document_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reference/reference.dart';
import 'package:ui_kit/ui_kit.dart';

import 'document_fixture.dart';
import 'document_mocks.dart';

/// Роутер-регистратор: запоминает выходы, никуда не ведёт. Форма отметки
/// «возвращает» [nextMark].
class FakeDocumentRouter implements DocumentRouter {
  final List<bool> backs = <bool>[];
  final List<(DocumentTarget, CatalogItem)> marks =
      <(DocumentTarget, CatalogItem)>[];

  /// Итог формы отметки; `null` — «назад».
  MarkSubmissionOutcome? nextMark;

  @override
  Future<MarkSubmissionOutcome?> markSubmission(
    BuildContext context, {
    required DocumentTarget target,
    required CatalogItem item,
  }) async {
    marks.add((target, item));

    return nextMark;
  }

  /// Открытия «Мои подачи»: название дела.
  final List<String> submissions = <String>[];

  /// Что вернут «Мои подачи»: `true` — подачи меняли.
  bool submissionsChanged = false;

  @override
  Future<bool> openSubmissions(
    BuildContext context, {
    required DocumentTarget target,
    required String caseTitle,
  }) async {
    submissions.add(caseTitle);

    return submissionsChanged;
  }

  @override
  void back(BuildContext context, {required bool changed}) =>
      backs.add(changed);
}

/// DI документа для тестов: use case'ы — моки, блок настоящий.
class DocumentTestDiModule extends DocumentDiModule {
  const DocumentTestDiModule(this.mocks);

  final DocumentMocks mocks;

  @override
  void initModule(GetIt getIt) => getIt
    ..registerFactory<DocumentLinks>(() => mocks.links)
    ..registerFactoryParam<DocumentBloc, DocumentTarget, void>(
      (target, _) => mocks.bloc(target),
    );
}

/// Корпус макета 402 × 874.
const Size documentSurfaceSize = Size(402, 874);

/// Всё, что нужно виджет-тесту S9. Один экземпляр на тест.
class DocumentHarness {
  DocumentHarness._();

  static Future<DocumentHarness> setUp() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
    DocumentMocks.registerFallbacks();
    await AppDateFormat.ensureInitialized();

    return DocumentHarness._();
  }

  final DocumentMocks mocks = DocumentMocks();
  final FakeDocumentRouter router = FakeDocumentRouter();

  Future<void> pump(
    WidgetTester tester, {
    DocumentTarget target = DocumentFixture.arrestTarget,
    Size surfaceSize = documentSurfaceSize,
    bool settle = true,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = surfaceSize;
    addTearDown(tester.view.reset);
    const padding = EdgeInsets.only(top: 58, bottom: 34);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AlgTheme.light(),
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, navigator) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: padding,
            viewPadding: padding,
            disableAnimations: true,
          ),
          child: navigator ?? const SizedBox.shrink(),
        ),
        home: DocumentScreen(
          target: target,
          router: router,
          module: DocumentTestDiModule(mocks),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }
}
