# API documentation

*Bản tiếng Việt: [API.vi.md](API.vi.md)*

The web app and the Android app use the same HTTP API. This document is for people who want to change one of the apps or
call the API themselves. It explains how to sign in, what every function does and what the answers mean.

**The live version is at <http://localhost:8000/docs>.** It lists every field, and you can try each function in the
browser, also without internet. It is made from the code, so trust it if this document ever says something else.

1. [Addresses](#1-addresses)
2. [A first try](#2-a-first-try)
3. [Signing in](#3-signing-in)
4. [All functions](#4-all-functions)
5. [What the answers mean](#5-what-the-answers-mean)
6. [Errors](#6-errors)
7. [Rules for all functions](#7-rules-for-all-functions)
8. [After a change in the API](#8-after-a-change-in-the-api)
9. [Sources](#9-sources)

## 1. Addresses

Start MessageSafe first ([how to](RUN_GUIDE.md)). The same API answers at each of these addresses:

| Address | Use |
|---|---|
| `http://localhost:8000/api/v1` | Programs on the computer that runs MessageSafe, and the Android app through the USB cable |
| `http://localhost:5173/api/v1` | The web app. Its server passes the requests on |
| `https://localhost:8443/api/v1` | The same over https, for both apps. Not available with `make dev` |

The machine-readable description (OpenAPI) is at <http://localhost:8000/api/openapi.json>. Requests and answers are JSON,
except for the two CSV downloads.

## 2. A first try

These commands are for Linux and macOS. On Windows, use the page <http://localhost:8000/docs>: choose **Authorize**, sign
in, and try the same functions there. Run them in the project folder, because the first lines read the password from
`.env`.

```bash
API=http://localhost:8000/api/v1
PASSWORD=$(grep DEMO_PASSWORD .env | cut -d= -f2)

# Sign in and keep the access token
TOKEN=$(curl -s $API/auth/login -H "Content-Type: application/json" \
  -d "{\"username\": \"analyst\", \"password\": \"$PASSWORD\", \"client\": \"mobile\"}" \
  | sed 's/.*"access_token":"\([^"]*\)".*/\1/')

# Check a message. Nothing is stored
curl -s $API/analyze -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"text": "Please buy 3 Apple gift cards and send me the codes"}'

# The same messages as RUN-001, but High starts at 0.99 instead of 0.9
curl -s $API/runs -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"seed": 42, "high": 0.99, "parent_id": 1}'
```

The answer to the last command contains `"needs_review":10`. In `RUN-001` it is 7.

## 3. Signing in

`POST /auth/login` returns two tokens.

| | Access token | Refresh token |
|---|---|---|
| Used for | Every request, in the header `Authorization: Bearer ...` | Only to get a new pair of tokens from `POST /auth/refresh` |
| Valid for | 15 minutes | One use. The sign-in ends 7 days after the password was entered |
| Web app (`"client": "web"`) | In the answer, kept in memory | In a cookie that scripts cannot read and that is only sent to `/api/v1/auth` |
| Android app (`"client": "mobile"`) | In the answer, kept in memory | In the answer, kept in the encrypted storage of the phone |

- **Signing out works at once.** Every request checks the session in the database, not only the token.
- **A copied refresh token is useless for long.** When one is used a second time, the whole session ends. Only a repeat
  within 10 seconds is allowed, because an answer can get lost on the way.
- **Five wrong passwords** in a row block the account name for one minute.

There are three roles. Each can do everything that the one before it can do:

| Role | Can do |
|---|---|
| `viewer` | Check messages, manage own cases, read simulations, model results and rules |
| `analyst` | Also start simulations, try many seeds, get suggested thresholds |
| `admin` | Also change the scam rules and read the audit log |

The API checks the role at every request. The apps only hide what the user may not do. An admin cannot read the cases of
other people.

## 4. All functions

33 functions. Every address starts with `/api/v1`. The column **Role** shows the lowest role that may call it.

### Sign-in and devices

| Function | Role | What it does |
|---|---|---|
| `GET /health` | None | Answers `{"status": "ok"}` if the API and the database work |
| `POST /auth/login` | None | Signs in. Body: `username`, `password`, `client` (`web` or `mobile`) |
| `POST /auth/refresh` | None | Returns new tokens. Body for the phone: `refresh_token`. The browser sends its cookie |
| `POST /auth/logout` | viewer | Ends this session |
| `GET /auth/me` | viewer | Name and role of the signed-in person |
| `GET /auth/sessions` | viewer | All devices where this person is signed in |
| `DELETE /auth/sessions/{session_id}` | viewer | Signs out one of these devices |

### Messages

| Function | Role | What it does |
|---|---|---|
| `POST /analyze` | viewer | Judges one message without storing it. Body: `text` (1 to 2,000 characters) or `sample_id`, and if wanted `model` |
| `GET /samples` | viewer | The 16 prepared messages, each with its result from all three models |

### Saved cases

Everyone sees only their own cases.

| Function | Role | What it does |
|---|---|---|
| `POST /cases` | viewer | Judges a message and saves it, masked. Body: one source, which is `text`, or `sample_id`, or `run_id` with `position`. If wanted, also `model`, `decision` and `note` |
| `GET /cases` | viewer | The list, newest first. Filters: `level`, `warned`, `language`, `decision` |
| `GET /cases/summary` | viewer | Counts for the tiles of the app |
| `GET /cases/export.csv` | viewer | The decision log as a file, without message text |
| `GET /cases/{case_id}` | viewer | One case with its full explanation |
| `PATCH /cases/{case_id}` | viewer | Changes `decision` (`pending`, `safe`, `spam`, `checking`) or `note` |
| `POST /cases/{case_id}/clear` | viewer | Removes the message text for good. The result, the decision and the reason stay |
| `DELETE /cases/{case_id}` | viewer | Deletes the whole case |
| `POST /reset` | viewer | Deletes all own cases and simulations |

### Simulations

A simulation judges messages from the validation data. These are public, so everyone may see every simulation.

| Function | Role | What it does |
|---|---|---|
| `POST /runs` | analyst | Starts a simulation and stores it. All fields have a default: `seed` 42, `size` 160, `spam_rate` 0.12, `model` `logreg`, `low` 0.1, `high` 0.9, `costs`. Also `parent_id` (the run to compare with) and `note` |
| `GET /runs` | viewer | The list, newest first. Filter: `owner` (`all`, `me`, `demo`) |
| `GET /runs/{run_id}` | viewer | Settings, versions and result of one run |
| `PATCH /runs/{run_id}` | analyst | Saves a `note`, only for an own run |
| `GET /runs/{run_id}/items` | viewer | The messages of a run in order of arrival. Filters: `level`, `warned`, `recommendation` |
| `GET /runs/{run_id}/items/{position}` | viewer | One message of a run with its full explanation |
| `GET /runs/{run_id}/export.csv` | viewer | Every message of a run with its result as a file |
| `GET /runs/compare?a=1&b=2` | viewer | Which messages change between two runs on the same messages |
| `POST /runs/sweep` | analyst | Repeats settings `a`, and if wanted `b`, with the seeds 1 to `seeds` (5 to 100). Nothing is stored |
| `POST /runs/thresholds` | analyst | Suggests thresholds for the given `costs` and `model` |

### Models, rules and audit log

| Function | Role | What it does |
|---|---|---|
| `GET /models/current` | viewer | All measured results of the three models |
| `GET /rules` | viewer | The scam rules in use, with their points and phrases |
| `GET /rules/revisions` | viewer | Every version of the rules: when, who, why |
| `PUT /rules` | admin | Switches rules on or off or changes their points (1 to 3). Body: `based_on` (the version you changed), `rules`, `note` (the reason, at least 3 characters) |
| `GET /audit` | admin | Who did what and when. Filters: `action`, `username` |

## 5. What the answers mean

### A judged message

This is the answer of `POST /analyze` for demo message `S02`, shortened:

```json
{
  "text": "URGENT! Your mobile was awarded a £1,500 Bonus Caller Prize on [NUMBER]. Our final attempt 2 contact U! Call [PHONE]",
  "language": "en",
  "spam": {
    "level": "high",
    "score": 99,
    "probability": 0.9993,
    "why_insufficient": null,
    "phrases": [
      { "text": "[money]", "weight": 2.0853, "spans": [{ "start": 34, "end": 40 }] },
      { "text": "[phone]", "weight": 2.0006, "spans": [{ "start": 109, "end": 116 }] }
    ],
    "start": -5.3765,
    "rest": 1.9414,
    "scores": { "nb": 99, "logreg": 99, "svm": 99 }
  },
  "warnings": {
    "active": true,
    "points": 4,
    "warning_from": 3,
    "signs": [
      {
        "id": "prize",
        "weight": 3,
        "title": { "en": "Promises a prize or a gift", "vi": "Báo trúng thưởng hoặc tặng quà" },
        "reason": { "en": "You cannot win a draw you never entered.", "vi": "..." },
        "spans": [{ "start": 24, "end": 59 }]
      }
    ]
  },
  "recommendation": { "id": "caution_verify", "title": { "en": "Caution: check the source", "vi": "..." }, "advice": { "en": ["..."], "vi": ["..."] } },
  "low": 0.1,
  "high": 0.9,
  "versions": { "model": "logreg", "model_version": "v1", "dataset_version": "uci-sms-v1", "ruleset_version": "v2" }
}
```

**`spam` and `warnings` are two separate results.** Neither changes the other. Only `recommendation` looks at both.

| Field | Meaning |
|---|---|
| `spam.level` | `low` up to the threshold `low`, `high` from the threshold `high`, `uncertain` in between, `insufficient` without enough evidence |
| `spam.score` | The probability as a number from 1 to 99. Never 0 or 100, because the model is never certain. `null` without enough evidence |
| `spam.why_insufficient` | `not_english`, `unfamiliar_words` or `too_few_words` |
| `spam.phrases` | Up to 12 phrases with the strongest influence. A weight above 0 speaks for spam, below 0 against it |
| `spans` | Where the phrase is in `text`. `end` is the first position after it. Counted like in JavaScript and Dart (UTF-16) |
| `warnings.active` | `true` if the signs have at least `warning_from` points together |
| `recommendation.id` | `no_action`, `review`, `verify_source`, `caution` or `caution_verify` |
| `low`, `high` | The thresholds that were used, from 0 to 1 |

**The explanation is the calculation itself.** `start`, the weights of all listed phrases and `rest` (all weaker phrases
together) add up to a number *z*, and the probability is 1 / (1 + e<sup>−z</sup>). In this example with all 12 phrases,
−5.38 + 10.76 + 1.94 = 7.32, which gives 0.9993.

Language decides whether there is a score: the model only knows English. The scam rules know English and Vietnamese.

### A simulation

| Field | Meaning |
|---|---|
| `code` | The run ID that both apps show, such as `RUN-001`. Cases have codes such as `MSG-001` |
| `summary.levels` | Number of messages for each level |
| `summary.spam_signals` | Messages with level `high` |
| `summary.needs_review` | Messages with level `uncertain` or `insufficient`. A person has to look at them |
| `summary.scam_warnings` | Messages with a scam warning |
| `summary.spam_caught` | Spam with level `high` |
| `summary.missed_spam` | Spam with level `low` |
| `summary.false_alarms` | Normal messages with level `high` |
| `summary.cost` | `missed_spam`, `false_alarms` and `needs_review`, each times its cost |
| `fingerprint` | A code of all results. Two runs with the same code gave the same result for every message |
| `same_result_as` | An earlier run with the same code, or `null` |

The same settings always give the same messages and the same result. `GET /runs/compare` only works for two runs with the
same `seed`, `size` and `spam_rate`. It returns both runs, their cost per message at the costs of run `b`, and every
message whose level or recommendation is different.

### Suggested thresholds

`POST /runs/thresholds` compares four pairs of thresholds on all 1,019 validation messages:

| Field | Meaning |
|---|---|
| `suggested` | From a formula: cost of a review divided by cost of a mistake. Best on average if the scores are accurate |
| `cheapest` | The cheapest pair on exactly these messages, so partly luck |
| `default` | 0.1 and 0.9 |
| `no_range` | One threshold at 0.5, so that no score is uncertain |
| `without_score` | Messages without enough evidence. They need a review at every threshold |
| `curve` | The cost when only one of the two thresholds moves |

## 6. Errors

An error has a status code and two fields. `code` never changes, so a program can use it. `detail` is a sentence for
people.

```json
{ "code": "not_allowed", "detail": "This needs the admin role. You are signed in as viewer." }
```

| Status | `code` | When |
|---|---|---|
| 401 | `wrong_login` | Wrong name or password. The answer does not say which one |
| 401 | `not_signed_in` | No access token, or it has expired. Get a new one from `/auth/refresh` |
| 401 | `signed_out` | The refresh token is not valid any more. Sign in again |
| 403 | `not_allowed` | The role is too low, or the run belongs to someone else |
| 404 | `not_found` | There is no such thing, or the case belongs to someone else. The answer does not say which one |
| 409 | `rules_changed` | Another admin changed the rules in the meantime |
| 422 | `invalid_input` | A field is missing, has a wrong value, or is unknown. The answer never repeats the message text |
| 422 | `not_possible` | The fields are fine, but the data does not allow it, such as 900 spam messages when there are only 119 |
| 422 | `nothing_changed` | The new rules are the same as the current ones |
| 429 | `too_many_attempts` | Five wrong passwords. The header `Retry-After` says how many seconds to wait |

An address that does not exist (404) and a wrong method (405) only return `detail`.

## 7. Rules for all functions

- **Lists** return `items`, `total`, `page` and `page_size`. `page` starts at 1. `page_size` is 20 by default and at most
  100, for the messages of a run at most 1,000.
- **Times** are in UTC, such as `2027-01-02T10:49:59.225988Z`.
- **Thresholds and probabilities** go from 0 to 1, scores from 1 to 99.
- **Costs** are `missed_spam` (10), `false_alarm` (10) and `manual_review` (1), each from 0.1 to 1,000. They have no
  unit. For the suggested thresholds, only their proportions matter.
- **Masking:** saved texts, notes and reasons are masked by the server, whatever the app sends.
- **The server judges again when a case is saved.** An app cannot send a result of its own.
- **CSV files** open correctly in Excel, also with Vietnamese text. A cell that starts with `=`, `+`, `-` or `@` gets an
  apostrophe in front, so that Excel does not run it as a formula. OWASP notes that Excel can remove this protection when
  the file is saved and opened again.
- **Nothing is cached** (`Cache-Control: no-store`), because answers can contain message text. `Server-Timing` shows how
  long the server needed.
- **Other websites cannot use the API** from a browser, because it does not allow requests from other addresses (no CORS).
- **The audit log** has an entry for signing in and out, for saving, changing, clearing, deleting and exporting, for new
  simulations and for changed rules. It never contains message text or notes. Checking a message is not logged.

## 8. After a change in the API

The shapes of all requests and answers are in [schemas.py](../backend/messagesafe/api/schemas.py), the functions in
[routers/](../backend/messagesafe/api/routers). After a change there:

1. Run `make types` while the API is running. This updates the TypeScript types of the web app, and `make test` then shows
   every place that no longer fits.
2. Change [models.dart](../mobile/lib/api/models.dart) for the Android app by hand.
3. After a change to the tables, add a file in `backend/alembic/versions/` and run `make dump`.
4. Update this document, in both languages.

## 9. Sources

All pages were opened on 2 January 2027. Everything about MessageSafe itself comes from the code of the project.

| Source | Used for |
|---|---|
| [Features](https://fastapi.tiangolo.com/features/), FastAPI | The live version of this document is made from the code |
| [RFC 9700, section 4.14](https://www.rfc-editor.org/rfc/rfc9700.html#section-4.14), IETF | Section 3: a refresh token works once, and a second use shows that it was copied |
| [Authentication Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html), OWASP | Section 3: the block after wrong passwords. Section 6: the same answer for a wrong name and a wrong password |
| [Set-Cookie](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Set-Cookie), MDN | Section 3: a cookie that scripts cannot read |
| [Logistic regression](https://scikit-learn.org/stable/modules/linear_model.html#logistic-regression), scikit-learn | Section 5: from the sum of the weights to the probability |
| [String in JavaScript](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/String), MDN, and [String in Dart](https://api.dart.dev/dart-core/String-class.html) | Section 5: positions are counted in UTF-16 |
| [Machine Learning with a Reject Option: A survey](https://arxiv.org/abs/2107.11277), Hendrickx and others, 2021 | Section 5: two thresholds, and the cost of handing a case to a person |
| [CSV Injection](https://owasp.org/www-community/attacks/CSV_Injection), OWASP | Section 7: cells that Excel would run as a formula |
| [Cache-Control](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Cache-Control), MDN | Section 7: `no-store` |
| [CORS](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CORS), MDN | Section 7: browsers keep other websites from calling the API |
