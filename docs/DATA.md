# Data documentation

*Bản tiếng Việt: [DATA.vi.md](DATA.vi.md)*

This document describes the data of MessageSafe: where the messages come from, what was wrong with them, how they were
prepared, which files and tables hold them, and what they cannot tell us.

**In short:** the spam model learns from 5,574 public English text messages. Without duplicates, 5,096 are left. They are
split into three parts so that no part contains a near copy of a message from another part. The scam warnings do not learn
from data. They are hand-written rules, because this public data has no scam labels.

1. [Source](#1-source)
2. [What we found in the raw file](#2-what-we-found-in-the-raw-file)
3. [Preparation, step by step](#3-preparation-step-by-step)
4. [Shared tokens and masks](#4-shared-tokens-and-masks)
5. [Training, validation and test](#5-training-validation-and-test)
6. [Files](#6-files)
7. [Demo messages](#7-demo-messages)
8. [Vietnamese messages](#8-vietnamese-messages)
9. [Database](#9-database)
10. [Versions, and how to make the data again](#10-versions-and-how-to-make-the-data-again)
11. [Limits](#11-limits)
12. [Sources](#12-sources)

## 1. Source

| | |
|---|---|
| Name | UCI SMS Spam Collection |
| Page | <https://archive.ics.uci.edu/dataset/228/sms+spam+collection> |
| Authors | Tiago A. Almeida and José María Gómez Hidalgo |
| License | CC BY 4.0: it may be used and changed if the authors are named |
| Citation | Almeida, T. & Hidalgo, J. (2011). SMS Spam Collection [Dataset]. UCI Machine Learning Repository. <https://doi.org/10.24432/C5CC84> |
| Language | English, mostly from the United Kingdom and Singapore |
| Size | 5,574 messages: 4,827 ham (86.6%) and 747 spam (13.4%) |
| Format | One message per line: the label, a tab, the text. No header |

The authors collected the messages from four places:

| Place | Ham | Spam |
|---|---|---|
| Grumbletext, a British website where people report spam | | 425 |
| The PhD thesis of Caroline Tagg | 450 | |
| NUS SMS Corpus, messages of volunteers in Singapore, mostly students | 3,375 | |
| SMS Spam Corpus v.0.1 Big | 1,002 | 322 |

**What the labels mean:** `ham` is a normal message, `spam` is an unwanted one. They are **not** fraud labels. Much of the
spam is plain advertising, and nobody marked which messages are scams. MessageSafe therefore never uses these labels to
say how many scams it finds.

## 2. What we found in the raw file

`make data` runs these checks every time and stops if the file is not the expected one.

| Check | Result | What we do |
|---|---|---|
| Is the file complete? | 5,574 lines | The usual way to read it, `pandas.read_csv`, loses 2 lines because of single quotation marks. We turn the handling of quotes off |
| Same message more than once | 403 exact copies, 477 when capital letters, punctuation and numbers are ignored | Keep the first one only. Copies in two parts would make the test too easy |
| Same text with both labels | 0 | Nothing to do |
| Messages without a word | 2, both only smileys | Left out |
| Wrong characters | 50 quotation marks, apostrophes and dashes are stored in the old Windows encoding, and HTML codes such as `&amp;` are left over | Repaired |
| Details removed by the authors | 236 ham messages contain marks such as `<#>` or `<TIME>` in place of a number, no spam message does | Treated like a real number. Otherwise the model would learn that these marks mean ham |
| Few spam messages | 13.4% | Logistic Regression and Linear SVM give spam more weight in training. We judge the models by Macro-F1, not by accuracy |

Ham and spam look different, which is why a simple model works well on them:

| | Ham | Spam |
|---|---|---|
| Median length | 52 characters | 149 characters |
| Contains a phone number | 0.1% | 55.4% |
| Contains an amount of money | 0.3% | 53.3% |
| Contains a number of five or six digits, as in "text WIN to 87121" | 0.0% | 33.5% |
| Contains a link | 0.3% | 18.2% |
| Contains an email address | 0.0% | 0.8% |

**No message contains "OTP", "one time password" or "verification code".** A model trained on this data cannot learn the
scams that are common today. This is the main reason why the scam warnings are separate rules.

## 3. Preparation, step by step

| Step | What happens | Messages left |
|---|---|---|
| 1. Download | The file must have the expected SHA-256 checksum | 5,574 |
| 2. Clean | Repair the encoding, remove invisible characters and repeated spaces. This is the text that people see | 5,574 |
| 3. Normalize | Lowercase without punctuation. Phone numbers, links, amounts and other numbers become shared tokens. The model only sees this version | 5,574 |
| 4. Remove duplicates | One message for each normalized text, none without words | 5,096 |
| 5. Group | Messages with similar content get the same group number | 5,096 in 4,548 groups |
| 6. Split | Whole groups go to training, validation or test | 3,058 + 1,019 + 1,019 |

The code is in [dataset.py](../backend/messagesafe/dataset.py), [textnorm.py](../backend/messagesafe/textnorm.py) and
[split.py](../backend/messagesafe/split.py).

**Why we group similar messages.** Spammers send the same text many times with another number or prize. After removing
exact duplicates, 300 of the 597 spam messages still have a near copy, and the largest group holds 26 versions of one
prize message. With a random split, the model would meet near copies of its training messages in the test. We compared
both ways with 10 different seeds:

| Split | Macro-F1 | Normal messages wrongly called spam |
|---|---|---|
| Random | 0.980 | 0.32% |
| By group, as in MessageSafe | 0.976 | 0.48% |

The random split makes the model look better than it is, so all our results use the split by group.

Two messages are in the same group if their similarity is at least 0.6, measured with TF-IDF on pieces of 3 to 5
characters. Groups are joined in a chain: if A is similar to B and B to C, all three belong together. With 0.5 or 0.7 the
Macro-F1 changes by less than 0.002, so the result does not depend on this choice.

## 4. Shared tokens and masks

There are two kinds of replacement, for two different reasons.

**Tokens, for the model.** The model should learn "contains a phone number", not one particular number.

| In the message | The model sees | The app shows |
|---|---|---|
| `Call 08001234567 now` | `call xxphone now` | [phone] |
| `Visit http://win.example.com/abc` | `visit xxurl` | [link] |
| `Write to bob@example.com` | `write to xxemail` | [email] |
| `Win £1,000 cash` | `win xxmoney cash` | [money] |
| `Send STOP to 87121` | `send stop to xxcode` | [code] |
| `See you at 7` | `see you at xxnum` | [number] |

**Masks, for privacy.** They replace personal details in every text that is stored in the database or in Git.

| Mask | Replaces |
|---|---|
| `[PHONE]` | Phone numbers |
| `[LINK]`, `[EMAIL]` | Links and email addresses |
| `[CODE]` | Codes such as `839-201` or the number after "the code is" |
| `[PASSWORD]` | The word after "password is" and similar phrases |
| `[NUMBER]` | Other numbers with four or more digits |

Amounts of money stay, because they help to judge the message. **Names and home addresses are not recognized.** The app
says so on the page **Privacy** and before a case is saved.

Masks do not change a result: the message is judged first, then masked, and the marked words are moved to their new
position.

## 5. Training, validation and test

| Part | Messages | Ham | Spam | Groups | Used for |
|---|---|---|---|---|---|
| Training | 3,058 | 2,699 | 359 | 2,729 | Choosing the settings of each model by cross-validation, then training and calibrating it. Writing the scam rules |
| Validation | 1,019 | 900 | 119 | 910 | Checking the thresholds and the scam rules, and all simulations in the app |
| Test | 1,019 | 900 | 119 | 909 | The results that we report. Also 8 of the demo messages |

- The method is `StratifiedGroupKFold` from scikit-learn with seed 42. It keeps the groups together and the share of
  spam equal, 11.7% in each part.
- The simulations use the validation part on purpose. If users could tune the thresholds on the test part, the reported
  results would no longer be honest.
- No group is in two parts. Automatic tests check this, and also that no message in training looks like one in
  validation or test.

## 6. Files

| File | Contents | In Git |
|---|---|---|
| `data/raw/uci_sms/sms_spam_collection.zip` | The file from UCI, unchanged, 203,415 bytes | No, `make data` downloads it |
| `data/processed/uci-sms-v1.parquet` | All 5,096 messages with their part. The texts are not masked | No, `make data` writes it |
| `data/processed/uci-sms-v1.manifest.json` | The version: source, checksum, license, all checks and sizes from sections 2, 3 and 5 | Yes |
| `data/processed/simulation_pool.json` | The 1,019 validation messages, masked. The simulations use them | Yes |
| `data/samples/samples.toml` | The 16 demo messages | Yes |
| `data/vi_labeled/` | Templates and a guide for collecting Vietnamese messages | Yes, without the collected messages |
| `artifacts/v1/nb.json`, `logreg.json`, `svm.json` | The three models: a weight for each of 8,349 words and word pairs | Yes |
| `artifacts/v1/metrics.json` | Everything that was measured for the three models | Yes |
| `artifacts/v1/timing.json` | Training time and time per message | Yes |
| `artifacts/v1/predictions.parquet` | The probability from each model for every validation and test message, without text | Yes |
| `artifacts/v1/rules_report.json` | How often each scam rule fires on the validation and test messages | Yes |
| `artifacts/studies/phase1.json` | The comparisons of section 3, and words against words with characters | Yes |
| `artifacts/measurements/measurements.json` | Response times, and the result code of each measured seed | Yes |

Columns of `uci-sms-v1.parquet`:

| Column | Type | Meaning |
|---|---|---|
| `msg_id` | text | `UCI-0001` to `UCI-5574`, the line in the raw file |
| `label` | text | `ham` or `spam` |
| `text` | text | The message after step 2 |
| `norm` | text | The message after step 3 |
| `cluster_id` | whole number | The group of similar messages |
| `split` | text | `train`, `validation` or `test` |

Columns of `predictions.parquet`: `msg_id`, `label`, `cluster_id`, `split`, and the calibrated probability of spam from
each model in `p_nb`, `p_logreg` and `p_svm`, from 0 to 1.

## 7. Demo messages

The app offers 16 prepared messages. Eight are real messages from the UCI test part, masked. Eight are made up, carry the
mark **DEMO** in the app and are **never used to measure anything**.

| ID | Title | Source | UCI label |
|---|---|---|---|
| S01 | Everyday English message (scenario A) | UCI-1967 | ham |
| S02 | English prize spam (scenario B1) | UCI-2955 | spam |
| S03 | Too short to judge (scenario B2) | UCI-4701 | ham |
| S04 | Fake bank asking for an OTP, in Vietnamese (scenario B3) | Made up | |
| S05 | Spam without any scam sign | UCI-1197 | spam |
| S06 | A miss: labelled spam, but the model scores it low | UCI-3420 | spam |
| S07 | The model is not sure about this spam | UCI-4214 | spam |
| S08 | A normal message that looks like an ad | UCI-1291 | ham |
| S09 | A language the model does not know | UCI-2571 | ham |
| S10 | Fake bank asking for a code, in English | Made up | |
| S11 | Genuine OTP notice, in English | Made up | |
| S12 | Genuine OTP notice, in Vietnamese | Made up | |
| S13 | Child with a new phone number, in Vietnamese | Made up | |
| S14 | Prize that needs a fee, typed without accents | Made up | |
| S15 | Easy job with high pay, in Vietnamese | Made up | |
| S16 | Fake police threat, in Vietnamese | Made up | |

The made-up messages use `0900 000 000` and `0000000000` in place of phone and account numbers, and addresses under
`example.com`, a name that is reserved for examples. Nothing in MessageSafe sends a message, calls a number or opens a link.

## 8. Vietnamese messages

The team collects real Vietnamese messages to measure the scam rules, because no number so far says how many real scams
they find. **This set is not finished yet.** The goal is at least 100 messages, half normal and half suspicious.

- Only real messages count, from the phones of the team or from public warnings that quote them.
- Two people label every message without seeing each other's answers. How often they agree is part of the result.
- `messages.csv` has the columns `id`, `text`, `source`. Each person fills in a file with `id`, `label` (`normal` or
  `suspicious`) and `scam_type`.
- The scam types are `otp_request`, `account_threat`, `money_transfer`, `prize`, `job_loan`, `link_app`,
  `family_emergency` and `other`.
- Names, phone numbers and account numbers must be replaced before a message enters the file. The collected files stay in
  `data/vi_labeled/private/`, which Git ignores.
- The rules were frozen as version v2 before the collection. They must not be changed after reading these messages,
  otherwise the result would look better than it is.

The details are in the [labeling guide](../data/vi_labeled/LABELING_GUIDE.md)
([tiếng Việt](../data/vi_labeled/LABELING_GUIDE.vi.md)).

## 9. Database

PostgreSQL 16 holds 11 tables. Web and app read and write them through the same API, so both always show the same data.
How to load a copy into another server: [database/README.md](../database/README.md).

```mermaid
erDiagram
    model_versions ||--o{ cases : "used by"
    users |o--o{ audit_log : does
    users ||--o{ sessions : "signs in"
    ruleset_revisions ||--o{ runs : "used by"
    samples |o--o{ cases : "saved from"
    users |o--o{ runs : starts
    users |o--o{ ruleset_revisions : changes
    model_versions ||--o{ runs : "used by"
    runs ||--o{ run_items : has
    messages ||--o{ run_items : "judged in"
    users ||--o{ cases : saves
    dataset_versions ||--o{ messages : contains
    runs |o--o{ cases : "saved from"
    runs |o--o{ runs : "what-if of"
    ruleset_revisions ||--o{ cases : "used by"
    dataset_versions ||--o{ model_versions : "trained on"
```

All times are stored with their time zone. Probabilities and thresholds go from 0 to 1, scores from 1 to 99.

### Versions

| Table | Column | Meaning |
|---|---|---|
| `dataset_versions` | `version` (key) | `uci-sms-v1` |
| | `manifest` | The manifest file from section 6 |
| `model_versions` | `version` (key) | `v1` |
| | `dataset_version` | The data it was trained on |
| | `default_model` | `logreg` |
| | `low`, `high` | The default thresholds, 0.1 and 0.9 |
| | `report` | Everything that was measured, shown in **Model lab** |
| `ruleset_revisions` | `id` (key), `version` | `v2`, or for example `v2-r2` after a change by an admin |
| | `settings` | Only the differences from the rule file, such as a rule that is switched off |
| | `note`, `created_by`, `created_at` | Why, who and when |

A change to the rules always adds a row. Saved cases and simulations keep the version they were made with.

### Messages

| Table | Column | Meaning |
|---|---|---|
| `messages` | `id` (key) | `UCI-0001` and so on |
| | `dataset_version`, `label`, `text` | `ham` or `spam`, and the masked text |
| `samples` | `id` (key), `title`, `text` | The demo messages from section 7 |
| | `source` | `uci_test` or `made_up` |
| | `scenario`, `msg_id`, `label`, `translation` | Empty where they do not apply |

### People and access

| Table | Column | Meaning |
|---|---|---|
| `users` | `id` (key), `username`, `name` | |
| | `role` | `viewer`, `analyst` or `admin` |
| | `password_hash` | Argon2. The password itself is never stored |
| | `active`, `created_at` | An inactive account cannot sign in |
| `sessions` | `id` (key), `user_id`, `client` | One signed-in device: `web`, `mobile` or `docs` |
| | `refresh_number`, `refreshed_at` | Only the newest refresh token is valid |
| | `created_at`, `expires_at`, `revoked_at` | `revoked_at` is set when the device is signed out |
| `audit_log` | `id` (key), `at` | |
| | `user_id`, `username` | The name stays even if the account is deleted |
| | `action`, `target` | For example `case_saved`, `MSG-001` |
| | `detail` | Settings and counts, never message text or notes |

### Results

| Table | Column | Meaning |
|---|---|---|
| `runs` | `id` (key) | Shown as `RUN-001` |
| | `owner_id` | Empty for the demo run that comes with the system |
| | `parent_id` | The run that this one is a what-if of |
| | `seed`, `size`, `spam_rate`, `model`, `low`, `high` | The settings |
| | `cost_missed_spam`, `cost_false_alarm`, `cost_manual_review` | The costs |
| | `model_version`, `ruleset_version` | The versions |
| | `summary` | Counts and costs, shown as tiles and charts |
| | `fingerprint` | A short code of all results. The same code means the same result for every message |
| | `duration_ms`, `note`, `created_at` | |
| `run_items` | `run_id`, `position` (key) | The place of the message in the run |
| | `at_seconds` | The simulated time of arrival, in seconds since the start of the run |
| | `msg_id` | The message |
| | `language`, `level`, `score` | `score` is empty if there is not enough evidence |
| | `points`, `signs`, `warned` | The scam warning |
| | `recommendation` | What the system advised |
| `cases` | `id` (key) | Shown as `MSG-001` |
| | `owner_id` | Only this person can see the case |
| | `sample_id`, `run_id`, `msg_id` | Where the message comes from. All empty if it was typed in |
| | `text` | Masked. Empty after **Clear message** |
| | `phrases`, `signs` | What influenced the result, with the position in the text |
| | `language`, `level`, `score`, `probability`, `scores`, `why_insufficient` | The spam result |
| | `points`, `warned`, `recommendation` | The scam warning and the advice |
| | `model`, `low`, `high`, `model_version`, `ruleset_version` | The settings and versions |
| | `decision` | What the person decided: `pending`, `safe`, `spam` or `checking` |
| | `note`, `created_at`, `updated_at` | The reason is masked like the text |

The values that several columns share:

| Column | Values |
|---|---|
| `level` | `low`, `uncertain`, `high`, `insufficient` (not enough evidence) |
| `language` | `en`, `vi`, `unknown` |
| `model` | `nb` (Naive Bayes), `logreg` (Logistic Regression), `svm` (Linear SVM) |
| `recommendation` | `no_action`, `review`, `verify_source`, `caution`, `caution_verify` |

The database itself refuses other values, a low threshold above the high one, and a reference to a version that does not
exist.

**How long data stays.** A message that is only analyzed is never written to the database. A saved case stays until its
owner deletes it. Deleting an account would delete its sessions, simulations and cases, and keep the audit log.

## 10. Versions, and how to make the data again

| | Version | A change means |
|---|---|---|
| Data | `uci-sms-v1` | New preparation, so a new manifest and new models |
| Models | `v1` | New training, so new results |
| Scam rules | `v2` | A new rule file. Old files stay, so old results can still be explained |

Every result carries all three versions. To make everything again:

```bash
make data      # downloads the raw file, runs the checks, writes the files in data/processed/
make train     # trains the three models, writes the files in artifacts/v1/
make studies   # the comparisons of section 3
```

The same commands always give the same messages, groups, parts and scores. Only the measured times change.

## 11. Limits

- **Old messages.** The collection was published in 2011. Wanted messages of today, such as payment notices with "Reply
  STOP", did not exist and can get a high spam score.
- **Two regions.** Ham comes mostly from students in Singapore and spam mostly from the United Kingdom. The model may
  partly tell these two apart instead of ham and spam.
- **English only.** Other languages get no spam score, only the scam warnings. These know English and Vietnamese. A
  [paper from 2016](https://arxiv.org/abs/1705.04003) describes 6,599 Vietnamese messages with spam labels. We have not
  used them.
- **No scam labels.** We can say how often the rules warn about a normal message, 1 in 900 in the test part, but not how
  many scams they find. Another public collection has such labels:
  [5,971 English messages](https://data.mendeley.com/datasets/f45bkkt8pr/1), 638 of them scams. We have not used it.
- **Small test.** 119 spam messages, and 26 of them are versions of one text. We therefore report 95% intervals that
  treat a whole group as one observation. For Macro-F1, the interval of the default model is 0.929 to 0.980.
- **Masks are not perfect.** Names and home addresses stay in a saved text.

## 12. Sources

All pages were opened on 2 January 2027. We calculated the counts and results in this document ourselves, with `make data`,
`make train` and `make studies`.

| Source | Used for |
|---|---|
| [SMS Spam Collection](https://archive.ics.uci.edu/dataset/228/sms+spam+collection), UCI Machine Learning Repository, 2011 | Section 1: authors, license, citation. The file `readme` in the download names the four places |
| [pandas.read_csv](https://pandas.pydata.org/docs/reference/api/pandas.read_csv.html), pandas | Section 2: how quotation marks are read |
| [StratifiedGroupKFold](https://scikit-learn.org/stable/modules/generated/sklearn.model_selection.StratifiedGroupKFold.html), scikit-learn | Section 5: a split that keeps groups together and the share of spam equal |
| [Probability calibration](https://scikit-learn.org/stable/modules/calibration.html), scikit-learn | Sections 5 and 6: what a calibrated probability means |
| [f1_score](https://scikit-learn.org/stable/modules/generated/sklearn.metrics.f1_score.html), scikit-learn | Section 2: Macro-F1 is the average of both kinds of messages, however rare spam is |
| [Example domains](https://www.iana.org/help/example-domains), IANA | Section 7: `example.com` is reserved for examples |
| [Password Storage Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html), OWASP | Section 9: Argon2 for passwords |
| [Skills for recognizing and preventing online scams](https://tuphap.hatinh.gov.vn/storage/files/1/5KYNANGPHONGTRANHLDTT_FN-600%20%281%29.pdf) (in Vietnamese), Authority of Information Security of Vietnam, 2024 | Section 8: for comparison. This handbook describes the same tricks as our scam types |
| [Content-based Approach for Vietnamese Spam SMS Filtering](https://arxiv.org/abs/1705.04003), Pham and Le-Hong, 2016 | Section 11: Vietnamese messages with spam labels |
| [SMS Phishing Dataset](https://data.mendeley.com/datasets/f45bkkt8pr/1), Mishra and Soni, 2022 | Section 11: English messages with scam labels |
