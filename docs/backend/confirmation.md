# Подтверждение API бэкендом: `proposed` → `confirmed`

Каркас AG-0055. Здесь — что осталось подтвердить по каждой операции [api/openapi.yaml](../api/openapi.yaml) и как
эндпоинт становится контрактом бэкенда. Статусы эндпоинта — шапка `openapi.yaml`; порядок работы с API — D36, D87.

## 1. Где мы сейчас

- **32 операций**: все в `proposed` (`/meta` переведён из `draft` в AG-0055, D87), `confirmed` — ни одной.
- **11 схем со своим `x-status: proposed`**: `Account`, `LastTurn`, `SubmissionTrack`, `NextAction`, `CaseDigest`,
  `NearestReply`, `CasePatch`, `TurnDigest`, `CaseEvent` (с `document_prepared`), `DocumentsPreparedRequest`.
  Подтверждаются вместе с операциями, которые их отдают (§4).
- Поведение сервера по ресурсам — `domain/*` ([README.md](README.md) §6); пока готов [domain/turns.md](domain/turns.md).

## 2. Процесс

1. **`proposed`** — договорённость фронта, согласованная с аналитиком в задаче фичи (D36). Для бэкенда это
   требование.
2. **Документ ресурса.** Бэкенд берёт эндпоинт через `domain/<ресурс>.md`: каждое правило поведения — со ссылкой
   на решение (`Dn`) или с вопросом (`⏳ Qn`) и предложением.
3. **Вопросы закрыты.** Все `Qn` эндпоинта из таблицы §3 закрыты решением или осознанно отложены записью
   в `decisions.md` — с тем, что сервер делает до ответа.
4. **Реализация и проверка.** Код в репозитории бэкенда; модели — из схемы, тест соответствия схеме зелёный (D87);
   демо-сценарии мока по этой операции совпадают с ответами сервера по форме (будущий `mocks.md`). Расхождение
   с моком — правка мока, а не сервера ([README.md](README.md) §4).
5. **`confirmed`.** В `openapi.yaml` — `x-status: confirmed` с номером задачи, в таблице §3 — отметка. Если по дороге
   поменялось поведение или схема — запись в `decisions.md` (D15, D44) и правка `Remote`-реализации в приложении
   в той же задаче.

После `confirmed` действует правило шапки `openapi.yaml`: нашли расхождение с реальным бэком — правим файл
и поднимаем вопрос.

## 3. Операции

| № | Операция | Метод и путь | Статус | Вопросы | Документ | Подтверждено |
|---|---|---|---|---|---|---|
| 1 | `refreshTokens` | `POST /auth/refresh` | proposed | — | auth | — |
| 2 | `register` | `POST /auth/register` | proposed | — | auth | — |
| 3 | `verifyEmail` | `POST /auth/email/verify` | proposed | — | auth | — |
| 4 | `resendEmailCode` | `POST /auth/email/resend` | proposed | — | auth | — |
| 5 | `login` | `POST /auth/login` | proposed | — | auth | — |
| 6 | `requestPasswordReset` | `POST /auth/password/reset` | proposed | — | auth | — |
| 7 | `logout` | `POST /auth/logout` | proposed | Q68 | auth | — |
| 8 | `getAccount` | `GET /me` | proposed | Q68 | auth | — |
| 9 | `deleteAccount` | `POST /me/delete` | proposed | Q66, Q68 | auth | — |
| 10 | `getMeta` | `GET /meta` | proposed | — | reference | — |
| 11 | `listCases` | `GET /cases` | proposed | Q62, Q64, Q66 | cases | — |
| 12 | `createCase` | `POST /cases` | proposed | Q97 (1) | cases | — |
| 13 | `getCase` | `GET /cases/{case_id}` | proposed | Q53, Q54, Q56, Q62, Q64 | cases | — |
| 14 | `updateCase` | `PATCH /cases/{case_id}` | proposed | Q66 | cases | — |
| 15 | `deleteCase` | `DELETE /cases/{case_id}` | proposed | Q66 | cases | — |
| 16 | `patchCaseFacts` | `PATCH /cases/{case_id}/facts` | proposed | Q54, Q56, Q57 | cases | — |
| 17 | `addSubmission` | `POST /cases/{case_id}/submissions` | proposed | Q54 | submissions | — |
| 18 | `updateSubmission` | `PUT /cases/{case_id}/submissions/{submission_id}` | proposed | Q54 | submissions | — |
| 19 | `deleteSubmission` | `DELETE /cases/{case_id}/submissions/{submission_id}` | proposed | Q54 | submissions | — |
| 20 | `listTurnDigests` | `GET /turns` | proposed | Q69 | [turns](domain/turns.md) §10, history | — |
| 21 | `createTurn` | `POST /cases/{case_id}/turns` | proposed | Q22, Q59, Q69, Q97 | [turns](domain/turns.md) | — |
| 22 | `getTurn` | `GET /cases/{case_id}/turns/{turn_id}` | proposed | Q33, Q69, Q97 (5) | [turns](domain/turns.md) | — |
| 23 | `cancelTurn` | `POST /cases/{case_id}/turns/{turn_id}/cancel` | proposed | Q66, Q97 | [turns](domain/turns.md) | — |
| 24 | `getPlan` | `GET /cases/{case_id}/plan` | proposed | Q43, Q52, Q62 | plan | — |
| 25 | `getPlanVersion` | `GET /cases/{case_id}/plans/{version}` | proposed | Q69 | history | — |
| 26 | `listCaseEvents` | `GET /cases/{case_id}/events` | proposed | Q69 | history | — |
| 27 | `renderDocument` | `POST /cases/{case_id}/documents/{template_id}` | proposed | Q9, Q51, Q52 | documents | — |
| 28 | `markDocumentsPrepared` | `POST /cases/{case_id}/prepared-documents` | proposed | Q69 | history | — |
| 29 | `getDocumentFile` | `GET /documents/{document_id}/file` | proposed | Q52 | documents | — |
| 30 | `getCatalog` | `GET /catalog` | proposed | — | reference | — |
| 31 | `getQuestionBank` | `GET /question-bank` | proposed | Q59 | reference | — |
| 32 | `getGuideFile` | `GET /guides/{guide_id}` | proposed | — | reference | — |

«Документ» — файл в `domain/`; без ссылки — ещё не написан. Вопросы — те, что называют операцию или её поля;
сквозные правила §5 добавляются к каждой.

## 4. Схемы со своим статусом

| Схема | Подтверждается вместе с |
|---|---|
| `Account` | `getAccount` |
| `LastTurn`, `SubmissionTrack` | `getCase` |
| `NextAction`, `CaseDigest`, `NearestReply` | `listCases` (и `getCase` — `Case` включает `CaseSummary`) |
| `CasePatch` | `updateCase` |
| `TurnDigest` | `listTurnDigests`, `listCaseEvents` |
| `CaseEvent`, `document_prepared` | `listCaseEvents` |
| `DocumentsPreparedRequest` | `markDocumentsPrepared` |

## 5. Сквозные правила — подтверждаются один раз

| Правило | Где описано | Вопрос |
|---|---|---|
| `X-Contract-Version` в каждом запросе; ниже минимума — `426 upgrade_required` на любом эндпоинте, в том числе без авторизации | шапка `openapi.yaml`, D70 | Q66 |
| Ошибка — `{detail: {code, message, …}}`, HTTP-статус по контракту; клиент разбирает по `code` при любом статусе, кроме `401` | `Error`, D42 | — |
| Bearer JWT, refresh по `401`, первая пара — `verifyEmail` или `login` | `securitySchemes`, D41 | — |
| `Idempotency-Key` у `createCase` и `createTurn`: область, срок, повтор с другим телом | `IdempotencyKey` | Q97 (1) |
| Id ресурсов — UUID; страницы — `{items, next_cursor}` по курсору | шапка `openapi.yaml`, `TurnDigestPage` | — |
| Точный заголовок `Date` в ответах — по нему клиент считает пороги | D52 | — |
| ПДн (`x-pii: true`) — не в модель и не в prod-логи | шапка `openapi.yaml`, `CLAUDE.md` запреты 2 и 8 | Q22, Q59 |

## 6. Заметки

- В architecture §7.9 есть `POST /cases/{id}/documents` — рендер всех документов плана архивом. В `openapi.yaml` его
  нет: «Скачать все» собирает архив на устройстве (D56).
- Эндпоинты входа (`auth`) — в `proposed` с AG-0003 и AG-0006; бэкенд-вопросов по ним в реестре нет, но
  политику пароля, срок кода из письма и лимиты повторной отправки подтвердить всё равно нужно — в `domain/auth.md`.
