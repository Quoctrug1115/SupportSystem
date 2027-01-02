# MessageSafe

A decision support system that screens messages for spam and warns about signs of a scam.
Course project for Decision Support Systems, topic A09.

MessageSafe reports two separate results: **how likely a message is spam** and **which scam warning
signs it contains**. It never concludes that a message is a scam, and it never reads or sends SMS.

What is finished, how to check it and what is left: [docs/PLAN.md](docs/PLAN.md).

## Run the system

**On Windows, macOS or Linux, with Docker only:** follow [docs/RUN_GUIDE.md](docs/RUN_GUIDE.md)
([tiếng Việt](docs/RUN_GUIDE.vi.md)). It also covers the Android app and common problems.

**To change the code, on Linux or macOS:** you need `make`, Python 3.12, Node 24.15 or newer, and Docker.

```bash
make setup     # install the Python and web packages (once)
make dev       # start the database, the API and the web app, stop with Ctrl+C
```

Open <http://localhost:5173>. The API documentation is at <http://localhost:8000/docs>.

The first start creates a file `.env` with random passwords. Three demo accounts share the password
`DEMO_PASSWORD` from that file:

| Account | Can do |
|---|---|
| `viewer` | Check messages, save own cases, look at the model lab and replay runs |
| `analyst` | Also start simulations with other settings |
| `admin` | Also change the warning rules and read the audit log |

## Run the Android app

You also need Flutter 3.47 with the Android SDK, and a phone with USB debugging or an emulator.

```bash
make apk       # build the app
make dev       # in a second terminal
make phone     # install and open the app on the connected phone
```

- The phone reaches the API through the USB cable, so no Wi-Fi is needed. Run `make phone` again after
  unplugging the cable.
- Build first and start an emulator afterwards. Each needs several GB of memory.
- The app asks for no SMS permission. Web and app show the same cases, runs and versions.

## Data and model

```bash
make data      # download the UCI SMS Spam Collection, remove duplicates, split it
make train     # train and compare three models
```

The results are part of the project, so this is only needed to reproduce them. To try the model without the apps:

```bash
make scenarios                       # the four demo scenarios: A, B1, B2, B3
make analyze TEXT="your message"     # any message you like
make rules                           # how often the scam rules fire on UCI messages
```

`make studies` runs three extra experiments for the report. `make help` lists every command.

## Tests

```bash
make test         # Python, API, web and app (needs `make data` once)
make e2e          # the demo scenarios in Chrome
make e2e-mobile   # the demo scenarios on a phone or emulator
```

The tests create their own databases and never touch your data.

## How a message is judged

1. **Spam score, 1-99.** A calibrated probability from a model trained on English messages. Up to 10 is
   Low, 90 and above is High, anything between is Uncertain. Other languages and very short messages get
   no score, only "Not enough evidence".
2. **Scam warning signs.** Ten hand-written rules for English and Vietnamese. A strong sign is enough for a
   warning. A link needs one more sign. Weak signs alone never trigger a warning.

The two results never change each other. Only the recommendation looks at both:

| Spam score | No warning | Scam warning |
|---|---|---|
| Low | No action needed | Verify the source |
| Uncertain | Review it yourself | Verify the source |
| High | Caution: looks like spam | Caution: check the source |
| Not enough evidence | Review it yourself | Verify the source |

## Simulation

A run takes messages from the validation set by seed and judges them with a model and two thresholds. The same
seed always gives the same messages and results, so two runs differ only because of their settings. The cost of a
mistake and of checking a message yourself can be changed, and the system suggests the thresholds with the lowest
cost. Every result carries its run ID and the versions of data, model and rules.

## Privacy and security

- A checked message is not stored or logged. Saving a case keeps a copy with phone numbers, links, emails and codes masked.
- "Clear" removes the text of a case, "Delete" removes the whole case.
- Sign-in tokens are valid for 15 minutes. The token that renews them changes with every use and ends with sign-out.
- Saving, changing and deleting are written to an audit log, without message text.

## Folders

| Path | Contents |
|---|---|
| `backend/messagesafe/textnorm.py` | Normalization, shared tokens for phone numbers/URLs/money, masking of personal details |
| `backend/messagesafe/dataset.py` | Download, quality checks, duplicate removal |
| `backend/messagesafe/split.py` | Clusters of near-duplicates, train/validation/test split by cluster |
| `backend/messagesafe/train.py` | Comparison of Naive Bayes, Logistic Regression and Linear SVM |
| `backend/messagesafe/model.py` | Scoring and explanation from one table of weights |
| `backend/messagesafe/decision.py` | Thresholds derived from the cost of mistakes, and the recommendation table |
| `backend/messagesafe/rules.py` | Engine that finds the scam warning signs |
| `backend/messagesafe/resources/` | The rules and the recommendation texts, in English and Vietnamese |
| `backend/messagesafe/analyze.py` | Puts everything together for one message |
| `backend/messagesafe/evaluate.py` | Metrics, confidence intervals, calibration error |
| `backend/messagesafe/simulation.py` | Runs by seed, comparison, cost of thresholds |
| `backend/messagesafe/api/` | FastAPI application: sign-in, cases, runs, rules, audit log |
| `backend/alembic/` | Versions of the database structure |
| `web/` | React app. Pages are in `web/src/pages`, all texts in `web/src/locales` |
| `mobile/` | Flutter app. Screens are in `mobile/lib/screens`, all texts in `mobile/lib/texts.dart` |
| `docs/` | Plan and checklist, and how to run the project (English and Vietnamese) |
| `docker-compose.yml`, `setup.yml` | The whole system in Docker, and the creation of `.env` without Python |
| `data/processed/` | Processed data and a manifest describing its version |
| `data/samples/` | Demo messages. Made-up ones are marked and never used for metrics |
| `data/vi_labeled/` | Templates and a guide (English and Vietnamese) for labeling Vietnamese messages |
| `artifacts/v1/` | The three models, metrics, rule report, and predictions on validation and test |

## Data source

UCI SMS Spam Collection, 5,574 English messages labeled ham or spam:
<https://archive.ics.uci.edu/dataset/228/sms+spam+collection>.
Authors: Tiago A. Almeida and José María Gómez Hidalgo. These labels are not financial fraud labels.
