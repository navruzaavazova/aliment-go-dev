import 'package:auth/auth.dart';
import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/usecases/verify_email_use_case.dart';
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

  setUpAll(() {
    registerFallbackValue(testEmail);
    registerFallbackValue(VerifyEmailParams(email: testEmail, code: ''));
  });

  setUp(() async => harness = await AuthHarness.setUp());
  tearDown(() => harness.dispose());

  const resend = 'Отправить код повторно';
  const invalid =
      'Код не подошёл. Проверьте последнее письмо — предыдущие коды уже '
      'не действуют';

  // Скрытое поле за ячейками — единственный `TextField` экрана.
  final otp = find.descendant(
    of: find.byType(OtpField),
    matching: find.byType(TextField),
  );

  AppButton confirm(WidgetTester tester) => tester.widget<AppButton>(
    find.descendant(
      of: find.byType(StickyActionBar),
      matching: find.byType(AppButton),
    ),
  );

  void stubVerify(Result<AppFailure, void> result) =>
      when(() => harness.mocks.verifyEmail(any()))
          .thenAnswer((_) async => result);

  void stubResend(Result<AppFailure, EmailSent> result) =>
      when(() => harness.mocks.resendCode(any()))
          .thenAnswer((_) async => result);

  /// Время ушло и тик пришёл — отсчёт на экране обновился.
  Future<void> elapse(WidgetTester tester, Duration duration) async {
    harness.mocks.clock.elapse(duration);
    // Кадр на событие тика и кадр на новый стейт.
    await tester.pump();
    await tester.pump(Duration.zero);
  }

  testWidgets('тексты S1.3 и выделенный адрес', (tester) async {
    await harness.pumpVerifyEmail(tester);

    expect(find.text('Регистрация'), findsOneWidget);
    expect(find.text('Введите код из письма'), findsOneWidget);
    expect(
      find.text(
        'Отправили шестизначный код на m.ivanova@mail.ru.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(find.text('Отправить снова можно через 00:42'), findsOneWidget);
    expect(find.text(resend), findsOneWidget);
    expect(tester.widget<TextLink>(find.byType(TextLink)).onTap, isNull);
  });

  testWidgets('поле кода: цифры, автозаполнение oneTimeCode', (tester) async {
    await harness.pumpVerifyEmail(tester);

    final field = tester.widget<TextField>(otp);

    expect(field.keyboardType, TextInputType.number);
    expect(field.autofillHints, <String>[AutofillHints.oneTimeCode]);
  });

  testWidgets('отсчёт идёт раз в секунду, в конце ссылка оживает', (
    tester,
  ) async {
    await harness.pumpVerifyEmail(tester);

    await elapse(tester, const Duration(seconds: 1));
    expect(find.text('Отправить снова можно через 00:41'), findsOneWidget);

    await elapse(tester, const Duration(seconds: 41));
    expect(find.textContaining('Отправить снова можно'), findsNothing);
    expect(tester.widget<TextLink>(find.byType(TextLink)).onTap, isNotNull);
  });

  testWidgets('«Подтвердить» выключена, пока цифр меньше шести', (
    tester,
  ) async {
    await harness.pumpVerifyEmail(tester);

    await tester.enterText(otp, '49153');
    await tester.pump();

    expect(confirm(tester).isEnabled, isFalse);
  });

  testWidgets('шестая цифра — проверка, верный код — S1.4', (tester) async {
    stubVerify(const Result.success(null));
    await harness.pumpVerifyEmail(tester);

    await tester.enterText(otp, '491533');
    await tester.pump();
    await tester.pump();

    verify(
      () => harness.mocks.verifyEmail(
        VerifyEmailParams(email: testEmail, code: '491533'),
      ),
    ).called(1);
    expect(harness.verifyRouter.createdCalls, 1);
  });

  testWidgets('S1.3-e во время отсчёта: ошибка и таймер (⏳ №22)', (
    tester,
  ) async {
    stubVerify(const Result.failure(CodeInvalidFailure(attemptsLeft: 3)));
    await harness.pumpVerifyEmail(tester);

    await tester.enterText(otp, '491533');
    await tester.pump();

    expect(find.text(invalid), findsOneWidget);
    expect(find.textContaining('Отправить снова можно'), findsOneWidget);
    expect(find.widgetWithText(AppButton, resend), findsNothing);
    expect(
      tester.widget<OtpField>(find.byType(OtpField)).state,
      FieldState.error,
    );
    expect(confirm(tester).isEnabled, isFalse);
  });

  testWidgets('S1.3-e после отсчёта: кнопка secondary sm46 по центру', (
    tester,
  ) async {
    stubVerify(const Result.failure(CodeInvalidFailure(attemptsLeft: 3)));
    await harness.pumpVerifyEmail(tester);
    await elapse(tester, const Duration(seconds: 42));

    await tester.enterText(otp, '491533');
    await tester.pump();

    final button = tester.widget<AppButton>(
      find.widgetWithText(AppButton, resend),
    );
    expect(button.variant, ButtonVariant.secondary);
    expect(button.size, ButtonSize.sm46);
    expect(button.expanded, isFalse);
    expect(
      tester.getSize(find.widgetWithText(AppButton, resend)).height,
      greaterThanOrEqualTo(AlgShapes.minTouch),
    );
  });

  testWidgets('новый код после ошибки — ячейки пустые, ошибки нет', (
    tester,
  ) async {
    stubVerify(const Result.failure(CodeInvalidFailure(attemptsLeft: 3)));
    stubResend(const Result.success(testEmailSent));
    await harness.pumpVerifyEmail(tester);
    await elapse(tester, const Duration(seconds: 42));
    await tester.enterText(otp, '491533');
    await tester.pump();

    await tester.tap(find.widgetWithText(AppButton, resend));
    await tester.pump();
    await tester.pump();

    expect(find.text(invalid), findsNothing);
    expect(tester.widget<TextField>(otp).controller?.text, isEmpty);
    expect(find.text('Отправить снова можно через 01:00'), findsOneWidget);
  });

  testWidgets('код устарел — свой текст', (tester) async {
    stubVerify(const Result.failure(CodeExpiredFailure()));
    await harness.pumpVerifyEmail(tester);

    await tester.enterText(otp, '111111');
    await tester.pump();

    expect(find.text('Код устарел. Запросите новый'), findsOneWidget);
  });

  testWidgets('блокировка: поле выключено, минуты с сервера, повтора нет', (
    tester,
  ) async {
    stubVerify(
      const Result.failure(
        CodeLockedFailure(retryAfter: Duration(minutes: 15)),
      ),
    );
    await harness.pumpVerifyEmail(tester);

    await tester.enterText(otp, '999999');
    await tester.pump();

    expect(
      find.text(
        'Слишком много попыток. Новый код можно запросить через 15 мин',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<OtpField>(find.byType(OtpField)).state,
      FieldState.disabled,
    );
    expect(tester.widget<TextField>(otp).controller?.text, isEmpty);
    expect(tester.widget<TextLink>(find.byType(TextLink)).onTap, isNull);
    expect(confirm(tester).isEnabled, isFalse);
  });

  testWidgets('письмо с новым кодом не ушло — диалог', (tester) async {
    stubResend(const Result.failure(MailUnavailableFailure()));
    await harness.pumpVerifyEmail(tester);
    await elapse(tester, const Duration(seconds: 42));

    await tester.tap(find.text(resend));
    await tester.pumpAndSettle();

    expect(find.text('Письмо не отправилось'), findsOneWidget);
    await tester.tap(find.text('Попробовать ещё раз'));
    await tester.pumpAndSettle();
    expect(harness.verifyRouter.mailChoices, <MailFailedChoice>[
      MailFailedChoice.retry,
    ]);
  });

  testWidgets('сеть при проверке — тост, «Подтвердить» — повторить', (
    tester,
  ) async {
    stubVerify(const Result.failure(NoConnectionFailure()));
    await harness.pumpVerifyEmail(tester);

    await tester.enterText(otp, '491533');
    await tester.pump();

    expect(find.text('Нет сети. Проверьте подключение'), findsOneWidget);
    expect(confirm(tester).isEnabled, isTrue);
    await tester.pump(Toast.displayDuration);
    await tester.pumpAndSettle();
  });

  testWidgets('сервер не ответил при повторе — тост-черновик', (tester) async {
    stubResend(const Result.failure(NetworkInfraFailure(statusCode: 500)));
    await harness.pumpVerifyEmail(tester);
    await elapse(tester, const Duration(seconds: 42));

    await tester.tap(find.text(resend));
    await tester.pump();

    expect(
      find.text('Не удалось отправить код. Попробуйте ещё раз'),
      findsOneWidget,
    );
    await tester.pump(Toast.displayDuration);
    await tester.pumpAndSettle();
  });

  testWidgets('«назад» — на предыдущий экран', (tester) async {
    await harness.pumpVerifyEmail(tester);

    await tester.tap(find.byType(IconCircleButton));

    expect(harness.verifyRouter.closeCalls, 1);
  });

  testWidgets('тач-зона «Отправить код повторно» — не меньше 48', (
    tester,
  ) async {
    await harness.pumpVerifyEmail(tester);

    expect(
      tester.getSize(find.byType(TextLink)).height,
      greaterThanOrEqualTo(AlgShapes.minTouch),
    );
  });

  for (final (String name, Size size) in <(String, Size)>[
    ('360 × 640', authNarrowSize),
    ('402 × 874', authSurfaceSize),
  ]) {
    testWidgets('$name и крупный шрифт — без overflow', (tester) async {
      stubVerify(const Result.failure(CodeInvalidFailure(attemptsLeft: 3)));
      await harness.pumpVerifyEmail(tester, surfaceSize: size, textScale: 1.3);
      await tester.enterText(otp, '491533');
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  }
}
