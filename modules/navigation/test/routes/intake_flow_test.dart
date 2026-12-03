import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';
import 'package:intake/intake.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:network/network.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/fake_catalog.dart';
import '../support/pump_navigation.dart';

/// Сервер дел: каждый запрос отвечает ошибкой [failure] — по умолчанию
/// «нет сети». Анкете этого достаточно: она проходится офлайн, а дело,
/// удалённое на другом устройстве, — 404 с кодом `case_not_found`.
/// Без [failure] — отвечает делом с фактами из запроса.
class _CasesServer extends Fake implements RestClientService {
  /// S2 и S3 (AG-0029): дел нет, плана нет; остальное — «нет сети».
  @override
  Future<T> get<T>(
    String url, {
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    DataParser<T>? parser,
  }) =>
      casesScreensGet(url, parser) ?? Future.error(const NoConnectionFailure());

  AppFailure? failure = const NoConnectionFailure();
  int requests = 0;

  static const caseId = 'case-1';

  Future<T> _fail<T>(Object? body, DataParser<T>? parser) async {
    requests++;

    final failure = this.failure;
    if (failure != null) throw failure;

    final facts = body is Map<String, Object?> && body['facts'] != null
        ? body['facts']
        : body;

    return parser!.parse(<String, dynamic>{
      'id': caseId,
      'title': 'Дело о взыскании алиментов',
      'status': 'draft',
      'plan_status': 'none',
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
      'facts': facts,
    });
  }

  @override
  Future<T> post<T>(
    String url, {
    Object? body,
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    DataParser<T>? parser,
  }) => _fail<T>(body, parser);

  @override
  Future<T> patch<T>(
    String url, {
    Object? body,
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    DataParser<T>? parser,
  }) => _fail<T>(body, parser);
}

/// Анкета на настоящем `IntakeDiModule`: хранилища в памяти, сеть — [_CasesServer].
void main() {
  late MockTokensService tokensService;
  late _CasesServer server;

  setUp(() async {
    tokensService = MockTokensService();
    await setUpNavigationDi(tokensService);
    stubSession(tokensService, isLive: true);

    server = _CasesServer();
    GetIt.instance
      ..unregister<RestClientService>()
      ..registerLazySingleton<RestClientService>(() => server);
    useFakeCatalog();
  });

  /// `testWidgets` с новой очередью записей черновика: у каждого теста
  /// своя fake-зона, а очередь репозитория статическая
  /// (`IntakeDraftRepositoryImpl.resetQueue`).
  void testIntake(String description, WidgetTesterCallback body) =>
      testWidgets(description, (tester) async {
        IntakeDraftRepositoryImpl.resetQueue();
        await body(tester);
      });

  /// Черновик в том же хранилище, которым пользуется анкета.
  IntakeDraftRepositoryImpl drafts() => IntakeDraftRepositoryImpl(
    secureStorage: GetIt.instance<SecureStorage>(),
    localStorage: GetIt.instance<LocalStorage>(),
    uuid: GetIt.instance<UuidGenerator>(),
    logger: GetIt.instance<Logger>(),
  );

  /// Первый запуск: старт → S0 → анкета поверх списка дел (D51).
  Future<AppRouter> pumpToIntake(WidgetTester tester) async {
    final router = await pumpNavigation(tester);
    await tester.pumpAndSettle();
    await acceptDisclaimer(tester);

    return router;
  }

  /// Черновик, дошедший до S4.5.
  Future<void> saveUpToSubmissions() => drafts().save(
    const IntakeDraft(
      step: IntakeStep.submissions,
      completedSteps: {
        IntakeStep.status,
        IntakeStep.parties,
        IntakeStep.children,
        IntakeStep.writ,
        IntakeStep.enforcement,
        IntakeStep.debtor,
      },
      enforcement: EnforcementDraft(debtAmount: 100000, region: '77'),
    ),
  );

  Future<void> tapBack(WidgetTester tester) async {
    await tester.tap(find.byType(IconCircleButton));
    await tester.pumpAndSettle();
  }

  testIntake('указатель на S4.3: открыт S4.3, «назад» ×4 — список дел', (
    tester,
  ) async {
    await drafts().save(
      const IntakeDraft(
        step: IntakeStep.writ,
        completedSteps: {
          IntakeStep.status,
          IntakeStep.parties,
          IntakeStep.children,
        },
      ),
    );

    final router = await pumpToIntake(tester);

    expect(stackOf(router).last, IntakeFlowRoute.name);
    expect(intakeStepOf(tester), IntakeStep.writ);

    await tapBack(tester);
    expect(find.text('Анкета · шаг 3 из 7'), findsOneWidget);
    await tapBack(tester);
    expect(find.text('Анкета · шаг 2 из 7'), findsOneWidget);
    await tapBack(tester);
    expect(find.text('Анкета · шаг 1 из 7'), findsOneWidget);
    // С шага статуса — молча из анкеты.
    await tapBack(tester);

    expect(stackOf(router), <String?>[CasesRoute.name]);
  });

  testIntake('системная «назад» между шагами — анкета остаётся роутом', (
    tester,
  ) async {
    await drafts().save(
      const IntakeDraft(
        step: IntakeStep.writ,
        completedSteps: {
          IntakeStep.status,
          IntakeStep.parties,
          IntakeStep.children,
        },
      ),
    );
    final router = await pumpToIntake(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(stackOf(router).last, IntakeFlowRoute.name);
    expect(intakeStepOf(tester), IntakeStep.children);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(intakeStepOf(tester), IntakeStep.parties);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(intakeStepOf(tester), IntakeStep.status);

    // С шага статуса системная «назад» снимает саму анкету.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(stackOf(router), <String?>[CasesRoute.name]);
  });

  testIntake('S4.4 «Дальше» — S4.6, с него — S4.5; роут тот же', (
    tester,
  ) async {
    await drafts().save(
      const IntakeDraft(
        step: IntakeStep.enforcement,
        completedSteps: {
          IntakeStep.status,
          IntakeStep.parties,
          IntakeStep.children,
          IntakeStep.writ,
        },
        // Сумма долга обязательна (AG-0024).
        enforcement: EnforcementDraft(debtAmount: 100000, region: '77'),
      ),
    );
    final router = await pumpToIntake(tester);
    final stack = stackOf(router);

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(stackOf(router), stack);
    expect(intakeStepOf(tester), IntakeStep.debtor);
    expect(find.text('О должнике'), findsOneWidget);

    // Обязательных полей на S4.6 нет — шаг проходит пустым.
    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(stackOf(router), stack);
    expect(intakeStepOf(tester), IntakeStep.submissions);
    expect(find.text('Ничего не подавали — к ситуации'), findsOneWidget);
    expect((await drafts().read())?.isCompleted(IntakeStep.debtor), isTrue);
  });

  testIntake('черновик до AG-0025 на S4.5 без S4.6 — один возврат на S4.6', (
    tester,
  ) async {
    await drafts().save(
      const IntakeDraft(
        step: IntakeStep.submissions,
        completedSteps: {
          IntakeStep.status,
          IntakeStep.parties,
          IntakeStep.children,
          IntakeStep.writ,
          IntakeStep.enforcement,
        },
        enforcement: EnforcementDraft(debtAmount: 100000, region: '77'),
      ),
    );
    final router = await pumpToIntake(tester);

    expect(intakeStepOf(tester), IntakeStep.debtor);

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();
    expect(intakeStepOf(tester), IntakeStep.submissions);

    // Шаг пройден — повторный вход открывает S4.5, а не S4.6.
    // Семь шагов с шагом статуса (D73): шесть «назад» до него и выход.
    for (var step = 0; step < 7; step++) {
      await tapBack(tester);
    }
    expect(stackOf(router), <String?>[CasesRoute.name]);

    // Анкета не закончена — на S2 карточка-черновик с шагом ведёт
    // в анкету (D69: «Закончите анкету» в «Сейчас» больше нет).
    await tester.tap(find.text('анкета 7 из 7 · плана нет'));
    await tester.pumpAndSettle();
    expect(intakeStepOf(tester), IntakeStep.submissions);
  });

  testIntake('S4.4 регион: выбор поверх анкеты, код — в поле', (tester) async {
    await drafts().save(
      const IntakeDraft(
        step: IntakeStep.enforcement,
        completedSteps: {
          IntakeStep.status,
          IntakeStep.parties,
          IntakeStep.children,
          IntakeStep.writ,
        },
      ),
    );
    final router = await pumpToIntake(tester);
    final field = find.text('Выберите регион');
    await tester.ensureVisible(field);

    await tester.tap(field);
    await tester.pumpAndSettle();

    expect(stackOf(router).last, RegionPickerRoute.name);

    await tester.enterText(
      find.descendant(
        of: find.byType(SearchField),
        matching: find.byType(EditableText),
      ),
      '77',
    );
    await tester.pump();
    await tester.tap(find.text('Москва'));
    await tester.pumpAndSettle();

    expect(stackOf(router).last, IntakeFlowRoute.name);
    expect(intakeStepOf(tester), IntakeStep.enforcement);
    expect(find.text('Москва'), findsOneWidget);
    expect(find.text('77'), findsOneWidget);
  });

  testIntake('S4.5 → ситуация → «назад» — снова S4.5', (tester) async {
    server.failure = null;
    await drafts().save(
      const IntakeDraft(
        step: IntakeStep.submissions,
        completedSteps: {
          IntakeStep.status,
          IntakeStep.parties,
          IntakeStep.children,
          IntakeStep.writ,
          IntakeStep.enforcement,
          IntakeStep.debtor,
        },
        enforcement: EnforcementDraft(debtAmount: 100000, region: '77'),
      ),
    );
    final router = await pumpToIntake(tester);

    await tester.tap(find.text('Ничего не подавали — к ситуации'));
    await tester.pumpAndSettle();

    expect(stackOf(router), <String?>[
      CasesRoute.name,
      IntakeFlowRoute.name,
      SituationRoute.name,
    ]);

    // Фоновая отправка создала дело — шапка S5 с его именем (D51).
    expect(find.text('Дело · Дело о взыскании алиментов'), findsOneWidget);

    await tapBack(tester);

    expect(stackOf(router).last, IntakeFlowRoute.name);
    expect(intakeStepOf(tester), IntakeStep.submissions);
  });

  testIntake(
    'S4.5: «Добавить подачу» → выбор → форма → строка; после перезапуска на месте',
    (tester) async {
      await saveUpToSubmissions();
      final router = await pumpToIntake(tester);

      await tester.tap(find.text('Добавить подачу'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(FakeCatalogRepository.koap.title));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).first, '03072024');
      // Строка ответа — ниже экрана теста, под липкой кнопкой.
      await tester.ensureVisible(
        find.text(
          'Постановление об отказе в удовлетворении ходатайства (в рамках ФЗ-229)',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(
          'Постановление об отказе в удовлетворении ходатайства (в рамках ФЗ-229)',
        ),
      );
      await tester.pumpAndSettle();
      // Под датой ответа — реквизиты ответа (AG-0026): поле — по подписи.
      await tester.enterText(
        find.descendant(
          of: find.widgetWithText(DateField, 'Дата получения ответа (копии)'),
          matching: find.byType(EditableText),
        ),
        '17072024',
      );
      await tester.tap(find.text('Сохранить подачу'));
      await tester.pumpAndSettle();

      expect(stackOf(router).last, IntakeFlowRoute.name);
      expect(find.text(FakeCatalogRepository.koap.title), findsOneWidget);
      expect(find.text('ОТКАЗ · 17.07.2024'), findsOneWidget);
      expect(find.text('К описанию ситуации'), findsOneWidget);

      final saved = await drafts().read();
      expect(saved?.submissions.single.refusalKind, RefusalKind.unmotivated);
      // Шаг пройден только липкой кнопкой (D45).
      expect(saved?.isCompleted(IntakeStep.submissions), isFalse);
      expect(saved?.step, IntakeStep.submissions);
    },
  );

  testIntake('S4.5 без сети — всё равно ситуация, «Новое дело» (D51)', (
    tester,
  ) async {
    await saveUpToSubmissions();
    final router = await pumpToIntake(tester);

    await tester.tap(find.text('Ничего не подавали — к ситуации'));
    await tester.pumpAndSettle();

    expect(stackOf(router).last, SituationRoute.name);
    expect(find.text('Дело · Новое дело'), findsOneWidget);
    expect(find.text('Нет сети. Проверьте подключение'), findsNothing);
  });

  testIntake('S4.5: дело есть, сервер отвечает 500 — ситуация с именем дела', (
    tester,
  ) async {
    final repository = drafts();
    await repository.save(
      const IntakeDraft(
        step: IntakeStep.submissions,
        completedSteps: {
          IntakeStep.status,
          IntakeStep.parties,
          IntakeStep.children,
          IntakeStep.writ,
          IntakeStep.enforcement,
          IntakeStep.debtor,
        },
        enforcement: EnforcementDraft(debtAmount: 100000, region: '77'),
      ),
    );
    final (_, sync) = (await repository.readForSync())!;
    await repository.markSent(
      idempotencyKey: sync.idempotencyKey,
      revision: sync.revision,
      sentCase: CaseRef(id: 'case-1', title: 'Дело о взыскании алиментов'),
    );
    server.failure = const NetworkInfraFailure(statusCode: 500);
    final router = await pumpToIntake(tester);

    await tester.tap(find.text('Ничего не подавали — к ситуации'));
    await tester.pumpAndSettle();

    expect(stackOf(router).last, SituationRoute.name);
    expect(find.text('Дело · Дело о взыскании алиментов'), findsOneWidget);
  });

  testIntake('после S4.5 повторный вход открывает S4.5', (tester) async {
    server.failure = null;
    await drafts().save(
      const IntakeDraft(
        step: IntakeStep.submissions,
        completedSteps: {
          IntakeStep.status,
          IntakeStep.parties,
          IntakeStep.children,
          IntakeStep.writ,
          IntakeStep.enforcement,
          IntakeStep.debtor,
        },
        enforcement: EnforcementDraft(debtAmount: 100000, region: '77'),
      ),
    );
    final router = await pumpToIntake(tester);
    await tester.tap(find.text('Ничего не подавали — к ситуации'));
    await tester.pumpAndSettle();

    // Ушли на список дел и вошли в анкету снова. Роутом, а не «Новым
    // делом»: законченную анкету оно досылает и начинает чистую (D68).
    await router.navigate(const CasesRoute());
    await tester.pumpAndSettle();
    unawaited(router.push(IntakeFlowRoute()));
    await tester.pumpAndSettle();

    expect(intakeStepOf(tester), IntakeStep.submissions);
    expect(
      (await drafts().read())?.isCompleted(IntakeStep.submissions),
      isTrue,
    );
  });

  testIntake('дело удалено: диалог, «Понятно» — список дел, черновик стёрт', (
    tester,
  ) async {
    server.failure = const ServerFailure<ServerError>(
      model: ServerError(message: 'Case not found', code: 'case_not_found'),
      statusCode: 404,
    );
    await drafts().save(
      const IntakeDraft(
        step: IntakeStep.children,
        completedSteps: {IntakeStep.status, IntakeStep.parties},
        parties: PartiesDraft(creditorFullName: 'Иванова Мария Сергеевна'),
      ),
    );

    final router = await pumpToIntake(tester);

    // Повтор отправки на входе получил 404 `case_not_found`.
    expect(server.requests, greaterThan(0));
    expect(find.text('Дело удалено'), findsOneWidget);

    await tester.tap(find.text('Понятно'));
    await tester.pumpAndSettle();

    expect(stackOf(router), <String?>[CasesRoute.name]);
    expect(await drafts().read(), isNull);
  });

  testIntake(
    'стёртое на пройденном шаге и не подтверждённое «Дальше» в хранилище не попадает',
    (tester) async {
      await drafts().save(
        IntakeDraft(
          step: IntakeStep.writ,
          completedSteps: const {
            IntakeStep.status,
            IntakeStep.parties,
            IntakeStep.children,
          },
          parties: const PartiesDraft(
            creditorFullName: 'Иванова Мария Сергеевна',
            creditorAddress: 'Москва, ул. Тверская, д. 12',
            debtorFullName: 'Иванов Павел Андреевич',
            debtorAddressRegistration: 'Москва, ул. Ленина, д. 1',
          ),
          children: <ChildDraft>[
            ChildDraft(fullName: 'Артём', birthDate: DateTime(2018, 3, 2)),
          ],
        ),
      );
      await pumpToIntake(tester);

      // S4.3 → S4.2: стёрли ФИО ребёнка и ушли «назад» на S4.1.
      await tapBack(tester);
      await tester.enterText(find.text('Артём'), '');
      await tester.pump();
      await tapBack(tester);

      expect((await drafts().read())?.children.single.fullName, 'Артём');

      // «Дальше» на S4.1 пишет только стороны — дети остаются сохранёнными.
      await tester.tap(find.text('Дальше'));
      await tester.pumpAndSettle();

      final stored = await drafts().read();
      expect(stored?.children.single.fullName, 'Артём');
      expect(stored?.parties.creditorFullName, 'Иванова Мария Сергеевна');
      // Шаг 2 открылся снова — с введённым, а не с сохранённым.
      expect(find.text('Анкета · шаг 3 из 7'), findsOneWidget);
      expect(find.text('Артём'), findsNothing);
    },
  );

  group('Гость (D51)', () {
    setUp(() => stubSession(tokensService, isLive: false));

    testIntake('анкета и ситуация без единого запроса по делу', (tester) async {
      server.failure = null;
      await saveUpToSubmissions();
      final router = await pumpToIntake(tester);

      await tester.tap(find.text('Ничего не подавали — к ситуации'));
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[
        CasesRoute.name,
        IntakeFlowRoute.name,
        SituationRoute.name,
      ]);
      expect(find.text('Дело · Новое дело'), findsOneWidget);
      expect(server.requests, 0);
    });

    testIntake('вошёл — анкета уходит, в шапке S5 имя дела', (tester) async {
      server.failure = null;
      await saveUpToSubmissions();
      await pumpToIntake(tester);
      await tester.tap(find.text('Ничего не подавали — к ситуации'));
      await tester.pumpAndSettle();

      // Вход удался: `SessionOpener` зовёт слушателей.
      stubSession(tokensService, isLive: true);
      for (final listener in GetIt.instance<List<SessionOpenedListener>>()) {
        listener.onSessionOpened();
      }
      await tester.pumpAndSettle();

      expect(server.requests, 1);
      expect(find.text('Дело · Дело о взыскании алиментов'), findsOneWidget);
      final (_, sync) = (await drafts().readForSync())!;
      expect(sync.caseId, _CasesServer.caseId);
    });
  });
}
