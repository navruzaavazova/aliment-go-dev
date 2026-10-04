# План реализации — AG-0018

## Подход

Контракт, API и `alimony_core` не меняются: `createTurn` с `message` уже описывает «Ситуация
изменилась». Три входа S8 («Ситуация изменилась» на S8 и S8-wait, «Это не так» у допущения,
«Изменить ответ» на S8-stop) ведут в одну команду `PlanEditSituationCommand` и открывают S5
**поверх S8** — «назад» с S5 возвращает на S8. Предзаполнение собирает блок S5 на входе:
черновик дела, иначе `facts.situation.text`, плюс строка «Неверно: {допущение}» для «Это не так».
Дальше — обычный ход AG-0011…0014; выходы S5 → S6 и «назад» с новой S8 → S3 уже заменяют стек.

Решения, согласованные на планировании:

| Вопрос | Решение | Почему / отвергнуто |
|---|---|---|
| Где префикс «Неверно: » | константа в домене `situation`, рядом с `composeSituationMessage` | прецедент D49: формулировки чипсов — данные хода для модели (`SituationHint.phrase`), а не текст экрана. ARB (предложение анализа) — отвергнуто: строку собирал бы view, а `message` зависел бы от локали. Формулировка — ⏳ Q45 |
| Пишется ли предзаполнение в черновик | нет, только после первого ввода (`_isDraftDirty` на входе не взводится) | ушли «назад» без ввода — сохранять нечего, текст соберётся заново; иначе «Это не так» → «назад» → «Это не так» по другому допущению копило бы строки |
| Повторная строка «Неверно: X» | не дописывается, если ровно такая уже есть в тексте | предложение аналитика: черновик после «назад» уже содержит строку |
| «Изменить ответ» на S8-stop | как остальные входы: S5 поверх S8, «назад» — на S8-stop | одно поведение на все входы; пересматривает `replaceAll [список, S3, S5]` из AG-0015 |

## Шаги

1. **`situation` · домен — строка опровержения.**
   Новый файл рядом с `modules/situation/lib/domain/situation_message.dart` (или в нём):
   `String appendAssumptionCorrection(String text, String assumption)`.
   - префикс `Неверно: ` — константа с doc-комментарием «данные хода, не ARB (D49), ⏳ Q45»;
   - строка — `'Неверно: ${assumption.trim()}'`;
   - текст уже содержит эту строку → текст без изменений;
   - `text.trimRight()` пуст → только строка;
   - иначе `'${text.trimRight()}\n\n$line'`.

   Unit-тест `test/domain/situation_correction_test.dart` (или в `situation_message_test.dart`):
   пустой, обычный, с хвостовыми переводами строк, дубль, разные допущения подряд.

2. **`situation` · presentation — предзаполнение и уборка «Прошлой ситуации».**
   - `SituationArgs.existing({caseId, caseTitle, previousText, disputedAssumption})`; doc-комментарий:
     вход с S8 (три кнопки), поле предзаполнено; `pending` не меняется.
   - `SituationBloc`: `previousText` и `disputedAssumption` берёт из args в поля блока (в состояние
     не кладёт). `_onStarted` после чтения черновика:
     - пользователь уже печатает (`state.text.isNotEmpty`) — как сейчас, его ввод важнее;
     - база — непустой черновик (текст и чипсы), иначе `previousText ?? ''` без чипсов;
     - есть `disputedAssumption` → `appendAssumptionCorrection(base, assumption)`;
     - `emit(editing, text, hints)`, текст не пуст → `SituationSetTextCommand` (курсор в конце уже
       ставит view); `_isDraftDirty` остаётся `false`.
   - Удалить: `SituationPreviousInsertedEvent`, `_onPreviousInserted`, `SituationState.previousText`
     и `showsPrevious`, кнопку во `situation_view.dart`, ключ `situationPrevious` в
     `packages/common_base/lib/localization/app_ru.arb` (+ перегенерация l10n).
   - Комментарий `SituationLimits.fitsField`: «сверх — только подставленный текст (прошлая ситуация,
     строка «Неверно»)».
   - Тесты (`situation_bloc_test.dart`, `situation_view_test.dart`, `situation_harness.dart`):
     черновик важнее прошлого текста; прошлый текст без черновика; строка к черновику, к прошлому
     тексту и в пустое поле; дубль не дописывается; закрытие без ввода черновик не пишет; ввод после
     предзаполнения — пишет; > 2000 → `canSubmit == false`; во view курсор в конце, «Прошлой
     ситуации» нет.
   - Golden (`situation_golden_test.dart`, светлая тема, D48): удалить `situation_previous.png`,
     добавить `situation_correction` — прошлый текст + пустая строка + «Неверно: …».

3. **`plan` · домен — прошлый текст в данных плана.**
   `PlanScreenData.situationText` (`String?`, в `props`); `PlanGrouping.build` берёт его из
   `facts.situation?.text` — `facts` туда уже передаются, новой зависимости нет. Тест в
   `plan_grouping_test.dart`, фикстура — `test/support/plan_fixture.dart`.

4. **`plan` · presentation — три входа, одна команда.**
   - `plan_event.dart`: удалить `PlanStubTapped` и `PlanStubAction`; добавить
     `PlanSituationChangedTapped` (S8, S8-wait) и `PlanAssumptionWrongTapped(String assumption)`;
     `PlanEditAnswerTapped` остаётся.
   - `plan_bloc.dart`: один приватный `_editSituation({String? assumption})` — источник `state.data`
     (план) или `state.stop` (стоп); нет ни того ни другого — ничего. Эмитит
     `PlanEditSituationCommand(caseTitle, previousText, disputedAssumption)`. Из doc-комментария
     класса убрать пункт про заглушки; `_logger` остаётся (скачивание).
   - `plan_command.dart`: `PlanEditSituationCommand` + `disputedAssumption`.
   - `router/plan_router.dart`: `editSituation(context, {caseTitle, previousText, disputedAssumption})`,
     doc — три входа, S5 поверх S8.
   - `plan_view.dart`: «Это не так» → `PlanAssumptionWrongTapped(assumption)`, обе «Ситуация
     изменилась» в `_PlanActions` → `PlanSituationChangedTapped`; убрать «заглушка» из комментариев.
   - Тесты: `plan_bloc_test.dart` — три события → команда с нужными полями (вместо теста заглушки);
     `plan_view_test.dart` — тап по каждой кнопке → `router.editSituation` с аргументами
     (`plan_harness.dart`). Существующие golden S8 не должны поменяться.

5. **`navigation` — S5 поверх S8.**
   - `router_impls/plan_router_impl.dart`: `editSituation` → `context.router.root.push(SituationRoute(
     args: SituationArgs.existing(...)))` вместо `replaceAll`; обновить doc-комментарий класса и метода.
   - `test/routes/plan_flow_test.dart`: ready → «Ситуация изменилась» → стек
     `[Cases, Plan, Situation]`, «назад» → S8; wait — то же; stop → «Изменить ответ» → то же
     (переписать текущий тест «S5 поверх дела»); «Это не так» → `args.disputedAssumption`;
     S5 → «Разобрать» → `[Cases, Turn]` (если уже покрыто — не дублировать).

6. **Mockoon — новая версия плана.**
   - `mockoon/alimentgo_mock.json`: `GET api/v1/cases/:case_id/turns/mock-ready-v2` — как
     `mock-ready` (три `processing` по `request_number`, затем `ready`), план `version: 2`,
     `created_at` — `now`, другое резюме, без допущения «Исходим из того, что должник не работает
     официально.».
   - `POST api/v1/cases/:case_id/turns`: ответ 202 `turn_id: mock-ready-v2` по правилу «`message`
     содержит `Неверно:`» — после сценариев-ключевых слов, перед «Ход принят». На устройстве видно,
     что строка дошла до сервера.
   - `docs/install.md`: строка в таблице сценариев и в перечне ходов.

7. **Документация.**
   - `docs/decisions.md` — **D58 «Возврат с S8 в разбор»**: предзаполнение (черновик > `situation.text`,
     курсор в конце, «Прошлая ситуация» убрана — закрывает Q30); «Это не так» — строка «Неверно:
     {допущение}» в тексте поля и в `message`, без правки контракта; префикс в домене (как D49);
     дубль не дописывается; предзаполнение не пишет черновик до ввода; S5 поверх S8 на всех трёх
     входах (пересматривает стек AG-0015 для stop); версии плана создаёт бэкенд (architecture §7.1).
     Отвергнуто: плашка с допущением над полем, поле в `TurnRequest` / правка контракта, ARB для
     префикса, резерв длины под строку.
   - `docs/open-questions.md`: Q30 → `✅ D58`; новые **Q45** — формулировка «Неверно: {допущение}»
     (продукт), **Q46** — показывать ли на новой S8, что изменилось относительно прошлой версии
     (продукт + дизайн, SPEC §5.4).
   - `docs/design-documentation.md`: строка S5 — входы с S8, предзаполнение, строка «Неверно»,
     «назад» → S8, без «Прошлой ситуации» и ⏳ Q30; строка S8 — «Ситуация изменилась» и «Это не так»
     больше не заглушки, ✅ AG-0018.
   - `docs/followups.md` — **§14 «Возврат с S8: что отложено в AG-0018»**: строка [ФОРМАТ] про
     «Неверно:» в `PromptBuilder` и golden-кейс харнесса с опровержением допущения; рост текста к 2000
     от хода к ходу; старые опровержения навсегда в `situation.text`; история версий S10
     (`listTurns` — `draft`); вход с S3 и «устарел» — ссылка на §13.
   - `CLAUDE.md`: в строке прогресса — AG-0018 (возврат с S8 в разбор, D58); D1–D58, Q1–Q46.

8. **Проверка.** `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные (известные
   падающие golden `auth` — дрейф рендеринга, не трогаем); прогон на Mockoon (`FLAVOR=dev`) по
   критериям ниже.

## Модель

- Что уходит в модель: ничего нового сверх `message` — строка «Неверно: …» его часть; `message`
  уже `x-pii: true`, в логи prod не пишется. Текст допущения — свободный текст модели, новых ПДн
  не несёт.
- `Pseudonymizer` — на бэкенде, в задаче не трогается. `TurnValidator` — без изменений: повторная
  выдача поданного не ограничивается (решение анализа).
- `PromptBuilder` и харнесса ещё нет: строка [ФОРМАТ] («строки „Неверно: …“ — поправка пользователя
  к допущению прошлого плана») и golden-кейс с опровержением — followups §14.

## Затрагиваемые модули и файлы

- `modules/situation`: `domain/situation_message.dart` (или новый файл рядом),
  `domain/entities/situation_limits.dart`, `presentation/situation_args.dart`,
  `presentation/bloc/situation_{bloc,event,state}.dart`, `presentation/situation_view.dart`, тесты
  и golden.
- `modules/plan`: `domain/entities/plan_screen_data.dart`, `domain/plan_grouping.dart`,
  `presentation/bloc/plan_{bloc,event,command}.dart`, `presentation/plan_view.dart`,
  `router/plan_router.dart`, тесты и фикстуры.
- `modules/navigation`: `router_impls/plan_router_impl.dart`, `test/routes/plan_flow_test.dart`.
- `packages/common_base/lib/localization/app_ru.arb` (удаление `situationPrevious`) + сгенерированные
  файлы l10n.
- `mockoon/alimentgo_mock.json`.
- `docs/decisions.md`, `docs/open-questions.md`, `docs/design-documentation.md`, `docs/followups.md`,
  `docs/install.md`, `CLAUDE.md`.

## Вне scope

- Вход «Ситуация изменилась» с S3, пометка «план устарел» на S8/S3, `GET /plan` — задача S3.
- История версий плана S10 (`listTurns` — `draft`).
- Сравнение версий на новой S8 (⏳ Q46).
- Ограничение повторной выдачи поданного документа — не ставим.
- Правка контракта, `alimony_core`, `TurnValidator`, `PromptBuilder`, харнесс.

## Риски и запасные варианты

- **Модель может не понять «Неверно:» как опровержение** и вернуть то же допущение. На Mockoon не
  проверить; закрывается строкой [ФОРМАТ] и кейсом харнесса (followups §14). Формат строки меняется
  в одной константе.
- **Текст растёт от хода к ходу** и упирается в 2000 — кнопка выключена, счётчик красный, человек
  сокращает сам; лимиты D49 не трогаем.
- **Строку «Неверно» можно стереть** — поправка пропадёт; принято в анализе.
- **`request_number` в Mockoon общий на окружение:** повторный прогон `mock-ready-v2` отдаёт `ready`
  сразу, без стадий S6 — проверке не мешает, при нужде — перезапуск Mockoon.
- **S8 под S5 живёт в стеке** (блок, данные плана) — снимается при `replaceAll` на S6; цена — память
  одного экрана.

## Критерии готовности

- «Ситуация изменилась» на S8 и S8-wait, «Это не так», «Изменить ответ» на S8-stop открывают S5
  поверх S8: шапка «Дело · {Case.title}», в поле черновик или прошлый текст, курсор в конце.
- «Это не так» дописывает пустую строку и «Неверно: {допущение}»; повторно по тому же допущению
  строка не дублируется; > 2000 — кнопка выключена, счётчик красный.
- Предзаполнение без ввода черновик не создаёт; ввод — сохраняется, «назад» с S5 → прежняя S8.
- «Разобрать» → S6 → (S7)* → новая S8; «назад» с неё → S3, старой S8, S5, S6, S7 в стеке нет.
- «Прошлой ситуации» нет ни в коде, ни в ARB, ни в golden; заглушки `PlanStubAction` удалены.
- Mockoon: «Это не так» → «Разобрать» приходит на `mock-ready-v2` (`version: 2`).
- Тесты из шагов 1–5 есть и зелёные; `melos run analyze` и `melos run test` чисты.
- D58, Q30 ✅, Q45, Q46, design-documentation, followups §14, install.md, CLAUDE.md обновлены.
