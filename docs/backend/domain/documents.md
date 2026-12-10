# Документы и рендер: поведение сервера

AG-0055, часть 2. Сводка того, что о документах уже решено, из [api/openapi.yaml](../../api/openapi.yaml)
(`renderDocument`, `getDocumentFile`, схемы `Document`, `MissingField`), [documents-spec.md](../../documents-spec.md)
и решений D6, D19, D20, D21, D56, D61, D65, D80, D90. Пробелы Q113 закрыты решением D90. Эпик — B7
([roadmap.md](../roadmap.md)).

Документ собирается **детерминированно** из шаблона клиента и `facts`, без модели (D6, запрет 3). Свободный текст
модели в .docx не попадает. Шаблоны и тексты в них — клиента 🔒.

## 1. Шаблон и рендер

- **Шаблоны** — `templates/` спеки, по каталогу и по мере поступления от клиента (⏳ Q6). `has_template` в каталоге
  отражает, есть ли шаблон; CI сверяет флаг с `templates/` ([reference.md](reference.md) §2, D90 п. 6).
- **Конвенция** — [documents-spec.md](../../documents-spec.md) §2: плейсхолдеры `{{путь}}`, условные абзацы
  и метаданные поля — в комментариях Word. Рендер свой (запрет 7): никаких `docx_template` и content controls.
- **Плейсхолдер → `facts`** — documents-spec §4. Формат сумм прописью и дат — ⏳ Q7 (клиент).
- **Пустое обязательное поле** → `status: missing_fields` со списком полей, а не файл с дыркой (architecture §1).
  Необязательное пустое поле убирает свой условный абзац (`affects_paragraph`).

## 2. `missing_fields` документа

`Document.missing_fields` — поля дозаполнения для S9 (`MissingField`, D61, D65), в порядке шаблона:
- обязательные и необязательные с условным абзацем;
- `status: missing_fields` — есть хотя бы одно обязательное; при `ready` список пуст;
- метаданные поля (`label`, `hint`, `kind`, `max_length`, `group`, `notice`, `affects_paragraph`, `transient`) —
  из шаблона клиента, не из модели и не из ARB;
- `transient: true` — реквизиты взыскателя (паспорт, СНИЛС, счёт). Они не пишутся в `facts` и приходят только
  в `transient_facts` рендера (D61, ⏳ Q9).

Тот же список без `transient`-полей — `Plan.missing_fields` у плана ([plan.md](plan.md) §4, D90 п. 19). Набор
видов ввода (`kind`) — ⏳ Q51.

## 3. Операции

Общее: токен, `X-Contract-Version` и `426`. Дела нет или оно чужое — `404 case_not_found`. Работают и у завершённого
дела (D70).

### `renderDocument` — `POST /cases/{case_id}/documents/{template_id}`
1. `template_id` нет в каталоге — `404 template_not_found`. В каталоге, но шаблона нет (`has_template: false`) —
   `409 template_unavailable`; клиент такие документы не запрашивает.
2. Тело — `transient_facts`: только поля с `transient: true` из `missing_fields`. Обычные поля S9 пишет в `facts`
   через `patchCaseFacts` до рендера.
3. Смысловая проверка значений (контрольная сумма, дата) — `422` с `detail.fields` и `detail.field_messages`
   для S9.
4. Не хватает обязательного — `200`, `status: missing_fields`, `file: null`.
5. Собран — `200`, `status: ready` и сразу `file` со ссылкой (`url`, `expires_at`): второй запрос за ссылкой не нужен.
6. `transient_facts` сервер **не сохраняет и не логирует** (запрет 2). Файл, собранный с ними, удаляется по
   `expires_at` своей ссылки (D90 п. 25).
- Документ может быть не из текущего плана: S9 «из каталога» рендерит любой шаблон каталога (D63, D80).
- «Скачать все» архива на сервере не просит: приложение рендерит документы по одному и собирает .zip на устройстве
  (D56). `POST /cases/{id}/documents` из architecture §7.9 в API нет.
- Рендер событий журнала не пишет. «Подготовлен документ» — `markDocumentsPrepared` ([history.md](history.md) §3).

### `getDocumentFile` — `GET /documents/{document_id}/file`
- Новая подписанная ссылка с ограниченным сроком (`expires_at`). Клиент скачивает файл сразу, ссылку не хранит,
  после срока просит новую (architecture §7.9).
- Документа нет — `404 document_not_found`. Документ в `missing_fields` — `409 document_not_ready`.
- **Жизнь документа** (D90 п. 24): один документ на дело, `template_id` и версию плана; повторный рендер заменяет
  файл и сохраняет `id`; файлы прежних версий плана живут, пока живёт дело. Файл с `transient_facts` после срока
  ссылки удалён — `404 document_not_found`, S9 рендерит заново (D90 п. 25, D61).

## 4. Ошибки

| HTTP | `code` | Где | Когда |
|---|---|---|---|
| 401 | `unauthorized` | все | нет токена или он протух |
| 404 | `case_not_found` | `renderDocument` | дела нет или оно чужое |
| 404 | `template_not_found` | `renderDocument` | `template_id` нет в каталоге |
| 404 | `document_not_found` | `getDocumentFile` | документа нет или он чужой |
| 409 | `template_unavailable` | `renderDocument` | шаблона пока нет |
| 409 | `document_not_ready` | `getDocumentFile` | у документа `missing_fields` |
| 422 | `validation_error` + `field_messages` | `renderDocument` | значение не прошло смысловую проверку |
| 426 | `upgrade_required` | все | `X-Contract-Version` ниже минимума |

## 5. ПДн и логи

- В .docx — ПДн из `facts` и реквизиты из `transient_facts`. Файл — ПДн целиком: хранилище в РФ (⏳ Q106,
  [nfr.md](../nfr.md) §1), подписанные ссылки с коротким сроком.
- `transient_facts` нет ни в `facts`, ни в логах, ни в трекере ошибок. Ошибка `422` — путь поля и код, без значения
  ([nfr.md](../nfr.md) §2).
- Удаление дела и аккаунта удаляет документы и файлы ([cases.md](cases.md) §4, [auth.md](auth.md) §3).

## 6. Расхождения мока с контрактом

- Мок отдаёт ссылку на заглушку .docx (`GET /files/{name}`), `missing_fields` — по `template_id` и наличию
  `transient_facts` ([install.md](../../install.md), [mocks.md](../mocks.md)). Протухшая ссылка — `403` по флажку.
- Шаблонов и рендера в моке нет. Правила — §1–§3.

## 7. Что подтвердить

Перед переводом двух операций в `confirmed`:
- Q52 — ✅ D90: §2–§3 как в контракте; подпункты (а)–(в) — [plan.md](plan.md) §4;
- Q113 — ✅ D90 п. 24–25 (и хранение редакций по версиям плана из Q69);
- ⏳ Q9 — хранение реквизитов (клиенту и нам);
- ⏳ Q7, Q51, Q6 — форматы, виды ввода, шаблоны (клиент).

## 8. Заметки реализации (не контракт)

- Рендер — чистая функция `(шаблон, facts, transient_facts) → .docx | missing_fields`. Её покрывают тесты на шаблонах
  клиента, включая условные абзацы.
- `transient_facts` держать только в памяти запроса; отладочный дамп запроса рендера запрещён.
- Подписанную ссылку выдавать на файл в хранилище, а не проксировать файл через сервер приложения.
