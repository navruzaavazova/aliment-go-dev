import 'package:bloc_test/bloc_test.dart';
import 'package:common_base/services.dart';
import 'package:common_base/utils.dart';
import 'package:debug_service/domain/entities/debug_config.dart';
import 'package:debug_service/domain/entities/server_presets.dart';
import 'package:debug_service/domain/services/app_restarter.dart';
import 'package:debug_service/domain/services/debug_config_storage.dart';
import 'package:debug_service/presentation/screen/bloc/debug_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockDebugConfigStorage extends Mock implements DebugConfigStorage {}

class _MockAppRestarter extends Mock implements AppRestarter {}

class _MockAppUrlLauncher extends Mock implements AppUrlLauncher {}

void main() {
  const presets = ServerPresets(
    dev: 'https://dev.api.alimentgo.example',
    prod: 'https://api.alimentgo.example',
  );

  late _MockDebugConfigStorage storage;
  late _MockAppRestarter restarter;
  late _MockAppUrlLauncher urlLauncher;

  setUpAll(() => registerFallbackValue(const DebugConfig()));

  setUp(() {
    storage = _MockDebugConfigStorage();
    restarter = _MockAppRestarter();
    urlLauncher = _MockAppUrlLauncher();

    when(storage.read).thenReturn(const DebugConfig());
    when(() => storage.save(any())).thenAnswer((_) async {});
    when(() => restarter.restart(keepSession: any(named: 'keepSession')))
        .thenAnswer((_) async {});
    when(() => urlLauncher.open(any())).thenAnswer((_) async => true);
  });

  DebugBloc buildBloc() => DebugBloc(
    storage: storage,
    restarter: restarter,
    presets: presets,
    flavor: Flavor.dev,
    urlLauncher: urlLauncher,
  );

  group('DebugBloc — начальное состояние', () {
    test('черновик равен сохранённому конфигу, применять нечего', () {
      when(storage.read).thenReturn(
        const DebugConfig(serverKind: ServerKind.prod, isProxyEnabled: true),
      );

      final state = buildBloc().state;

      expect(state.saved, state.draft);
      expect(state.canApply, isFalse);
      expect(state.currentBaseUrl, presets.prod);
    });

    test('сервер не выбран — текущий адрес по флейвору', () {
      expect(buildBloc().state.currentBaseUrl, presets.dev);
    });
  });

  group('DebugBloc — canApply', () {
    blocTest<DebugBloc, DebugState>(
      'смена окружения включает кнопку',
      build: buildBloc,
      act: (bloc) => bloc.add(const ServerKindSelectedEvent(ServerKind.prod)),
      verify: (bloc) {
        expect(bloc.state.draft.serverKind, ServerKind.prod);
        expect(bloc.state.saved.serverKind, isNull);
        expect(bloc.state.canApply, isTrue);
      },
    );

    blocTest<DebugBloc, DebugState>(
      'возврат к сохранённому значению выключает кнопку',
      setUp: () =>
          when(storage.read)
              .thenReturn(const DebugConfig(serverKind: ServerKind.dev)),
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const ServerKindSelectedEvent(ServerKind.prod))
        ..add(const ServerKindSelectedEvent(ServerKind.dev)),
      verify: (bloc) => expect(bloc.state.canApply, isFalse),
    );

    blocTest<DebugBloc, DebugState>(
      'custom без адреса — применять нечего, но и ошибки ещё нет',
      build: buildBloc,
      act: (bloc) => bloc.add(const ServerKindSelectedEvent(ServerKind.custom)),
      verify: (bloc) {
        expect(bloc.state.canApply, isFalse);
        expect(bloc.state.hasCustomUrlError, isFalse);
      },
    );

    blocTest<DebugBloc, DebugState>(
      'невалидный custom URL — ошибка, кнопка выключена',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const ServerKindSelectedEvent(ServerKind.custom))
        ..add(const CustomUrlChangedEvent('10.0.2.2:8000')),
      verify: (bloc) {
        expect(bloc.state.hasCustomUrlError, isTrue);
        expect(bloc.state.canApply, isFalse);
      },
    );

    blocTest<DebugBloc, DebugState>(
      'валидный custom URL включает кнопку',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const ServerKindSelectedEvent(ServerKind.custom))
        ..add(const CustomUrlChangedEvent('http://10.0.2.2:8000')),
      verify: (bloc) {
        expect(bloc.state.hasCustomUrlError, isFalse);
        expect(bloc.state.canApply, isTrue);
      },
    );

    blocTest<DebugBloc, DebugState>(
      'прокси с битым адресом — ошибка, кнопка выключена',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const ProxyToggledEvent(isEnabled: true))
        ..add(const ProxyAddressChangedEvent('127.0.0.1')),
      verify: (bloc) {
        expect(bloc.state.hasProxyAddressError, isTrue);
        expect(bloc.state.canApply, isFalse);
      },
    );

    blocTest<DebugBloc, DebugState>(
      'включённый прокси с дефолтным адресом применяется',
      build: buildBloc,
      act: (bloc) => bloc.add(const ProxyToggledEvent(isEnabled: true)),
      verify: (bloc) => expect(bloc.state.canApply, isTrue),
    );

    blocTest<DebugBloc, DebugState>(
      'выключенные моки попадают в черновик и дают применить',
      build: buildBloc,
      act: (bloc) => bloc.add(const MocksToggledEvent(isEnabled: false)),
      verify: (bloc) {
        expect(bloc.state.draft.useMocks, isFalse);
        // Сохранённый конфиг не тронут до «Применить»: без перезапуска
        // фичи всё ещё сидят на прежнем источнике данных.
        expect(bloc.state.saved.useMocks, isTrue);
        expect(bloc.state.canApply, isTrue);
      },
    );

    blocTest<DebugBloc, DebugState>(
      'скрытые демо-дела попадают в черновик и дают применить',
      build: buildBloc,
      act: (bloc) => bloc.add(const DemoCasesToggledEvent(isShown: false)),
      verify: (bloc) {
        expect(bloc.state.draft.showDemoCases, isFalse);
        expect(bloc.state.saved.showDemoCases, isTrue);
        expect(bloc.state.canApply, isTrue);
      },
    );
  });

  group('DebugBloc — применение', () {
    blocTest<DebugBloc, DebugState>(
      'сохраняет черновик и перезапускает — именно в таком порядке',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const ServerKindSelectedEvent(ServerKind.prod))
        ..add(const ApplyPressedEvent()),
      verify: (bloc) {
        verifyInOrder([
          () => storage.save(const DebugConfig(serverKind: ServerKind.prod)),
          // Сменился сервер — это другая база пользователей, сессию чистим.
          () => restarter.restart(),
        ]);
        expect(bloc.state.isRestarting, isTrue);
        // Спиннер показан — повторное нажатие уже недоступно.
        expect(bloc.state.canApply, isFalse);
      },
    );

    blocTest<DebugBloc, DebugState>(
      'дабл-тап по кнопке даёт один рестарт',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const ServerKindSelectedEvent(ServerKind.prod))
        ..add(const ApplyPressedEvent())
        ..add(const ApplyPressedEvent()),
      verify: (_) {
        verify(() => storage.save(any())).called(1);
        verify(() => restarter.restart(keepSession: any(named: 'keepSession')))
            .called(1);
      },
    );

    blocTest<DebugBloc, DebugState>(
      'без изменений — ни сохранения, ни рестарта',
      build: buildBloc,
      act: (bloc) => bloc.add(const ApplyPressedEvent()),
      expect: () => const <DebugState>[],
      verify: (_) {
        verifyNever(() => storage.save(any()));
        verifyNever(
          () => restarter.restart(keepSession: any(named: 'keepSession')),
        );
      },
    );

    blocTest<DebugBloc, DebugState>(
      'невалидный черновик не применяется',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const ServerKindSelectedEvent(ServerKind.custom))
        ..add(const CustomUrlChangedEvent('мусор'))
        ..add(const ApplyPressedEvent()),
      verify: (_) {
        verifyNever(() => storage.save(any()));
        verifyNever(
          () => restarter.restart(keepSession: any(named: 'keepSession')),
        );
      },
    );
  });

  group('DebugBloc — сессия при рестарте', () {
    blocTest<DebugBloc, DebugState>(
      'сервер тот же (демо-дела) — сессия остаётся, входить заново не надо',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const DemoCasesToggledEvent(isShown: false))
        ..add(const ApplyPressedEvent()),
      verify: (_) {
        verify(() => restarter.restart(keepSession: true)).called(1);
      },
    );

    blocTest<DebugBloc, DebugState>(
      'выбран тот же адрес, что был по флейвору, — сервер не сменился',
      build: buildBloc,
      // Флейвор dev, сервер не выбирали: явный выбор dev — тот же адрес.
      act: (bloc) => bloc
        ..add(const ServerKindSelectedEvent(ServerKind.dev))
        ..add(const ApplyPressedEvent()),
      verify: (_) {
        verify(() => restarter.restart(keepSession: true)).called(1);
      },
    );

    blocTest<DebugBloc, DebugState>(
      'сменился сервер — сессия чистится',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const ServerKindSelectedEvent(ServerKind.prod))
        ..add(const DemoCasesToggledEvent(isShown: false))
        ..add(const ApplyPressedEvent()),
      verify: (_) {
        verify(() => restarter.restart()).called(1);
      },
    );
  });

  group('DebugBloc — сертификат Charles', () {
    blocTest<DebugBloc, DebugState>(
      'открывает инструкцию, состояние не трогает',
      build: buildBloc,
      act: (bloc) => bloc.add(const CharlesCertPressedEvent()),
      expect: () => const <DebugState>[],
      verify: (_) =>
          verify(() => urlLauncher.open(DebugBloc.charlesCertUrl)).called(1),
    );
  });
}
