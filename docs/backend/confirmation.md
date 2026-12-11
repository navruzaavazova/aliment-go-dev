# Подтверждение API бэкендом: `proposed` → `confirmed`

AG-0055. Здесь — что осталось подтвердить по каждой операции [api/openapi.yaml](../api/openapi.yaml) и как
эндпоинт становится контрактом бэкенда. Статусы эндпоинта — шапка `openapi.yaml`; порядок работы с API — D36, D87.
Эпик, в котором операция реализуется и подтверждается, — [roadmap.md](roadmap.md).

## 1. Где мы сейчас

- **32 операции**: все в `proposed` (`/meta` переведён из `draft` в AG-0055, D87), `confirmed` — ни одной.
- **11 пометок `x-status: proposed` вне операций** — 10 схем и поле `CaseEvent.document_prepared`: `Account`,
  `LastTurn`, `SubmissionTrack`, `NextAction`, `CaseDigest`, `NearestReply`, `CasePatch`, `TurnDigest`, `CaseEvent`
  (с `document_prepared`), `DocumentsPreparedRequest`. Подтверждаются вместе с операциями, которые их отдают (§4).
- Поведение сервера по ресурсам — `domain/*` ([README.md](README.md) §6): все восемь ресурсов описаны, вопросы бэкенду закрыты решениями D90 (поведение) и D91 (форма — задачи стыковки B9).

## 2. Процесс

1. **`proposed`** — договорённость фронта, согласованная с аналитиком в задаче фичи (D36). Для бэкенда это
   требование.
2. **Документ ресурса.** Бэкенд берёт эндпоинт через `domain/<ресурс>.md`: каждое правило поведения — со ссылкой
   на решение (`Dn`) или с вопросом (`⏳ Qn`) и предложением.
3. **Вопросы закрыты.** Все `Qn` эндпоинта из таблицы §3 закрыты решением или осознанно отложены записью
   в `decisions.md` — с тем, что сервер делает до ответа. Решение по вопросу бэкенда принимает владелец проекта;
   документ ресурса выносит предложение. Как закрывается вопрос:
   - **предложение фронта принято** — правило в `domain/*`, в реестре вопросов — ✅ со ссылкой на раздел;
   - **меняется поведение, форма та же** — правило в `domain/*` и решение `Dn`;
   - **меняется форма** (новый код ошибки, поле, флаг) — решение `Dn` и задача стыковки в эпике B9 роадмапа: контракт
     (`contract_version`, D15), `Remote`-реализация приложения и мок меняются вместе с сервером, не раньше. До неё
     сервер держит прежнюю форму.
   Вопросы клиенту (юридическая логика) здесь не закрываются: `domain/*` ссылается на них и пишет, что сервер
   делает до ответа.
4. **Реализация и проверка.** Код в репозитории бэкенда; модели — из схемы, тест соответствия схеме зелёный (D87);
   демо-сценарии мока по этой операции совпадают с ответами сервера по форме ([mocks.md](mocks.md)). Расхождение
   с моком — правка мока, а не сервера ([README.md](README.md) §4).
5. **`confirmed`.** В `openapi.yaml` — `x-status: confirmed` с номером задачи, в таблице §3 — отметка. Если по дороге
   поменялось поведение или схема — запись в `decisions.md` (D15, D44) и правка `Remote`-реализации в приложении
   в той же задаче.

После `confirmed` действует правило шапки `openapi.yaml`: нашли расхождение с реальным бэком — правим файл
и поднимаем вопрос.

**Новый эндпоинт.** Задача фронта переводит эндпоинт в `proposed` (D36) — в той же задаче строка в §3 и раздел
в `domain/<ресурс>.md` с правилами поведения и вопросами бэкенду, а в [roadmap.md](roadmap.md) — эпик. Без этого
спецификация отстаёт от API. Правило попадает в роли аналитика и планировщика в эпике B0.

## 3. Операции

| № | Операция | Метод и путь | Статус | Вопросы и решения | Документ | Эпик | Подтверждено |
|---|---|---|---|---|---|---|---|
| 1 | `refreshTokens` | `POST /auth/refresh` | proposed | D90 п. 2 | [auth](domain/auth.md) | B2 | — |
| 2 | `register` | `POST /auth/register` | proposed | D90 п. 3 | [auth](domain/auth.md) | B2 | — |
| 3 | `verifyEmail` | `POST /auth/email/verify` | proposed | — | [auth](domain/auth.md) | B2 | — |
| 4 | `resendEmailCode` | `POST /auth/email/resend` | proposed | — | [auth](domain/auth.md) | B2 | — |
| 5 | `login` | `POST /auth/login` | proposed | D91 п. 3 | [auth](domain/auth.md) | B2 | — |
| 6 | `requestPasswordReset` | `POST /auth/password/reset` | proposed | D90 п. 1 | [auth](domain/auth.md) | B2 | — |
| 7 | `logout` | `POST /auth/logout` | proposed | D90 | [auth](domain/auth.md) | B2 | — |
| 8 | `getAccount` | `GET /me` | proposed | D90 п. 4 | [auth](domain/auth.md) | B2 | — |
| 9 | `deleteAccount` | `POST /me/delete` | proposed | ⏳ Q26; D90 | [auth](domain/auth.md) | B2 | — |
| 10 | `getMeta` | `GET /meta` | proposed | D90 п. 5 | [reference](domain/reference.md) | B1 | — |
| 11 | `listCases` | `GET /cases` | proposed | D90 п. 8, 9, 11 | [cases](domain/cases.md) | B3 | — |
| 12 | `createCase` | `POST /cases` | proposed | D90 п. 10, D91 п. 1, 7 | [cases](domain/cases.md) | B3 | — |
| 13 | `getCase` | `GET /cases/{case_id}` | proposed | ⏳ Q53; D90 | [cases](domain/cases.md) | B3 | — |
| 14 | `updateCase` | `PATCH /cases/{case_id}` | proposed | D90 | [cases](domain/cases.md) | B3 | — |
| 15 | `deleteCase` | `DELETE /cases/{case_id}` | proposed | ⏳ Q26; D90 | [cases](domain/cases.md) | B3 | — |
| 16 | `patchCaseFacts` | `PATCH /cases/{case_id}/facts` | proposed | D90 п. 10, 13, 20, D91 п. 4, 7 | [cases](domain/cases.md) | B3 | — |
| 17 | `addSubmission` | `POST /cases/{case_id}/submissions` | proposed | ⏳ Q53; D91 п. 5 | [submissions](domain/submissions.md) | B4 | — |
| 18 | `updateSubmission` | `PUT /cases/{case_id}/submissions/{submission_id}` | proposed | D91 п. 5, 6 | [submissions](domain/submissions.md) | B4 | — |
| 19 | `deleteSubmission` | `DELETE /cases/{case_id}/submissions/{submission_id}` | proposed | D91 п. 6 | [submissions](domain/submissions.md) | B4 | — |
| 20 | `listTurnDigests` | `GET /turns` | proposed | D90 | [turns](domain/turns.md) §10, [history](domain/history.md) | B8 | — |
| 21 | `createTurn` | `POST /cases/{case_id}/turns` | proposed | ⏳ Q33; D90 п. 12–16, D91 п. 1–2, D93, D94 п. 5 | [turns](domain/turns.md) | B5 | — |
| 22 | `getTurn` | `GET /cases/{case_id}/turns/{turn_id}` | proposed | ⏳ Q33; D90 п. 14 | [turns](domain/turns.md) | B5 | — |
| 23 | `cancelTurn` | `POST /cases/{case_id}/turns/{turn_id}/cancel` | proposed | D90 | [turns](domain/turns.md) | B5 | — |
| 24 | `getPlan` | `GET /cases/{case_id}/plan` | proposed | D90 п. 18–22 | [plan](domain/plan.md) | B6 | — |
| 25 | `getPlanVersion` | `GET /cases/{case_id}/plans/{version}` | proposed | D90 п. 24 | [history](domain/history.md) | B8 | — |
| 26 | `listCaseEvents` | `GET /cases/{case_id}/events` | proposed | D90 п. 23 | [history](domain/history.md) | B8 | — |
| 27 | `renderDocument` | `POST /cases/{case_id}/documents/{template_id}` | proposed | ⏳ Q7, Q9, Q51; D90 п. 25 | [documents](domain/documents.md) | B7 | — |
| 28 | `markDocumentsPrepared` | `POST /cases/{case_id}/prepared-documents` | proposed | D90 | [history](domain/history.md) | B8 | — |
| 29 | `getDocumentFile` | `GET /documents/{document_id}/file` | proposed | D90 п. 24–25 | [documents](domain/documents.md) | B7 | — |
| 30 | `getCatalog` | `GET /catalog` | proposed | ⏳ Q6; D90 п. 6–7, D91 п. 5 | [reference](domain/reference.md) | B1 | — |
| 31 | `getQuestionBank` | `GET /question-bank` | proposed | D90 п. 7 | [reference](domain/reference.md) | B1 | — |
| 32 | `getGuideFile` | `GET /guides/{guide_id}` | proposed | D90 п. 5 | [reference](domain/reference.md) | B1 | — |

«Документ» — файл в `domain/`. «Вопросы и решения» — открытые вопросы (⏳) и решения AG-0055, часть 2, которые
закрыли вопросы бэкенда по операции (D90 — поведение, D91 — форма, задачи стыковки B9); закрытые вопросы — в реестре.
Сквозные правила §5 добавляются к каждой.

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
| `X-Contract-Version` в каждом запросе; ниже минимума — `426 upgrade_required` на любом эндпоинте, в том числе без авторизации; без заголовка проверки нет; минимум поднимается только с выпуском приложения | шапка `openapi.yaml`, D70, [domain/reference.md](domain/reference.md) §3 | D90 п. 5, D91 п. 8 (`required: false`), D92 п. 6 |
| Ошибка — `{detail: {code, message, …}}`, HTTP-статус по контракту; клиент разбирает по `code` при любом статусе, кроме `401` | `Error`, D42 | — |
| Bearer JWT, refresh по `401`, первая пара — `verifyEmail` или `login` | `securitySchemes`, D41 | — |
| `Idempotency-Key` у `createCase` и `createTurn`: область, срок; повтор с другим телом — `422` только у `createTurn` | `IdempotencyKey` | D91 п. 1 |
| Id ресурсов — UUID; страницы — `{items, next_cursor}` по курсору. Исключение — `id` событий журнала, которые выводятся при чтении: производная строка (`submission:{дата}:{канал}`, `response:{submission_id}`) | шапка `openapi.yaml`, `TurnDigestPage`, [domain/history.md](domain/history.md) §1 | D90 п. 23 |
| Точный заголовок `Date` в ответах — по нему клиент считает пороги | D52 | — |
| ПДн (`x-pii: true`) — не в модель и не в prod-логи; сроки логов и бэкапов, почта в логах хэшем | шапка `openapi.yaml`, `CLAUDE.md` запреты 2 и 8, [nfr.md](nfr.md) §1–2 | D92, D93 |

## 6. Заметки

- Архива документов на сервере нет: «Скачать все» собирает архив на устройстве (D56). Набросок architecture §7.9
  с `POST /cases/{id}/documents` убран (ревью AG-0055, часть 2).
- Эндпоинты входа (`auth`) — в `proposed` с AG-0003 и AG-0006; политика пароля, срок кода из письма и лимиты
  описаны в [domain/auth.md](domain/auth.md), пробелы закрыты D90 и D91.
