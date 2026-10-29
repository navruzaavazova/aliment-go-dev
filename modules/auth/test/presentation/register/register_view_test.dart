import 'package:auth/auth.dart';
import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/usecases/register_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/auth_harness.dart';
import '../../support/fixtures.dart';
import '../../support/pump_auth.dart';

void main() {
  late AuthHarness harness;

  setUpAll(
    () => registerFallbackValue(
      RegisterParams(email: testEmail, password: testPassword),
    ),
  );

  setUp(() async => harness = await AuthHarness.setUp());
  tearDown(() => harness.dispose());

  const submit = 'Создать аккаунт';
  const policy = 'Согласен с политикой и обработкой данных';

  Finder field(String label) => find.widgetWithText(AppTextField, label);

  TextField input(WidgetTester tester, String label) =>
      tester.widget<TextField>(
        find.descendant(of: field(label), matching: find.byType(TextField)),
      );

  AppButton submitButton(WidgetTester tester) => tester.widget<AppButton>(
    find.descendant(
      of: find.byType(StickyActionBar),
      matching: find.byType(AppButton),
    ),
  );

  final submitFinder = find.descendant(
    of: find.byType(StickyActionBar),
    matching: find.text(submit),
  );

  StatusPill pill(WidgetTester tester, String label) =>
      tester.widget<StatusPill>(find.widgetWithText(StatusPill, label));

  void stubRegister(Result<AppFailure, EmailSent> result) =>
      when(() => harness.mocks.register(any())).thenAnswer((_) async => result);

  Future<void> fill(WidgetTester tester) async {
    await tester.enterText(field('E-mail'), 'm.ivanova@mail.ru');
    await tester.enterText(field('Пароль'), testPassword.value);
    await tester.tap(find.text(policy));
    await tester.pump();
  }

  testWidgets('тексты S1.2 — из пакета дизайна', (tester) async {
    await harness.pumpRegister(tester);

    expect(find.text('Регистрация'), findsOneWidget);
    expect(find.text('Шаг 1 · почта и пароль'), findsOneWidget);
    expect(find.text(submit), findsNWidgets(2));
    expect(
      find.text(
        'Понадобится только почта. Имя, адрес и данные дела спросим позже — '
        'в анкете.',
      ),
      findsOneWidget,
    );
    expect(find.text(policy), findsOneWidget);
    expect(
      find.text(
        'Почта нужна для входа и уведомлений о сроках. Рассылок не будет.',
      ),
      findsOneWidget,
    );
    expect(find.text('Уже есть аккаунт? Войти'), findsOneWidget);
  });

  testWidgets('ссылка в отметке открывает политику, отметка не меняется', (
    tester,
  ) async {
    await harness.pumpRegister(tester);

    await tester.tapOnText(find.textRange.ofSubstring('политикой'));
    await tester.pump();

    expect(harness.registerRouter.policyCalls, 1);
    expect(
      tester.widget<ChecklistRow>(find.byType(ChecklistRow)).checked,
      isFalse,
    );
  });

  testWidgets('правила видны до ввода и все нейтральные', (tester) async {
    await harness.pumpRegister(tester);

    for (final label in <String>[
      'ОТ 8 СИМВОЛОВ',
      'ЕСТЬ ЦИФРА',
      'ЖЕЛАТЕЛЬНО — ЗАГЛАВНАЯ',
    ]) {
      expect(pill(tester, label).tone, AlgStatusTone.inProgress);
      expect(pill(tester, label).icon, isNull);
    }
  });

  testWidgets('правила выполняются по мере ввода, красного нет', (
    tester,
  ) async {
    await harness.pumpRegister(tester);

    await tester.enterText(field('Пароль'), 'пароль12');
    await tester.pump();

    expect(pill(tester, 'ОТ 8 СИМВОЛОВ').tone, AlgStatusTone.done);
    expect(pill(tester, 'ЕСТЬ ЦИФРА').tone, AlgStatusTone.done);
    expect(
      pill(tester, 'ЖЕЛАТЕЛЬНО — ЗАГЛАВНАЯ').tone,
      AlgStatusTone.inProgress,
    );
    expect(pill(tester, 'ЖЕЛАТЕЛЬНО — ЗАГЛАВНАЯ').icon, isNull);
  });

  testWidgets('пароль длиннее предела — ошибка под полем, кнопку не дают', (
    tester,
  ) async {
    const tooLongError = 'Пароль длиннее 128 символов. Сократите его';
    // 129 и 128 символов: предел контракта — по символам, не по UTF-16.
    final tooLong = 'Пароль1${'я' * 122}';
    final atLimit = 'Пароль1${'я' * 121}';

    await harness.pumpRegister(tester);

    await tester.enterText(field('E-mail'), 'm.ivanova@mail.ru');
    await tester.enterText(field('Пароль'), tooLong);
    await tester.tap(find.text(policy));
    await tester.pump();

    expect(find.text(tooLongError), findsOneWidget);
    expect(submitButton(tester).isEnabled, isFalse);
    // Введённое не режем: иначе из менеджера паролей приедет чужой пароль.
    expect(input(tester, 'Пароль').controller?.text, tooLong);

    await tester.enterText(field('Пароль'), atLimit);
    await tester.pump();

    expect(find.text(tooLongError), findsNothing);
    expect(submitButton(tester).isEnabled, isTrue);
  });

  testWidgets('кнопка — только при почте, правилах и согласии', (tester) async {
    await harness.pumpRegister(tester);
    expect(submitButton(tester).isEnabled, isFalse);

    await tester.enterText(field('E-mail'), 'm.ivanova@mail.ru');
    await tester.enterText(field('Пароль'), testPassword.value);
    await tester.pump();
    expect(submitButton(tester).isEnabled, isFalse);

    await tester.tap(find.text(policy));
    await tester.pump();
    expect(submitButton(tester).isEnabled, isTrue);
  });

  testWidgets('пароль — новый: автозаполнение newPassword', (tester) async {
    await harness.pumpRegister(tester);

    expect(input(tester, 'Пароль').autofillHints, <String>[
      AutofillHints.newPassword,
    ]);
    expect(input(tester, 'Пароль').obscureText, isTrue);
  });

  testWidgets('почта из черновика — в поле', (tester) async {
    when(() => harness.mocks.readDraft(any()))
        .thenAnswer((_) async => Result<AppFailure, Email?>.success(testEmail));

    await harness.pumpRegister(tester);
    await tester.pump();

    expect(input(tester, 'E-mail').controller?.text, 'm.ivanova@mail.ru');
  });

  testWidgets('ушли из поля с нераспознанным адресом — ошибка', (tester) async {
    await harness.pumpRegister(tester);

    await tester.enterText(field('E-mail'), 'm.ivanova');
    await tester.tap(find.byType(TextField).last);
    await tester.pump();

    expect(
      find.text('Проверьте адрес: в нём нет символа @ или домена'),
      findsOneWidget,
    );
  });

  testWidgets('код ушёл — S1.3', (tester) async {
    stubRegister(const Result.success(testEmailSent));
    await harness.pumpRegister(tester);
    await fill(tester);

    await tester.tap(submitFinder);
    await tester.pump();

    expect(harness.registerRouter.verifyArgs, <VerifyEmailArgs>[
      VerifyEmailArgs(
        email: testEmail,
        resendAfter: const Duration(seconds: 60),
      ),
    ]);
  });

  testWidgets('почта занята — ошибка на поле, кнопка гаснет до правки', (
    tester,
  ) async {
    stubRegister(const Result.failure(EmailTakenFailure()));
    await harness.pumpRegister(tester);
    await fill(tester);

    await tester.tap(submitFinder);
    await tester.pump();

    expect(
      find.text(
        'На эту почту уже есть аккаунт. Войдите или восстановите пароль',
      ),
      findsOneWidget,
    );
    expect(submitButton(tester).isEnabled, isFalse);
  });

  testWidgets('сервер не ответил — тост-черновик', (tester) async {
    stubRegister(const Result.failure(NetworkInfraFailure(statusCode: 500)));
    await harness.pumpRegister(tester);
    await fill(tester);

    await tester.tap(submitFinder);
    await tester.pump();

    expect(
      find.text('Не удалось создать аккаунт. Попробуйте ещё раз'),
      findsOneWidget,
    );
    await tester.pump(Toast.displayDuration);
    await tester.pumpAndSettle();
  });

  testWidgets('письмо не ушло — диалог', (tester) async {
    stubRegister(const Result.failure(MailUnavailableFailure()));
    await harness.pumpRegister(tester);
    await fill(tester);

    await tester.tap(submitFinder);
    await tester.pumpAndSettle();

    expect(find.text('Письмо не отправилось'), findsOneWidget);
    await tester.tap(find.text('Вернуться ко входу'));
    await tester.pumpAndSettle();

    expect(harness.registerRouter.mailChoices, <MailFailedChoice>[
      MailFailedChoice.backToLogin,
    ]);
  });

  testWidgets('«назад» — закрыть, «Уже есть аккаунт? Войти» — на вход', (
    tester,
  ) async {
    await harness.pumpRegister(tester);

    await tester.tap(find.byType(IconCircleButton));
    await tester.tap(find.byType(LinkedText));

    expect(harness.registerRouter.closeCalls, 1);
    expect(harness.registerRouter.loginCalls, 1);
  });

  for (final (String name, Size size) in <(String, Size)>[
    ('360 × 640', authNarrowSize),
    ('402 × 874', authSurfaceSize),
  ]) {
    testWidgets('$name и крупный шрифт — без overflow', (tester) async {
      await harness.pumpRegister(tester, surfaceSize: size, textScale: 1.3);

      expect(tester.takeException(), isNull);
    });
  }
}
