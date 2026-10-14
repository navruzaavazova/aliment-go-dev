# Ревью — AG-0026

## Вердикт
Нужны исправления. Функциональность по плану сделана, слои и запреты соблюдены. Блокирует переснятый с overflow
снимок `feedback` кита: тест падает, снимок обрезан. Важное — ошибка 422 по реквизитам ответа не видна пользователю.

## Замечания
### Критичные (блокируют)
- [x] `modules/ui_kit/test/feedback/feedback_golden_test.dart:15`, `:30` — после добавления образца `OptionSheet`
  `FeedbackSection` не влезает в `surfaceSize` 390×3660 / 390×4560: `RenderFlex overflowed by 290 / 343 pixels`
  (`gallery_section.dart:19`). Оба кейса (`light`, `textScale 1.3`) падают, а `feedback_light.png` /
  `feedback_large_text.png` пересняты со штриховкой overflow: `EmptyKind.search` «Ничего не нашли», offline,
  `StepProgress`, `Spinner` обрезаны. Утверждение dev-notes «ui_kit — тот же набор, что на staging, кроме
  переснятого `feedback`» неверно: `feedback` теперь падает из-за задачи. Фикс — поднять высоту на ~300–350 px,
  переснять, убедиться, что тест зелёный.

### Важные
- [x] `modules/intake/lib/presentation/submission_form/bloc/submission_form_bloc.dart:339` +
  `submission_form_view.dart:557` — `422` по `response_doc_kind`, `response_essence`, `response_essence_text`
  маппится в поле формы (`IntakeError.rejected` + прокрутка, тоста нет — `:283` только при пустом `rejected`),
  но `_ResponseDetails` не выводит `errorOf` ни у чипов, ни у `PickerField`, ни у `AppTextArea`. Сценарий:
  бэкенд отклонил суть ответа → форма прокрутилась и молчит, «Сохранить» ничего не делает. Фикс — показать ошибку
  у полей (`IntakeBlockError` под чипами, `helperText` у `AppTextArea`, ошибка у `PickerField`) либо убрать эти
  пути из маппинга, чтобы сработал тост.

### Незначительные
- [x] `modules/intake/lib/presentation/submission_form/submission_form_view.dart:274` — при «Ответа пока нет»
  `_ResponseDetails` — пустая `Column`, но `IntakeStepBody.divider` добавляет перед ней лишний `screenGap` внизу
  формы. Рисовать блок при `form.showsResponseNumber`.
- [x] `modules/documents/lib/presentation/widgets/document_fields_form.dart:184` vs
  `modules/documents/lib/domain/document_fields.dart:27` — `text` с `max_length` режет
  `LengthLimitingTextInputFormatter` (графемы), а `check` считает runes: с эмодзи ввод пропустится, а «Собрать»
  даст `FieldBadFormat` с невнятным «Проверьте поле». Взять один способ подсчёта (как в `AppTextArea` — runes).
- [x] `modules/documents/lib/presentation/bloc/document_state.dart:167` — `regionSite ?? this.regionSite`:
  обнулить нельзя. Сейчас регион на S9 не меняется — на будущее, если перезагрузка начнёт приносить другое дело.

## Что проверено и ок
- `melos run analyze` — чисто (exit 0; WARNING в логе — метрики dcl, были до задачи).
- `melos run test`: зелёные core_contracts 30, network 75, alimony_core 92, case_data 115, reference 34,
  common_base 95, debug_service 76, tokens 35, plan 134, documents 108, submissions 61, situation 115, turn 120,
  navigation 85 (полный прогон — в dev-notes не повторялся), intake 645. auth −27 — известный дрейф;
  ui_kit −18 — известный дрейф + 2 `feedback` (см. критичное).
- Ядро: `Submission` + enum `ResponseDocKind` / `ResponseEssence` с `unknown`, `Ufssp`, `FsspRegionSite` —
  чистый Dart. `Submission` создаётся только в `toSubmission` — нет мест, где новые поля терялись бы при
  пересборке; черновик, `addSubmission`, `updateSubmission`, `getCase` идут через `toJson`.
- Форма S4.5b: видимость полей, обнуление скрытого и пустого в `toSubmission` (D64), `fromArgs` старой подачи
  и `unknown`, снятие ошибки идентификатора при «Лично» и ошибок скрытых полей при смене ответа; `toString`
  события без значения (ПДн); контроллеры инициализируются из формы.
- S9: `notice` ищется в пределах группы, `unknown` — без плашки; `isPii` без `documentOnly` — дубля плашки нет;
  `multiline` → `AppTextArea` с пределом; блокировка при сборке — `AbsorbPointer`; `DocumentLinks` достаётся
  из контейнера только в `_screen.dart`.
- `ActionSheet` после выноса в `SheetFrame` сверен со снимком `staging` — визуально без изменений.
- Контракт: `x-pii` у идентификатора, номера, текста, `ufssp`; эндпоинты остаются `proposed`; отдельный коммит
  `contract:`, D65; без `contract_version` — по D44 (отклонение от анализа обосновано в плане).
- Строки — ARB, черновики помечены ⏳ Q55; Госуслуг и обещаний результата нет; материалы клиента не тронуты.
- Моки: `alimentgo_mock.json` — валидный JSON, `notice` у ожидаемых полей.

## Тестировщику
- Прогон на устройстве с Mockoon (в dev-notes — не делался, блокер): критерии готовности плана и таблица
  `docs/install.md` (AG-0026) — подача почтой с идентификатором и отказ с реквизитами во всех трёх источниках
  формы (анкета, S9, «Мои подачи»); S9 жалобы 2-го уровня и служебной проверки — плашка, «Открыть сайт», сборка.
- `case_id` `noregion`: название ГУФССП в полях, кнопки «Открыть сайт» нет, сборка не блокируется.
- «Открыть сайт» для нескольких регионов, включая коды новых субъектов: адрес `r{код}.fssp.gov.ru` — догадка.
- Почтовый идентификатор: вставка из буфера с пробелами, буквами, >14 цифр; ошибка «Нужно 14 цифр» при <14.
- Старые подачи и дела без новых полей открываются без ошибок, поля пустые.
- Новые обстоятельства: не уходят в `PATCH facts`, только в `transient_facts` рендера (Charles / лог Mockoon);
  при повторной сборке вводятся заново.
- Многострочное поле: счётчик, предел 1000, вставка длинного текста; эмодзи в текстовом поле с `max_length`.
- Ошибка 422 на реквизиты ответа (после фикса) — текст у поля или тост.

## Вне scope (на будущее)
- Паспорт S9 для ГУФССП, реквизиты в карточках подач, хранение новых обстоятельств между сборками — followups §20.
- Ответ клиента на 3.2 / 3.7 / 3.8 и адрес сайта ГУФССП (Q55) — возможна вторая правка контракта и треков.
