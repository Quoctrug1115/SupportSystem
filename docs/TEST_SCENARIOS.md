# Test scenarios

*Bản tiếng Việt: [TEST_SCENARIOS.vi.md](TEST_SCENARIOS.vi.md)*

This document lists what was tested in MessageSafe, how to repeat it, and what the team still has to try. Parts 2, 3 and 4
need no programming knowledge. Start MessageSafe first, as described in the [run guide](RUN_GUIDE.md).

1. [How MessageSafe is tested](#1-how-messagesafe-is-tested)
2. [Scenarios](#2-scenarios)
3. [Devices that still have to be tried](#3-devices-that-still-have-to-be-tried)
4. [Timed tasks](#4-timed-tasks)
5. [What these tests do not show](#5-what-these-tests-do-not-show)
6. [Sources](#6-sources)

## 1. How MessageSafe is tested

| What | How many | Run it with |
|---|---|---|
| Data, models, scam rules, simulation, start without Docker | 192 tests | `make test` |
| API and database: roles, privacy, saved cases, simulations, updates | 74 tests | `make test` |
| Parts of the web app | 14 tests | `make test` |
| Screens and connection of the Android app | 29 tests | `make test` |
| The finished web app in a real Chrome, as a user would use it | 17 scenarios | `make e2e` |
| The finished app on a phone or an emulator | 19 steps of the demo | `make e2e-mobile` |
| Response times, and that a seed always gives the same result | 1 minute | `make measure` |

- The commands work on Linux and macOS, after the setup in [part 6 of the run guide](RUN_GUIDE.md#6-changing-the-code).
- The tests create their own databases, so they never touch saved cases.
- The browser scenarios also pass in WebKit, the engine of Safari.

## 2. Scenarios

**Result:** ✅ means passed on 2 January 2027 with model v1 and rules v2, on Ubuntu with Chrome and on an Android emulator.

**Automatic test:** names that start with `test_` are in `backend/tests/`, names that end with `.spec.ts` in `web/e2e/`,
names that end with `.dart` in `mobile/`. "By hand" means that there is no automatic test.

### D. The four demo scenarios

In the web app open **Scan message**, in the Android app **Home**. Choose the sample, then press **Analyze sample**.

| ID | Sample | You should see | Automatic test | Result |
|---|---|---|---|---|
| D1 | Scenario A: **Everyday English message** | Spam score Low, 1 / 100. No scam warning. "No clear warning signs" | `test_demo_scenarios`, `scenarios.spec.ts`, `app_test.dart` | ✅ |
| D2 | Scenario B1: **English prize spam** | Spam score High, 99 / 100. Scam warning with two signs: a prize and time pressure. "Caution: check the source" | The same | ✅ |
| D3 | Scenario B2: **Too short to judge** | "Not enough evidence" and no number. No scam warning. "Review it yourself" | The same | ✅ |
| D4 | Scenario B3: **Fake bank asking for an OTP, in Vietnamese** | "Made up for this demo". No spam score, because the model only knows English. Scam warning with five signs. "Verify the source" | The same | ✅ |

### S. Checking other messages

Paste the message into **Message to check** and press **Analyze sample**.

| ID | Message | You should see | Automatic test | Result |
|---|---|---|---|---|
| S1 | `Your OTP code is 482913. Never share it with anyone.` | No scam warning. A real code message only informs | `test_normal_messages_get_no_warning` | ✅ |
| S2 | `Your OTP is 123456. Now send this OTP to our agent` | Scam warning: "Asks for a code, password or card details" | `test_a_genuine_notice_does_not_hide_a_request` | ✅ |
| S3 | `Please buy 3 Apple gift cards and send me the codes` | Spam score Low, and still a scam warning. The two results do not influence each other | `test_scam_wording_gets_a_warning`, `test_the_two_results_do_not_influence_each_other` | ✅ |
| S4 | `Chuc mung ban da trung thuong xe may. Nop phi ho so 500.000d de nhan giai` | Scam warning, although the Vietnamese accents are missing | `test_vietnamese_works_without_accents` | ✅ |
| S5 | `Your bank is closed today, this is urgent` | Two signs, but no warning: "These signs alone are too weak for a warning" | `test_weak_signs_alone_are_not_enough` | ✅ |
| S6 | `Ultimately tor motive tui achieve korli.` | "Not enough evidence". The model does not know most of these words | `test_no_score_without_enough_evidence` | ✅ |
| S7 | Any English message. Open **How the score adds up** | The starting point and the phrases add up to the total | `test_explanation_adds_up_to_the_score` | ✅ |
| S8 | A text with more than 2,000 characters | The field keeps the first 2,000. The result appears at once | `test_hostile_input_stays_fast` | ✅ |
| S9 | `You spent $45.20 at Starbucks. Reply STOP to end alerts.` | Spam score High, although the message is normal. The training data is too old to know such messages | By hand | Known limit |
| S10 | `Your OTP is 482913. Never share it with anyone. To cancel the payment, reply with this code now` | Spam score Uncertain and "Review it yourself", but no scam warning, although this is a scam. It imitates a real code message too well for the rules | By hand | Known limit |

### C. Saved cases

| ID | Do this | You should see | Automatic test | Result |
|---|---|---|---|---|
| C1 | Analyze `Call 0900 000 000, the code is 839-201`. Press **Save case**, choose **Checking source**, enter a reason with a phone number, press **Save case** | In **Saved samples**, **My cases**: `Call [PHONE], the code is [CODE]`. The number in the reason is masked too | `test_saving_masks_personal_details`, `scenarios.spec.ts` | ✅ |
| C2 | Open the case, choose **Spam**, press **Save changes** | "MSG-001 updated", and the new decision in the list | By hand | ✅ |
| C3 | Press **Clear message** and confirm | The text is gone. The score, the decision and the reason stay | `test_clearing_removes_the_text_but_keeps_the_decision`, `scenarios.spec.ts` | ✅ |
| C4 | Press **Delete case** and confirm | The whole case is gone | `test_deleting_removes_the_whole_case`, `scenarios.spec.ts` | ✅ |
| C5 | Save several cases and use the filters above the list | Only the matching cases | `test_filters_pages_and_summary` | ✅ |
| C6 | Press **Export log** | A file `messagesafe-cases.csv` with every decision and reason, without the message texts | `test_export_is_a_safe_decision_log` | ✅ |
| C7 | Save a case in the Android app, then open **My cases** in the web app with the same account. If it is open already, reload the page | The same number, score, decision and versions | By hand | ✅ |
| C8 | Save a case, let an admin change a rule (A6), open the case again | The old result, with the old version of the rules | `test_a_case_keeps_its_result_when_the_rules_change` | ✅ |

### R. Simulations

Sign in as `analyst`. R2 to R8 are in **Model lab**, **Simulation**.

| ID | Do this | You should see | Automatic test | Result |
|---|---|---|---|---|
| R1 | In **Scan message**, press **Start replay**, then **Pause** | The messages arrive one after another, and the numbers above grow | `scenarios.spec.ts` | ✅ |
| R2 | Set **High from** to 99, press **Run simulation** | **To review** goes from 7 to 10. "3 messages changed" | `simulation.spec.ts`, `test_what_if_comparison` | ✅ |
| R3 | Press **Run simulation** again with the same settings | "Exactly the same result as RUN-002 for every message" | `test_same_settings_give_the_same_result` | ✅ |
| R4 | Press **Repeat with 30 seeds** | The average of 30 selections of messages, with the lowest and the highest value | `simulation.spec.ts`, `test_sweep_and_thresholds` | ✅ |
| R5 | Set the cost of **missed spam** to 50, press **Suggest thresholds** | **Low up to** changes to 2 | `simulation.spec.ts` | ✅ |
| R6 | Set **Count** to 1000 and **Spam %** to 90, press **Run simulation** | A sentence that explains why: only 119 spam messages are available | `test_impossible_settings_get_a_clear_answer` | ✅ |
| R7 | Press **Export CSV** | A file with one line for each of the 160 messages | `test_run_export` | ✅ |
| R8 | Write a note, press **Save note**, reload the page, choose the run again | The note is still there | `simulation.spec.ts` | ✅ |

### A. Accounts and roles

| ID | Do this | You should see | Automatic test | Result |
|---|---|---|---|---|
| A1 | Sign in with a wrong password, then with a name that does not exist | The same answer both times, so nobody can find out which names exist | `test_wrong_password_and_unknown_user_look_the_same` | ✅ |
| A2 | Enter a wrong password five times | The account name is blocked for one minute | `test_five_wrong_passwords_lock_the_account_for_a_minute` | ✅ |
| A3 | Sign in as `viewer`, open **Model lab**, **Simulation** | No simulation can be started, and the menu has no **Audit log** | `pages.spec.ts`, `test_roles` | ✅ |
| A4 | Reload the page | You are still signed in. In Safari only with <https://localhost:8443> | `pages.spec.ts` | ✅ |
| A5 | Sign in with two browsers. In one, open **Privacy** and sign the other one out | The other browser has to sign in again | `test_signing_out_another_device` | ✅ |
| A6 | As `admin`, open **Safety guide**, **Change rules**. Switch off **Contains a link or a QR code**, give a reason, save | A new version of the rules, and an entry **Rules changed** in the **Audit log** | `admin.spec.ts` | ✅ |
| A7 | Call any function of the API without signing in | 401 | `test_every_endpoint_needs_a_sign_in` | ✅ |
| A8 | Use a copied refresh token a second time | The whole session ends | `test_using_an_old_refresh_token_ends_the_session` | ✅ |

Changed rules count for everyone. After A6, start from zero before the demo, as described in the
[run guide](RUN_GUIDE.md#later-with-docker). Otherwise the numbers in the demo script no longer fit.

### P. Privacy and security

| ID | Do this | You should see | Automatic test | Result |
|---|---|---|---|---|
| P1 | Analyze a message with the word `pineapple`, do not save it, then search the database and the logs ([commands](PLAN.md#part-6-release-and-measurements)) | The word is in neither of them | `test_analyzing_leaves_no_trace` | ✅ |
| P2 | Save a case as `viewer`, then look for it as `admin` | The admin cannot see it | `test_cases_are_private_even_from_the_admin` | ✅ |
| P3 | Save a case with a reason, then open the **Audit log** as `admin` | Who saved which case and when, without text and reason | `test_audit_log_has_no_message_text_or_notes` | ✅ |
| P4 | Open every page and watch the network traffic | No request goes to another website | `pages.spec.ts` | ✅ |
| P5 | Look at the headers of every answer | The browser may only run the code of MessageSafe, and no other site can show it in a frame | `test_privacy.py`, `test_local.py` | ✅ |
| P6 | Connect the app to a server with an unknown certificate | The app shows its code and sends nothing until you confirm. Another server at the same address gets nothing | `certificate_test.dart` | ✅ |
| P7 | On the phone, open Settings, Apps, MessageSafe, Permissions | No SMS permission. The app only asks for internet access | By hand | ✅ |
| P8 | Search the database file for passwords and user data | There are none | `test_database_file.py` | ✅ |

### M. Data and models

| ID | Do this | You should see | Automatic test | Result |
|---|---|---|---|---|
| M1 | `make data` | 5574 messages, 5096 left without duplicates, split into 3058, 1019 and 1019 | `test_every_source_row_is_read`, `test_split_sizes_and_class_balance` | ✅ |
| M2 | Look for duplicates and for texts with both labels | There are none | `test_no_duplicates_or_conflicting_labels_remain` | ✅ |
| M3 | Compare training, validation and test | No group of similar messages is in two parts | `test_clusters_never_cross_splits`, `test_no_lookalike_of_a_held_out_message_is_in_train` | ✅ |
| M4 | `make train` twice | The same scores both times | `test_training_again_gives_the_same_numbers` | ✅ |
| M5 | Calculate the scores again with scikit-learn | The same values | `test_metrics_match_scikit_learn` | ✅ |
| M6 | Compare the exported model with the trained one | The same probability for every message | `test_exported_table_matches_scikit_learn` | ✅ |
| M7 | Check where the demo messages come from | The real ones are from the test part and masked, the made-up ones are marked | `test_uci_samples_come_from_the_test_split_and_are_masked`, `test_made_up_samples_are_marked_as_demo` | ✅ |
| M8 | `make rules` | One false alarm in 900 normal test messages | `test_rules_report_is_up_to_date` | ✅ |
| M9 | Check which messages the simulations use | Only validation messages, never the test part | `test_pool_is_the_validation_split_only` | ✅ |

### F. Android app

| ID | Do this | You should see | Automatic test | Result |
|---|---|---|---|---|
| F1 | The whole demo: sign in, D1 to D4, save, clear and delete a case, replay, other threshold, sign out | The same results as in the web app | `make e2e-mobile` | ✅ |
| F2 | Choose the largest font size in the settings of the phone | No word is cut in two, and nothing runs out of the screen | `large_text_test.dart` | ✅ |
| F3 | In **Replay**, tap a dot, then pinch with two fingers | The tap opens the message, the pinch zooms. One finger still scrolls the page | `app_test.dart` | ✅ |
| F4 | Stop MessageSafe on the computer and use the app | "The server cannot be reached". After a new start you are still signed in | `client_test.dart` | ✅ |
| F5 | In the web app, open **Privacy** and sign the phone out | The app returns to the sign-in page and shows nothing of the user any more | `app_test.dart` | ✅ |

### I. Installation

| ID | Do this | You should see | Automatic test | Result |
|---|---|---|---|---|
| I1 | Follow [part 2 of the run guide](RUN_GUIDE.md#2-with-docker) in an empty folder | `Healthy` three times, then D1 to D4 work | By hand | ✅ |
| I2 | Follow [part 3 of the run guide](RUN_GUIDE.md#3-without-docker) on a new Ubuntu 22.04 and 24.04 | `MessageSafe is running`, then D1 to D4 work | By hand | ✅ |
| I3 | Turn the internet off and start again | D1 to D4 work in the web app and on the phone | By hand | ✅ |
| I4 | Update an older version that has saved cases | The cases and their results stay. New rules and a new demo session are added | `test_new_rules_arrive_and_old_results_stay` | ✅ |
| I5 | Load the [database file](../database/README.md) into an empty PostgreSQL 16 and 18 | 1019 messages | By hand | ✅ |
| I6 | Start MessageSafe without Docker while it is already running | A message that says which port is in use and what to do | `test_a_used_port_gives_a_message_that_helps` | ✅ |

### T. Speed

Measured with `make measure` on the laptop of the main developer (Intel Core i5-1335U, 15 GB of memory), without a network in
between. The second number means that 95% of the calls were at least this fast.

| API call | Median | 95% | Web app | Median | 95% |
|---|---|---|---|---|---|
| Analyze a message | 13 ms | 17 ms | Open **Scan message** | 177 ms | 209 ms |
| Save a case | 17 ms | 24 ms | Open **My cases** | 104 ms | 136 ms |
| New simulation, 160 messages | 42 ms | 54 ms | Open **Test results** | 412 ms | 442 ms |
| Compare two simulations | 21 ms | 34 ms | Open **Simulation** | 460 ms | 473 ms |
| Repeat with 30 seeds | 26 ms | 33 ms | Press **Analyze sample** | 46 ms | 48 ms |
| Suggest thresholds | 36 ms | 40 ms | Press **Run simulation** | 192 ms | 260 ms |
| Sign in | 79 ms | 92 ms | | | |

For comparison: an answer within 0.1 seconds feels immediate, and within 1 second it does not interrupt the thoughts of the
user. All API calls are below the first limit, and everything in the web app is below the second.

Signing in is slow on purpose, because checking a password must take time. All numbers are in
[measurements.json](../artifacts/measurements/measurements.json). The same file shows that 15 settings, each run five times,
always gave the same result for every message.

## 3. Devices that still have to be tried

So far, MessageSafe ran only on Linux and on an Android emulator. Write down who tried it and when. If something does not
work, send a screenshot to the main developer.

| Device | Scenarios | Tried by, date | Result |
|---|---|---|---|
| Real Android phone with a USB cable | D1 to D4, C7, R2, F2 to F5, P7 | | ⬜ |
| The same phone over Wi-Fi without a cable ([how to](RUN_GUIDE.md#encrypted-connection)) | D1 to D4, P6 | | ⬜ |
| Windows with Docker | I1, D1 to D4, C1, R2 | | ⬜ |
| Windows without Docker | I2, D1 to D4, C1, R2 | | ⬜ |
| macOS with Docker | I1, D1 to D4, C1, R2 | | ⬜ |
| macOS without Docker | I2, D1 to D4, C1, R2 | | ⬜ |
| Safari on macOS, <https://localhost:8443> | D1 to D4, A4 | | ⬜ |

## 4. Timed tasks

**What we want to know:** how long people need for typical tasks in the web app and in the Android app, and where they get
stuck.

**Who:** 3 to 5 people who have not used MessageSafe before. Two members of the team: one reads the tasks aloud, one
measures the time.

**Before each person:**

1. Sign in as `analyst` in both apps. Press **Reset demo** in the web app. This deletes the cases and simulations of the
   person before.
2. Explain in two sentences what MessageSafe is for. Do not show how it works.
3. Every second person starts with the phone. People are faster the second time, and this evens it out.

**The tasks.** Read them aloud exactly like this. Start the clock after the last word, and stop it when the person gives the
answer.

| Task | Web app | Android app | Right answer |
|---|---|---|---|
| 1. Judge a message | "Open the sample *Fake bank asking for a code, in English*. What does the system advise, and what is one reason?" | "Open the sample *Child with a new phone number, in Vietnamese*. What does the system advise, and what is one reason?" | "Verify the source", and any sign from the list |
| 2. Save and clean up | "Save this message as *Checking source*, with a reason. Then find it in the saved cases and remove its text." | The same | The case is there, and its text is cleared |
| 3. Try another setting | "In the simulation, a message should count as high only from 99. How many messages does a person have to review then?" | "In the replay, a message should count as high only from 99. How many messages change?" | Web app: 10. Android app: 3 |

- Do not help. If the person asks, say "What would you try?". After 3 minutes, stop and go on with the next task.
- You may translate an English word on the screen, because this is not a test of English. Write the word down.
- At the end, ask: "A message has a high spam score and no scam warning. Does the system say that it is a scam?" The right
  answer is no.

**Results.** Write the seconds, or `X` if the task was not finished.

| Person | Started with | Web 1 | Web 2 | Web 3 | Phone 1 | Phone 2 | Phone 3 | Question right? | What was difficult |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Web app | | | | | | | | |
| 2 | Phone | | | | | | | | |
| 3 | Web app | | | | | | | | |
| 4 | Phone | | | | | | | | |
| 5 | Web app | | | | | | | | |
| **Median** | | | | | | | | | |

For the report: the median of each task, how many people finished it, and the most frequent difficulty. With 3 to 5 people,
the numbers show problems, but they prove nothing about all users. Reliable numbers need at least 20 people.

## 5. What these tests do not show

- **How many real scams the rules find.** This public data has no scam labels. This needs the Vietnamese messages that the
  team collects ([data documentation](DATA.md#8-vietnamese-messages)). S10 is an example that they miss.
- **How good the model is on messages of today.** The data was published in 2011. S9 is an example of a mistake.
- **How the system behaves with many users at the same time.** It was measured with one user on one computer.
- **Whether everything works on real phones, Windows and macOS.** See part 3.

## 6. Sources

All pages were opened on 2 January 2027. We measured the results and times in this document ourselves.

| Source | Used for |
|---|---|
| [Browsers](https://playwright.dev/docs/browsers), Playwright | Part 1: the WebKit of Playwright is very close to Safari but not the same, so the real Safari still has to be tried |
| [Authentication Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html), OWASP | A1 and A2: the same answer for a wrong name and a wrong password, and a block after several wrong ones |
| [RFC 9700, section 4.14](https://www.rfc-editor.org/rfc/rfc9700.html#section-4.14), IETF | A8: a second use shows that a token was copied |
| [Content Security Policy](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CSP), MDN | P5: what the headers prevent |
| [Understanding Resize Text](https://www.w3.org/WAI/WCAG22/Understanding/resize-text.html), W3C | F2: text must stay complete and readable up to 200% |
| [Response Times: The 3 Important Limits](https://www.nngroup.com/articles/response-times-3-important-limits/), Nielsen Norman Group | T: the limits of 0.1 and 1 second |
| [Why You Only Need to Test with 5 Users](https://www.nngroup.com/articles/why-you-only-need-to-test-with-5-users/), Nielsen Norman Group | Part 4: a few people already show most of the problems |
| [How Many Test Users in a Usability Study?](https://www.nngroup.com/articles/how-many-test-users/), Nielsen Norman Group | Part 4: reliable numbers need at least 20 people |
| [Between-Subjects vs. Within-Subjects Study Design](https://www.nngroup.com/articles/between-within-subjects/), Nielsen Norman Group | Part 4: why the order of web app and phone changes |
