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
| 2. Scam warning rules | Eleven rules for English and Vietnamese, four demo scenarios | ✅ Done | ⬜ |
| 3. Backend and database | API, sign-in with three roles, saved cases, simulations, audit log | ✅ Done | ⬜ |
| 4. Web app | Scan message, Saved samples, Safety guide, Model lab, Privacy, Audit log | ✅ Done | ⬜ |
| 5. Android app | Home, Cases, Replay, Profile, Case review | ✅ Done, not yet tried on a real phone | ⬜ |
| 6. Release and measurements | Runs with and without Docker, HTTPS, response times, database file | 🔶 11 of 13 tasks done, the other two need the team | ⬜ |
| 7. Extras | Vietnamese test messages, Vietnamese interface, Transformer | ⬜ To do, only after part 6 | ⬜ |
| 8. Documents and videos | Report, documentation, test scenarios, demo script, two videos | 🔶 4 of 7 done | ⬜ |

## 2. How to check the finished parts

Run the commands in the project folder. `make` works on Linux and macOS. On Windows, start the system as described in
[RUN_GUIDE.md](RUN_GUIDE.md) and check parts 3 to 5.

### All automatic tests

| Checked | Do this | You should see |
|---|---|---|
| ⬜ | `make setup`, then `make test` | 309 tests pass: 192 for data, model, rules and the start without Docker, 74 for the API, 14 for the web app, 29 for the Android app |
| ⬜ | `make e2e` | 17 scenarios pass in Chrome |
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
| ⬜ | `make scenarios` | A: Low, no clear warning signs. B1: High, caution. B2: not enough evidence. B3: no spam score, but a scam warning |
| ⬜ | `make analyze TEXT="Your OTP code is 482913. Never share it with anyone."` | `no warning`, because a real OTP message is not a scam |
| ⬜ | `make analyze TEXT="Please buy 3 Apple gift cards and send me the codes"` | `WARNING`, because the message asks for money |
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
| ⬜ | Analyze `Call 0900 000 000, the code is 839-201`, press **Save case**, open it in **Saved samples** | The saved text is `Call [PHONE], the code is [CODE]` |
| ⬜ | Press **Clear message**, then **Delete case** | First only the text disappears, then the whole case |
| ⬜ | In **Scan message**, go to page 3 of the history, then press **Start replay** | The list fills up again from the first page and never stays empty |
| ⬜ | Open **Model lab** and read **What the app shows for these messages** | A person decides about 55 of 1,019 messages, or 5.4% |
| ⬜ | As `analyst`, open **Model lab**, then **Simulation**. Set **High from** to 99 and press **Run simulation** | 10 messages need review instead of 7, and `3 messages changed` |
| ⬜ | As `viewer`, open the same page | No simulation can be started, and the menu has no **Audit log** |

### Part 5. Android app

Keep `make dev` running. Connect a phone by USB and run `make phone`.

| Checked | Do this | You should see |
|---|---|---|
| ⬜ | Sign in and analyze the four samples | The same results as in the web app |
| ⬜ | Save a case on the phone and open it in the web app with the same account | The same score, run ID and model version |
| ⬜ | **Replay**: tap a dot, then pinch to zoom | The message behind the dot and why it got its score |
| ⬜ | In the settings of the phone, choose a larger font size and open every tab of the app | No word is cut in two and nothing runs out of the screen |
| ⬜ | On the phone, open Settings, Apps, MessageSafe, Permissions | No SMS permission |

### Part 6. Release and measurements

Stop `make dev` and start the system in Docker: `docker compose up -d --build --wait`.

| Checked | Do this | You should see |
|---|---|---|
| ⬜ | Open <https://localhost:8443>, continue despite the warning, sign in, reload the page | You are still signed in, also in Safari |
| ⬜ | Connect the app to the encrypted address, as described in [part 5 of the guide](RUN_GUIDE.md#encrypted-connection) | The app and the page **Privacy** show the same code. Afterwards **Profile** says `Encrypted: Yes, https` |
| ⬜ | Analyze a message with the word `pineapple`, do not save it, then run `docker compose logs \| grep -c pineapple` and `docker compose exec -T db pg_dump -U messagesafe messagesafe \| grep -c pineapple` | `0` both times |
| ⬜ | Save the same message as a case and run the second command again | Not `0`, which proves that the search works. Delete the case afterwards |
| ⬜ | `curl -skI https://localhost:8443 \| grep -i content-security-policy` | One line with `default-src 'self'`: the browser may only load files from MessageSafe itself |
| ⬜ | Load the database file as described in [database/README.md](../database/README.md) | 1019 messages |
| ⬜ | `docker compose stop`, turn Wi-Fi off, then `docker compose up -d --wait` | Web and phone work as before, the phone through the USB cable |
| ⬜ | `docker compose stop`, install uv as described in [part 3 of the guide](RUN_GUIDE.md#3-without-docker), then `uv run start.py` | `MessageSafe is running`. The web app and the app work as before, with an empty list of saved cases. `Ctrl + C` stops everything |
| ⬜ | `make measure`, with nothing else running | `Same seed: 15 settings, each run 5 times, always gave the same result for every message`. On the main developer's laptop, 95% of the API calls took less than 0.1 seconds, and 95% of the pages less than about 0.5 seconds |

### Part 8. Documents

| Checked | Do this | You should see |
|---|---|---|
| ⬜ | Start from zero and go through the demo script, [in Vietnamese](DEMO_SCRIPT.vi.md) or [in English](DEMO_SCRIPT.md) | Every number is as written. It takes about 11 minutes |
| ⬜ | Run the commands in [part 2 of the API documentation](API.md#2-a-first-try) | The last answer contains `"needs_review":10` |
| ⬜ | Do the scenarios S1 to S10 and C1 to C6 in the test scenarios, [in Vietnamese](TEST_SCENARIOS.vi.md#2-các-kịch-bản) or [in English](TEST_SCENARIOS.md#2-scenarios) | The results in the third column |
| ⬜ | Open the last section of the data, API, test, demo, run and labeling documents, in both languages | The pages that we looked up, what each was used for, and a link that opens |

## 3. What is left

### Part 6. Release and measurements, until Sunday evening

| Status | Task | How to check |
|---|---|---|
| ✅ | One command starts the whole system in Docker | `docker compose up -d --build --wait`, all web scenarios pass |
| ✅ | One command starts the whole system without Docker | `uv run start.py` works on a new Ubuntu 22.04 and 24.04 that has no Docker, Python or Node. All web scenarios pass |
| ✅ | Guide for Windows, macOS and Linux, with and without Docker, and how to install Docker | [English](RUN_GUIDE.md), [Vietnamese](RUN_GUIDE.vi.md) |
| ✅ | Setup from an empty folder | `make setup data train` gives the scores from part 1 |
| ✅ | HTTPS for web and app, both guides updated | All 14 web scenarios pass over https in Chrome and in WebKit, the engine of Safari. The app signs in over https and refuses a certificate it does not know |
| ✅ | Response times | `make measure`, saved in `artifacts/measurements/` |
| ✅ | Same seed, same result | 15 settings, 5 times each, and the same again in Docker |
| ✅ | Nothing stored without saving | The word of an analyzed message is in neither the database nor the logs |
| ✅ | Database file in `database/` | It loads into an empty PostgreSQL 16 and 18. `make dump` writes it again |
| ✅ | Demo without internet | All four scenarios work on web and phone while nothing can reach the internet |
| ✅ | Problems found in the review of 2 January | Missed scams, two numbers in the model lab, an empty history page, masking, large text on phones, browser security. Each has a check in section 2 |
| ⬜ | Tried on a real phone, a Windows computer and a macOS computer, with and without Docker | Parts 4 to 6 of this checklist |
| ⬜ | Final APK, code freeze | After Sunday evening, only bugs are fixed |

### Part 7. Extras, only after part 6, until Monday noon

If time runs short, drop them from the bottom.

| Status | Task | How to check |
|---|---|---|
| ⬜ | Measure the rules on real Vietnamese messages | Scams caught per type, false alarms, agreement of the two labelers. Needs 100 [labeled messages](../data/vi_labeled/LABELING_GUIDE.md). Rules v2 stay unchanged from now on: after a change made with these messages in mind, the result would look better than it is |
| ⬜ | Vietnamese interface | EN/VI switch in web and app, English stays the default |
| ⬜ | Small Transformer | One more row in the model comparison, measured on the same test messages |

### Part 8. Documents and videos, Monday

| Status | Deliverable | Who |
|---|---|---|
| ⬜ | Word report. First ask the lecturer about its language and template | Main developer |
| ✅ | [Data documentation](DATA.md) ([in Vietnamese](DATA.vi.md)) | Main developer |
| ✅ | [API documentation](API.md) ([in Vietnamese](API.vi.md)). The live version is at <http://localhost:8000/docs> | Main developer |
| ✅ | [Test scenarios](TEST_SCENARIOS.md) ([in Vietnamese](TEST_SCENARIOS.vi.md)) | Main developer |
| ✅ | [Demo script](DEMO_SCRIPT.md) ([in Vietnamese](DEMO_SCRIPT.vi.md)), with likely questions and answers | Main developer |
| ⬜ | Timed tasks: 3 to 5 people do 3 tasks on web and phone. Instructions and empty table [in Vietnamese](TEST_SCENARIOS.vi.md#4-đo-thời-gian-làm-tác-vụ) and [in English](TEST_SCENARIOS.md#4-timed-tasks) | Other members |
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
| TLS | <https://localhost:8443>, **Profile** in the app | ✅ |
| API and render times, reproducibility | `make measure` | ✅ |
| Database | [database/](../database/README.md) | ✅ |
| Time to complete tasks on web and mobile | [Timed tasks](TEST_SCENARIOS.md#4-timed-tasks) | ⬜ Part 8 |
| Data documentation, API documentation, test scenarios | [Data](DATA.md), [API](API.md), [tests](TEST_SCENARIOS.md) | ✅ |
| Word report, two videos | Documents | ⬜ Part 8 |
| Optional: Transformer, results by language and scam type | Extras | ⬜ Part 7 |
