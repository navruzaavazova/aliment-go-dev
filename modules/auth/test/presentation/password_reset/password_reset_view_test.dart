import 'package:auth/auth.dart';
import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/failures/auth_failure.dart';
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

  setUpAll(() => registerFallbackValue(testEmail));

  setUp(() async => harness = await AuthHarness.setUp());
  tearDown(() => harness.dispose());

  const submit = 'Отправить ссылку';

  final send = find.descendant(
    of: find.byType(StickyActionBar),
    matching: find.text(submit),
  );

  AppButton sendButton(WidgetTester tester) => tester.widget<AppButton>(
    find.descendant(
      of: find.byType(StickyActionBar),
      matching: find.byType(AppButton),
    ),
  );

  void stubReset(Result<AppFailure, EmailSent> result) =>
      when(() => harness.mocks.requestReset(any()))
          .thenAnswer((_) async => result);

  testWidgets('тексты S1.5 и почта с входа', (tester) async {
    await harness.pumpPasswordReset(tester);

    expect(find.text('Восстановление'), findsOneWidget);
    expect(find.text('Вход по ссылке из письма'), findsOneWidget);
    expect(find.text('Восстановить пароль'), findsOneWidget);
    expect(
      find.text(
        'Пришлём ссылку для нового пароля. Ссылка действует час и '
        'открывается один раз.',
      ),
      findsOneWidget,
    );
    expect(find.text('m.ivanova@mail.ru'), findsOneWidget);
    expect(sendButton(tester).isEnabled, isTrue);
  });

  testWidgets('пустая почта — кнопка выключена', (tester) async {
    await harness.pumpPasswordReset(tester, email: '');

    expect(sendButton(tester).isEnabled, isFalse);
  });

  testWidgets('ссылка ушла — S1.5-ok с адресом, «Перейти ко входу»', (
    tester,
  ) async {
    stubReset(const Result.success(testEmailSent));
    await harness.pumpPasswordReset(tester);

    await tester.tap(send);
    await tester.pumpAndSettle();

    expect(find.text('Ссылка отправлена'), findsOneWidget);
    expect(
      find.text(
        'Письмо ушло на m.ivanova@mail.ru. Ссылка действует час. '
        'Не пришло за пять минут — проверьте «Спам».',
      ),
      findsOneWidget,
    );
    expect(harness.resetRouter.sentEmails, <String>['m.ivanova@mail.ru']);

    await tester.tap(find.text('Перейти ко входу'));
    await tester.pumpAndSettle();
    expect(find.byType(ConfirmDialog), findsNothing);
  });

  testWidgets('почта не приняла — S1.5-err, «ещё раз» — фокус в поле', (
    tester,
  ) async {
    stubReset(const Result.failure(MailUnavailableFailure()));
    await harness.pumpPasswordReset(tester);

    await tester.tap(send);
    await tester.pumpAndSettle();

    expect(find.text('Письмо не отправилось'), findsOneWidget);
    expect(
      find.text(
        'Сервис почты не ответил. Аккаунт в порядке — попробуйте ещё раз '
        'через минуту.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Попробовать ещё раз'));
    await tester.pumpAndSettle();

    expect(find.byType(ConfirmDialog), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus,
      isTrue,
    );
  });

  testWidgets('S1.5-err: «Вернуться ко входу» — выбор уходит роутеру', (
    tester,
  ) async {
    stubReset(const Result.failure(MailUnavailableFailure()));
    await harness.pumpPasswordReset(tester);
    await tester.tap(send);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Вернуться ко входу'));
    await tester.pumpAndSettle();

    expect(harness.resetRouter.mailChoices, <MailFailedChoice>[
      MailFailedChoice.backToLogin,
    ]);
  });

  testWidgets('слишком часто — кнопка выключена и отсчёт под ней', (
    tester,
  ) async {
    stubReset(
      const Result.failure(
        RateLimitedFailure(retryAfter: Duration(seconds: 37)),
      ),
    );
    await harness.pumpPasswordReset(tester);

    await tester.tap(send);
    await tester.pump();

    expect(sendButton(tester).isEnabled, isFalse);
    expect(find.text('Отправить снова можно через 00:37'), findsOneWidget);
  });

  testWidgets('нет сети — тост, не диалог (⏳ №34)', (tester) async {
    stubReset(const Result.failure(NoConnectionFailure()));
    await harness.pumpPasswordReset(tester);

    await tester.tap(send);
    await tester.pump();

    expect(find.text('Нет сети. Проверьте подключение'), findsOneWidget);
    expect(find.byType(ConfirmDialog), findsNothing);
    await tester.pump(Toast.displayDuration);
    await tester.pumpAndSettle();
  });

  testWidgets('адрес не распознан — ошибка по нажатию', (tester) async {
    await harness.pumpPasswordReset(tester, email: 'm.ivanova');

    await tester.tap(send);
    await tester.pump();

    expect(
      find.text('Проверьте адрес: в нём нет символа @ или домена'),
      findsOneWidget,
    );
  });

  testWidgets('«назад» — на вход', (tester) async {
    await harness.pumpPasswordReset(tester);

    await tester.tap(find.byType(IconCircleButton));

    expect(harness.resetRouter.closeCalls, 1);
  });

  testWidgets('360 × 640 и крупный шрифт — без overflow, диалог тоже', (
    tester,
  ) async {
    stubReset(const Result.failure(MailUnavailableFailure()));
    await harness.pumpPasswordReset(
      tester,
      surfaceSize: authNarrowSize,
      textScale: 1.3,
    );
    await tester.tap(send);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Вернуться ко входу').hitTestable(), findsOneWidget);
  });
}
