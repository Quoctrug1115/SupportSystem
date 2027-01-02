# Project plan and checklist

MessageSafe, topic A09. **Demo: Tuesday, 5 January 2027.** Last updated: Saturday, 2 January 2027.

This file shows what is finished, how to check it, and what is left. After you have checked something yourself,
change ⬜ to ✅.

1. [Where we are](#1-where-we-are)
2. [How to check the finished parts](#2-how-to-check-the-finished-parts)
3. [What is left](#3-what-is-left)
4. [Who does what, and when](#4-who-does-what-and-when)
5. [Requirements of the assignment](#5-requirements-of-the-assignment)

## 1. Where we are

"Done" means that the part is built and its automatic tests pass. The last column is for the team.

| Part | What it delivers | Status | Checked by the team |
|---|---|---|---|
| 1. Data and model | Clean UCI data, three compared models | ✅ Done | ⬜ |
| 2. Scam warning rules | Ten rules for English and Vietnamese, four demo scenarios | ✅ Done | ⬜ |
| 3. Backend and database | API, sign-in with three roles, saved cases, simulations, audit log | ✅ Done | ⬜ |
| 4. Web app | Scan message, Saved samples, Safety guide, Model lab, Privacy, Audit log | ✅ Done | ⬜ |
| 5. Android app | Home, Cases, Replay, Profile, Case review | ✅ Done, not yet tried on a real phone | ⬜ |
| 6. Release and measurements | Docker, HTTPS, response times, database file | 🔶 In progress, 3 of 11 tasks | ⬜ |
| 7. Extras | Vietnamese test messages, Vietnamese interface, Transformer | ⬜ To do, only after part 6 | ⬜ |
| 8. Documents and videos | Report, documentation, test scenarios, two videos | ⬜ To do | ⬜ |

## 2. How to check the finished parts

Run the commands in the project folder. `make` works on Linux and macOS. On Windows, start the system as described in
[RUN_GUIDE.md](RUN_GUIDE.md) and check parts 3 to 5.

### All automatic tests

| Checked | Do this | You should see |
|---|---|---|
| ⬜ | `make test` | 235 tests pass: 136 for data, model and rules, 66 for the API, 13 for the web app, 20 for the Android app |
| ⬜ | `make e2e` | 13 scenarios pass in Chrome |
| ⬜ | `make e2e-mobile`, then connect a phone or start an emulator | `All tests passed` after 19 steps of the demo |

### Part 1. Data and model

| Checked | Do this | You should see |
|---|---|---|
| ⬜ | `make data` | 5574 messages, 5096 left without duplicates, split into 3058, 1019 and 1019 |
| ⬜ | `make train` | Macro-F1 on the test set: Logistic Regression 0.9605, Linear SVM 0.9605, Naive Bayes 0.9549 |
| ⬜ | `make train` again | The same scores. Only the processing time changes |

### Part 2. Scam warning rules

| Checked | Do this | You should see |
|---|---|---|
| ⬜ | `make scenarios` | A: Low, no action needed. B1: High, caution. B2: not enough evidence. B3: no spam score, but a scam warning |
| ⬜ | `make analyze TEXT="Your OTP code is 482913. Never share it with anyone."` | `no warning`, because a real OTP message is not a scam |
| ⬜ | `make rules` | One false alarm in 900 normal test messages |

### Part 3. Backend and database

Start the system with `make dev` and open <http://localhost:8000/docs>. The password is `DEMO_PASSWORD` in `.env`.

| Checked | Do this | You should see |
|---|---|---|
| ⬜ | Choose **Authorize**, sign in as `viewer`, run `GET /api/v1/audit` | 403, because only an admin may read the audit log |
| ⬜ | The same as `admin` | 200, and a list of actions without any message text |

### Part 4. Web app

Keep `make dev` running and open <http://localhost:5173>.

| Checked | Do this | You should see |
|---|---|---|
| ⬜ | **Scan message**: choose each of the four samples and press **Analyze sample** | The same four results as in part 2 |
| ⬜ | Analyze your own message with a phone number in it, press **Save case**, open it in **Saved samples** | The number is replaced with `[PHONE]` |
| ⬜ | Press **Clear message**, then **Delete case** | First only the text disappears, then the whole case |
| ⬜ | As `analyst`, open **Model lab**, then **Simulation**. Set **High from** to 99 and press **Run simulation** | 10 messages need review instead of 7, and `3 messages changed` |
| ⬜ | As `viewer`, open the same page | No simulation can be started, and the menu has no **Audit log** |

### Part 5. Android app

Keep `make dev` running. Connect a phone by USB and run `make phone`.

| Checked | Do this | You should see |
|---|---|---|
| ⬜ | Sign in and analyze the four samples | The same results as in the web app |
| ⬜ | Save a case on the phone and open it in the web app with the same account | The same score, run ID and model version |
| ⬜ | **Replay**: tap a dot, then pinch to zoom | The message behind the dot and why it got its score |
| ⬜ | On the phone, open Settings, Apps, MessageSafe, Permissions | No SMS permission |

## 3. What is left

### Part 6. Release and measurements, until Sunday evening

| Status | Task | How to check |
|---|---|---|
| ✅ | One command starts the whole system in Docker | `docker compose up -d --build --wait`, all 13 web scenarios pass |
| ✅ | Guide for Windows, macOS and Linux | [English](RUN_GUIDE.md), [Vietnamese](RUN_GUIDE.vi.md) |
| ✅ | Setup from an empty folder | `make setup data train` gives the scores from part 1 |
| ⬜ | HTTPS for web and app, both guides updated | Web and app work with an `https://` address, also in Safari |
| ⬜ | Response times | Median and 95th percentile of the main API calls, and the render time of the web pages |
| ⬜ | Same seed, same result | Repeated runs with one seed give the same result for every message |
| ⬜ | Nothing stored without saving | Analyze a message with a unique word. The word is in neither the database nor the logs |
| ⬜ | Database file in `database/` | It can be loaded into an empty PostgreSQL |
| ⬜ | Demo without internet | With Wi-Fi off, all four scenarios work on web and phone |
| ⬜ | Tried on a real phone, a Windows computer and a macOS computer | Parts 4 and 5 of this checklist |
| ⬜ | Final APK, code freeze | After Sunday evening, only bugs are fixed |

### Part 7. Extras, only after part 6, until Monday noon

If time runs short, drop them from the bottom.

| Status | Task | How to check |
|---|---|---|
| ⬜ | Measure the rules on real Vietnamese messages | Scams caught per type, false alarms, agreement of the two labelers. Needs 100 [labeled messages](../data/vi_labeled/LABELING_GUIDE.md) |
| ⬜ | Vietnamese interface | EN/VI switch in web and app, English stays the default |
| ⬜ | Small Transformer | One more row in the model comparison, measured on the same test messages |

### Part 8. Documents and videos, Monday

| Status | Deliverable | Who |
|---|---|---|
| ⬜ | Word report. First ask the lecturer about its language and template | Main developer |
| ⬜ | Data documentation | Main developer |
| ⬜ | API documentation. The live version is ready at <http://localhost:8000/docs> | Main developer |
| ⬜ | Test scenarios and demo script | Main developer |
| ⬜ | Timed tasks: 3 to 5 people do 3 tasks on web and phone | Other members |
| ⬜ | Installation video and user guide video | Main developer writes the scripts, other members record |

## 4. Who does what, and when

| Day | Main developer | Other members |
|---|---|---|
| Saturday, 2 January | Check parts 1 to 5, commit and push, work on part 6 | Try the run guide on Windows and macOS, collect Vietnamese messages |
| Sunday, 3 January | Try the app on a real phone, finish part 6, code freeze in the evening | Two people label at least 100 messages independently, done by the evening |
| Monday, 4 January | Part 7 until noon, then part 8 | Timed tasks, record the videos, rehearse the demo |
| Tuesday, 5 January | Demo | Demo |

## 5. Requirements of the assignment

| Requirement | Where to see it | Status |
|---|---|---|
| One database for web and mobile, same run ID, model version and state | Part 5, second check | ✅ |
| Quality checks, versioned data, PostgreSQL and Parquet | `make data`, `data/processed/` | ✅ |
| Normalized text, tokens for phone numbers and links, no duplicates, split by similar content | `make data`, **Model lab** | ✅ |
| TF-IDF with Logistic Regression, SVM and Naive Bayes, class imbalance handled | `make train`, **Model lab** | ✅ |
| Macro-F1, precision, recall, false positive rate, processing time, confusion matrix | `make train`, **Model lab** | ✅ |
| Spam score and scam warnings kept apart, never a verdict of fraud | **Scan message** | ✅ |
| Calibrated score, influential phrases, safe advice, "not enough evidence" | **Scan message**, **Safety guide** | ✅ |
| Seed, replay, what-if, run ID, A/B comparison, several seeds | **Model lab**, **Replay** | ✅ |
| Filter, select, explain, export the log | **Scan message**, **Saved samples** | ✅ |
| Sign-in, roles, short-lived tokens, session management, audit log | **Privacy**, **Audit log** | ✅ |
| User text protected: stored only when saved, personal details masked, can be cleared at once | **Privacy**, part 4 | ✅ |
| Mobile: overview, warnings, details, timeline, zoom, other thresholds, saved result, no SMS access | Android app | ✅ |
| Scenarios A, B1, B2, B3. The made-up Vietnamese message is marked DEMO and not used for accuracy | `make scenarios`, web and app | ✅ |
| English interface, status shown with words and color | Web and app | ✅ |
| TLS | HTTPS | ⬜ Part 6 |
| API and render times, reproducibility | Measurements | ⬜ Part 6 |
| Database | `database/` | ⬜ Part 6 |
| Time to complete tasks on web and mobile | Timed tasks | ⬜ Part 8 |
| Data documentation, API documentation, test scenarios, Word report, two videos | Documents | ⬜ Part 8 |
| Optional: Transformer, results by language and scam type | Extras | ⬜ Part 7 |
